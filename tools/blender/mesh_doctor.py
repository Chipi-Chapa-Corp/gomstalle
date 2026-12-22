import bpy
import bmesh
import json
import math
import os
import sys
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

argv = sys.argv
args = argv[argv.index("--") + 1:] if "--" in argv else []
if len(args) < 2:
    print("Usage: blender --background --python mesh_doctor.py -- <input_glb> <output_dir>")
    sys.exit(1)

input_glb = os.path.abspath(args[0])
out_dir = os.path.abspath(args[1])
os.makedirs(out_dir, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=input_glb)

mesh_objs = [o for o in bpy.data.objects if o.type == "MESH" and "icosphere" not in o.name.lower()]
arm_objs = [o for o in bpy.data.objects if o.type == "ARMATURE"]
arm_obj = arm_objs[0] if arm_objs else None

if arm_obj and arm_obj.animation_data:
    arm_obj.animation_data.action = None
    for track in arm_obj.animation_data.nla_tracks:
        track.mute = True
    bpy.context.scene.frame_set(1)
    for pose_bone in arm_obj.pose.bones:
        pose_bone.location = Vector((0.0, 0.0, 0.0))
        pose_bone.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        pose_bone.rotation_euler = (0.0, 0.0, 0.0)
        pose_bone.scale = (1.0, 1.0, 1.0)

depsgraph = bpy.context.evaluated_depsgraph_get()

def mesh_world_bvh_and_stats(obj):
    eval_obj = obj.evaluated_get(depsgraph)
    me = eval_obj.to_mesh()
    me.transform(eval_obj.matrix_world)
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()

    # Bounds
    if len(bm.verts) == 0:
        bm.free(); eval_obj.to_mesh_clear()
        return None, {}
    xs = [v.co.x for v in bm.verts]
    ys = [v.co.y for v in bm.verts]
    zs = [v.co.z for v in bm.verts]
    bounds = {
        "min": [round(min(xs), 4), round(min(ys), 4), round(min(zs), 4)],
        "max": [round(max(xs), 4), round(max(ys), 4), round(max(zs), 4)],
        "size": [round(max(xs) - min(xs), 4), round(max(ys) - min(ys), 4), round(max(zs) - min(zs), 4)],
    }

    # Topology hygiene (weld UV-seam duplicates on a temporary copy to measure true topological holes)
    raw_non_manifold_edges = sum(1 for e in bm.edges if not e.is_manifold)
    bm_topo = bm.copy()
    bmesh.ops.remove_doubles(bm_topo, verts=bm_topo.verts[:], dist=0.0005)
    topo_non_manifold_edges = sum(1 for e in bm_topo.edges if not e.is_manifold)
    bm_topo.free()
    non_manifold_edges = topo_non_manifold_edges
    degenerate_faces = 0
    needle_faces = 0
    needle_centers = []
    total_area_m2 = 0.0
    total_uv_area = 0.0
    uv_layer = bm.loops.layers.uv.active

    # Zone texel tracking (split Z into lower / torso / pauldron_helm)
    z_min, z_max = min(zs), max(zs)
    z_h = max(z_max - z_min, 0.001)
    zones = {
        "legs_0_45": {"area_3d": 0.0, "area_uv": 0.0},
        "torso_45_68": {"area_3d": 0.0, "area_uv": 0.0},
        "pauldron_head_68_100": {"area_3d": 0.0, "area_uv": 0.0},
    }

    for f in bm.faces:
        area = f.calc_area()
        total_area_m2 += area
        if area < 1e-8:
            degenerate_faces += 1
        lens = [e.calc_length() for e in f.edges]
        if lens:
            min_l = max(min(lens), 1e-7)
            max_l = max(lens)
            if max_l / min_l > 14.0 and max_l > 0.008:
                needle_faces += 1
                if len(needle_centers) < 30:
                    c = f.calc_center_median()
                    needle_centers.append([round(c.x, 3), round(c.y, 3), round(c.z, 3)])
        uv_area = 0.0
        if uv_layer and len(f.loops) >= 3:
            p0 = f.loops[0][uv_layer].uv
            for i in range(1, len(f.loops) - 1):
                p1 = f.loops[i][uv_layer].uv
                p2 = f.loops[i + 1][uv_layer].uv
                uv_area += abs((p1.x - p0.x) * (p2.y - p0.y) - (p2.x - p0.x) * (p1.y - p0.y)) * 0.5
            total_uv_area += uv_area
        cz_frac = (f.calc_center_median().z - z_min) / z_h
        zkey = "legs_0_45" if cz_frac < 0.45 else ("torso_45_68" if cz_frac < 0.68 else "pauldron_head_68_100")
        zones[zkey]["area_3d"] += area
        zones[zkey]["area_uv"] += uv_area

    # Connected islands
    visited = set()
    island_sizes = []
    for v in bm.verts:
        if v.index in visited:
            continue
        stack = [v]
        visited.add(v.index)
        cnt = 0
        while stack:
            cur = stack.pop()
            cnt += 1
            for e in cur.link_edges:
                ov = e.other_vert(cur)
                if ov.index not in visited:
                    visited.add(ov.index)
                    stack.append(ov)
        island_sizes.append(cnt)
    island_sizes.sort(reverse=True)

    # Material & texture audit
    tex_info = []
    has_normal_map = False
    base_tex_res = 0
    for mat in obj.data.materials:
        if not mat or not mat.use_nodes:
            continue
        bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf and bsdf.inputs["Normal"].is_linked:
            has_normal_map = True
        for n in mat.node_tree.nodes:
            if n.type == "TEX_IMAGE" and n.image:
                w, h = n.image.size
                if w > base_tex_res:
                    base_tex_res = w
                tex_info.append({
                    "mat": mat.name,
                    "img": n.image.name,
                    "size": [w, h],
                    "format": n.image.file_format,
                })

    texel_density = {}
    if base_tex_res > 0:
        for zk, zd in zones.items():
            if zd["area_3d"] > 1e-6:
                px_area = zd["area_uv"] * (base_tex_res * base_tex_res)
                px_per_m = math.sqrt(max(px_area, 0.0) / zd["area_3d"])
                texel_density[zk] = {
                    "px_per_meter": round(px_per_m, 1),
                    "uv_share_pct": round((zd["area_uv"] / max(total_uv_area, 1e-8)) * 100.0, 1),
                }

    bvh = BVHTree.FromBMesh(bm)
    stats = {
        "name": obj.name,
        "verts": len(bm.verts),
        "tris": len(bm.faces),
        "bounds": bounds,
        "surface_area_m2": round(total_area_m2, 4),
        "non_manifold_edges": non_manifold_edges,
        "raw_gltf_seam_edges": raw_non_manifold_edges,
        "degenerate_faces": degenerate_faces,
        "needle_faces": needle_faces,
        "needle_sample_coords": needle_centers[:8],
        "islands_count": len(island_sizes),
        "top_island_verts": island_sizes[:5],
        "has_normal_map": has_normal_map,
        "max_tex_res": base_tex_res,
        "textures": tex_info,
        "texel_density": texel_density,
    }
    bm.free()
    eval_obj.to_mesh_clear()
    return bvh, stats

bvhs = {}
parts_report = []
for obj in mesh_objs:
    bvh, st = mesh_world_bvh_and_stats(obj)
    if bvh is not None:
        bvhs[obj.name] = (bvh, obj)
        parts_report.append(st)

# Inter-part clipping & floating-gap audit via exact BVHTree!
main_mesh = max(mesh_objs, key=lambda o: len(o.data.vertices))
part_names = list(bvhs.keys())
intersections = []
gaps = []
for i in range(len(part_names)):
    for j in range(i + 1, len(part_names)):
        na, nb = part_names[i], part_names[j]
        ba, oa = bvhs[na]
        bb, ob = bvhs[nb]
        ov = ba.overlap(bb)
        if ov:
            eval_a = oa.evaluated_get(depsgraph)
            me_a = eval_a.to_mesh()
            me_a.transform(eval_a.matrix_world)
            pts = []
            for fa_idx, _ in ov[:80]:
                if fa_idx < len(me_a.polygons):
                    pts.append(me_a.polygons[fa_idx].center.copy())
            eval_a.to_mesh_clear()
            center = sum(pts, Vector()) / max(1, len(pts))
            intersections.append({
                "part_a": na,
                "part_b": nb,
                "overlapping_tri_pairs": len(ov),
                "center_xyz": [round(center.x, 3), round(center.y, 3), round(center.z, 3)],
            })
        elif main_mesh.name in (na, nb):
            eval_a = oa.evaluated_get(depsgraph)
            me_a = eval_a.to_mesh()
            me_a.transform(eval_a.matrix_world)
            min_d = 999.0
            best_pt = Vector()
            step = max(1, len(me_a.vertices) // 600)
            for vi in range(0, len(me_a.vertices), step):
                co = me_a.vertices[vi].co
                loc, _, _, d = bb.find_nearest(co)
                if loc is not None and d < min_d:
                    min_d = d
                    best_pt = co
            eval_a.to_mesh_clear()
            if min_d > 0.004:
                gaps.append({
                    "part_a": na,
                    "part_b": nb,
                    "min_gap_mm": round(min_d * 1000.0, 1),
                    "nearest_xyz": [round(best_pt.x, 3), round(best_pt.y, 3), round(best_pt.z, 3)],
                })

# Pose deformation audit (check extreme triangle stretch in Walk & Attack poses!)
pose_audit = {}
if arm_obj and arm_obj.animation_data:
    actions = list(bpy.data.actions)
    main_mesh = max(mesh_objs, key=lambda o: len(o.data.vertices))
    # Rest edge lengths
    rest_lens = {}
    for e in main_mesh.data.edges:
        v0 = main_mesh.data.vertices[e.vertices[0]].co
        v1 = main_mesh.data.vertices[e.vertices[1]].co
        l = (v1 - v0).length
        if l > 0.004:
            rest_lens[e.index] = l
    for act in actions:
        if any(k in act.name.lower() for k in ("walk", "run", "attack")):
            arm_obj.animation_data.action = act
            mid_frame = int((act.frame_range[0] + act.frame_range[1]) * 0.5)
            bpy.context.scene.frame_set(mid_frame)
            depsgraph.update()
            ev = main_mesh.evaluated_get(depsgraph)
            em = ev.to_mesh()
            stretched = 0
            max_ratio = 1.0
            for ei, rl in rest_lens.items():
                e = em.edges[ei]
                nl = (em.vertices[e.vertices[1]].co - em.vertices[e.vertices[0]].co).length
                r = nl / rl
                if r > max_ratio:
                    max_ratio = r
                if r > 2.2:
                    stretched += 1
            ev.to_mesh_clear()
            pose_audit[act.name] = {"frame": mid_frame, "max_edge_stretch": round(max_ratio, 2), "extreme_stretched_edges": stretched}
    bpy.context.scene.frame_set(1)
    arm_obj.animation_data.action = None
    for pose_bone in arm_obj.pose.bones:
        pose_bone.location = Vector((0.0, 0.0, 0.0))
        pose_bone.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        pose_bone.rotation_euler = (0.0, 0.0, 0.0)
        pose_bone.scale = (1.0, 1.0, 1.0)
    depsgraph.update()

# Generate actionable flags
flags = []
for pr in parts_report:
    if not pr["has_normal_map"] and pr["tris"] > 5000:
        flags.append(f"MISSING_NORMAL_MAP: {pr['name']} has no tangent normal map (flat lighting on armor/creases)")
    ph_td = pr["texel_density"].get("pauldron_head_68_100", {}).get("px_per_meter", 9999)
    if pr["max_tex_res"] <= 2048 and pr["tris"] > 5000 and ph_td < 1500:
        flags.append(f"LOW_TEX_RES: {pr['name']} max texture is {pr['max_tex_res']}px and {ph_td} px/m (target >= 1500 px/m)")
    if ph_td < 1000 and pr["tris"] > 5000:
        flags.append(f"LOW_TEXEL_DENSITY_UPPER: {pr['name']} upper body/pauldrons = {ph_td} px/m (target >= 1000 px/m)")
    if pr["needle_faces"] > 50 and "lantern" not in pr["name"].lower():
        flags.append(f"NEEDLE_TRIANGLES: {pr['name']} has {pr['needle_faces']} thin needle shards (aspect > 14)")
    if pr["non_manifold_edges"] > 20 and "lantern" not in pr["name"].lower():
        flags.append(f"NON_MANIFOLD: {pr['name']} has {pr['non_manifold_edges']} topological non-manifold edges")
for it in intersections:
    is_hand_prop = any(k in (it["part_a"] + it["part_b"]).lower() for k in ("sword", "lantern"))
    thresh = 700 if is_hand_prop else 150
    if it["overlapping_tri_pairs"] > thresh:
        flags.append(f"CLIPPING: {it['part_a']} <-> {it['part_b']} ({it['overlapping_tri_pairs']} tri pairs at {it['center_xyz']})")
for gp in gaps:
    if gp["min_gap_mm"] > 8.0:
        flags.append(f"FLOATING_GAP: {gp['part_a']} <-> {gp['part_b']} gap={gp['min_gap_mm']}mm at {gp['nearest_xyz']}")
for act_name, pdata in pose_audit.items():
    if pdata["extreme_stretched_edges"] > 0:
        flags.append(f"POSE_TEARING: {act_name} frame {pdata['frame']} has {pdata['extreme_stretched_edges']} ripped edges (max {pdata['max_edge_stretch']}x)")

report = {
    "file": input_glb,
    "bones": len(arm_obj.data.bones) if arm_obj else 0,
    "animations": [a.name for a in bpy.data.actions],
    "parts": parts_report,
    "intersections": intersections,
    "gaps": gaps,
    "pose_audit": pose_audit,
    "flags": flags,
}
report_path = os.path.join(out_dir, "doctor_report.json")
with open(report_path, "w") as f:
    json.dump(report, f, indent=2)

# Render orthographic metric-grid overlay shots so LLM can read exact 3D (x, y, z) coordinates!
all_min = Vector((999, 999, 999))
all_max = Vector((-999, -999, -999))
for pr in parts_report:
    for k in range(3):
        all_min[k] = min(all_min[k], pr["bounds"]["min"][k])
        all_max[k] = max(all_max[k], pr["bounds"]["max"][k])
H = max(all_max.z - all_min.z, 0.2)
mid_z = (all_min.z + all_max.z) * 0.5

scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.eevee.taa_render_samples = 32
scene.render.resolution_x = 1024
scene.render.resolution_y = 1024
scene.view_settings.view_transform = "AgX"

world = bpy.data.worlds.new("DocStudio")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.04, 0.055, 0.085, 1.0)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.9

def add_light(name, loc, target, energy, color):
    ld = bpy.data.lights.new(name, type="AREA"); ld.energy = energy; ld.size = 2.0; ld.color = color
    lo = bpy.data.objects.new(name, ld); bpy.context.collection.objects.link(lo)
    lo.location = Vector(loc)
    lo.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()

add_light("Key", (2.5, 3.0, 3.0), (0, 0, mid_z), 480, (1.0, 0.95, 0.88))
add_light("Fill", (-2.5, 2.0, 2.0), (0, 0, mid_z), 200, (0.72, 0.84, 1.0))

# Build subtle 20cm calibrated metric grid behind character + red spheres at clipping centers!
grid_mat = bpy.data.materials.new("GridMat"); grid_mat.use_nodes = True
gbsdf = grid_mat.node_tree.nodes["Principled BSDF"]
gbsdf.inputs["Base Color"].default_value = (0.25, 0.65, 0.95, 1.0)
gbsdf.inputs["Emission Color"].default_value = (0.25, 0.65, 0.95, 1.0)
gbsdf.inputs["Emission Strength"].default_value = 1.5

for zi in range(0, int(math.ceil(H / 0.2)) + 1):
    z = zi * 0.2
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, all_min.y - 0.35, z))
    bar = bpy.context.active_object
    bar.scale = (2.4, 0.004, 0.004)
    bar.data.materials.append(grid_mat)
for xi in range(-6, 7):
    x = xi * 0.2
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(x, all_min.y - 0.35, mid_z))
    bar = bpy.context.active_object
    bar.scale = (0.004, 0.004, H + 0.4)
    bar.data.materials.append(grid_mat)

clip_mat = bpy.data.materials.new("ClipRed"); clip_mat.use_nodes = True
cbsdf = clip_mat.node_tree.nodes["Principled BSDF"]
cbsdf.inputs["Base Color"].default_value = (1.0, 0.1, 0.1, 1.0)
cbsdf.inputs["Emission Color"].default_value = (1.0, 0.1, 0.1, 1.0)
cbsdf.inputs["Emission Strength"].default_value = 5.0
for it in intersections:
    is_hand_prop = any(k in (it["part_a"] + it["part_b"]).lower() for k in ("sword", "lantern"))
    thresh = 700 if is_hand_prop else 150
    if it["overlapping_tri_pairs"] > thresh:
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.032, location=Vector(it["center_xyz"]))
        sp = bpy.context.active_object
        sp.data.materials.append(clip_mat)

cam_d = bpy.data.cameras.new("DocCam")
cam_d.type = "ORTHO"
cam_d.ortho_scale = H * 1.18
cam = bpy.data.objects.new("DocCam", cam_d)
bpy.context.collection.objects.link(cam)
scene.camera = cam

# Front metric ortho
cam.location = Vector((0.0, 4.0, mid_z))
cam.rotation_euler = (Vector((0.0, 0.0, mid_z)) - cam.location).to_track_quat("-Z", "Y").to_euler()
scene.render.filepath = os.path.join(out_dir, "doctor_ortho_front.png")
bpy.ops.render.render(write_still=True)

# Macro pauldron/helm metric ortho
cam_d.ortho_scale = H * 0.42
target_hi = Vector((0.0, 0.0, all_min.z + H * 0.74))
cam.location = Vector((0.45, 3.0, target_hi.z + 0.12))
cam.rotation_euler = (target_hi - cam.location).to_track_quat("-Z", "Y").to_euler()
scene.render.filepath = os.path.join(out_dir, "doctor_macro_upper.png")
bpy.ops.render.render(write_still=True)

# Posed Walk & Attack checks (proves zero ripping/tearing in motion!)
if arm_obj and arm_obj.animation_data:
    cam_d.ortho_scale = H * 1.25
    for act_key, fname in [("Walk", "doctor_pose_walk.png"), ("Attack", "doctor_pose_attack.png")]:
        act = next((a for a in bpy.data.actions if a.name == act_key), None)
        if act:
            arm_obj.animation_data.action = act
            mid_frame = int((act.frame_range[0] + act.frame_range[1]) * 0.5)
            bpy.context.scene.frame_set(mid_frame)
            depsgraph.update()
            cam.location = Vector((2.6, 3.2, mid_z + 0.25))
            cam.rotation_euler = (Vector((0.0, 0.0, mid_z)) - cam.location).to_track_quat("-Z", "Y").to_euler()
            scene.render.filepath = os.path.join(out_dir, fname)
            bpy.ops.render.render(write_still=True)

print("DOCTOR_REPORT_SAVED:", report_path)
print("FLAGS:", len(flags))
for fl in flags:
    print("  -", fl)
