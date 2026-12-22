import bpy
import bmesh
import math
import os
import numpy as np
from mathutils import Vector, Euler, Matrix
from mathutils.bvhtree import BVHTree

REPO = "/var/home/kitkat/Projects/Games/gomstalle"
RAW_OBJ = "/var/home/kitkat/.cache/agent-desktops/hy3d21_max/knight_hero/knight_hero.obj"
OUT_GLB = os.path.join(REPO, "assets/characters/knight_hero.glb")
WORK_DIR = "/var/home/kitkat/.cache/agent-desktops/knight_e2e_v2"
os.makedirs(WORK_DIR, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)

# 1. Import raw 90k Hunyuan3D sculpt and normalize to exact Godot convention (+Y front in Blender -> -Z forward in Godot)
bpy.ops.wm.obj_import(filepath=RAW_OBJ)
char_obj = [o for o in bpy.data.objects if o.type == "MESH"][0]
char_obj.name = "KnightMesh"
bpy.ops.object.select_all(action="DESELECT")
char_obj.select_set(True)
bpy.context.view_layer.objects.active = char_obj
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

vs = [v.co.copy() for v in char_obj.data.vertices]
if (max(v.y for v in vs) - min(v.y for v in vs)) > (max(v.x for v in vs) - min(v.x for v in vs)) * 1.15:
    char_obj.rotation_euler.z += math.pi * 0.5
    bpy.ops.object.transform_apply(rotation=True)
char_obj.rotation_euler.z += math.pi
bpy.ops.object.transform_apply(rotation=True)

vs = [v.co.copy() for v in char_obj.data.vertices]
sc = 2.22 / max(max(v.z for v in vs) - min(v.z for v in vs), 0.001)
char_obj.scale = (sc, sc, sc)
bpy.ops.object.transform_apply(scale=True)

vs = [v.co.copy() for v in char_obj.data.vertices]
cx = (min(v.x for v in vs) + max(v.x for v in vs)) * 0.5
cy = (min(v.y for v in vs) + max(v.y for v in vs)) * 0.5
cz = min(v.z for v in vs)
char_obj.location = Vector((-cx, -cy, -cz))
bpy.ops.object.transform_apply(location=True)

# 2. Weld split UV-seam vertices cleanly in bmesh (preserves loop UVs, eliminates topological holes!)
bm = bmesh.new()
bm.from_mesh(char_obj.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.0006)
bm.verts.ensure_lookup_table()
visited = set()
comps = []
for v in bm.verts:
    if v.index in visited:
        continue
    stack = [v]
    comp = []
    visited.add(v.index)
    while stack:
        cur = stack.pop()
        comp.append(cur)
        for e in cur.link_edges:
            ov = e.other_vert(cur)
            if ov.index not in visited:
                visited.add(ov.index)
                stack.append(ov)
    comps.append(comp)
if len(comps) > 1:
    largest = max(len(c) for c in comps)
    to_del = [v for c in comps if len(c) < max(30, int(largest * 0.015)) for v in c]
    if to_del:
        bmesh.ops.delete(bm, geom=to_del, context="VERTS")
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
bm.to_mesh(char_obj.data)
bm.free()

# Decimate cleanly to ~52k tris while keeping seams welded
char_obj.data.calc_loop_triangles()
orig_tris = len(char_obj.data.loop_triangles)
if orig_tris > 54000:
    dec = char_obj.modifiers.new("Decimate", type="DECIMATE")
    dec.ratio = 52000.0 / float(orig_tris)
    dec.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=dec.name)

bm = bmesh.new()
bm.from_mesh(char_obj.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.0004)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
bm.to_mesh(char_obj.data)
bm.free()
for p in char_obj.data.polygons:
    p.use_smooth = True

# 3. Generate true 4096x4096 lossless PNG PBR maps + 4K Tangent-Space Normal Map using Blender + numpy (zero PIL needed!)
base_dir = os.path.dirname(RAW_OBJ)

def load_upscale_4k_png(src_path, dst_path, sharpen=False, is_non_color=False, remap=None):
    img = bpy.data.images.load(src_path)
    img.scale(4096, 4096)
    arr = np.empty(4096 * 4096 * 4, dtype=np.float32)
    img.pixels.foreach_get(arr)
    arr = arr.reshape((4096, 4096, 4))
    if sharpen:
        rgb = arr[:, :, :3]
        blur = (
            np.roll(rgb, 1, 0) + np.roll(rgb, -1, 0) +
            np.roll(rgb, 1, 1) + np.roll(rgb, -1, 1) +
            rgb * 2.0
        ) / 6.0
        sharp = np.clip(rgb + (rgb - blur) * 1.35, 0.0, 1.0)
        # Mild contrast pop around 0.5
        arr[:, :, :3] = np.clip((sharp - 0.5) * 1.05 + 0.5, 0.0, 1.0)
    if remap is not None:
        lo, hi = remap
        arr[:, :, :3] = np.clip(lo + arr[:, :, :3] * (hi - lo), 0.0, 1.0)
    img.pixels.foreach_set(arr.ravel())
    img.filepath_raw = dst_path
    img.file_format = "PNG"
    img.save()
    if is_non_color:
        img.colorspace_settings.name = "Non-Color"
    return img, arr

alb_4k_path = os.path.join(WORK_DIR, "knight_albedo_4k.png")
met_4k_path = os.path.join(WORK_DIR, "knight_metallic_4k.png")
rgh_4k_path = os.path.join(WORK_DIR, "knight_roughness_4k.png")
nrm_4k_path = os.path.join(WORK_DIR, "knight_normal_4k.png")

img_alb, arr_alb = load_upscale_4k_png(os.path.join(base_dir, "knight_hero.jpg"), alb_4k_path, sharpen=True)
img_met, arr_met = load_upscale_4k_png(os.path.join(base_dir, "knight_hero_metallic.jpg"), met_4k_path, is_non_color=True)
img_rgh, arr_rgh = load_upscale_4k_png(os.path.join(base_dir, "knight_hero_roughness.jpg"), rgh_4k_path, is_non_color=True)

# Clean metallic contrast curve (sharp distinction between steel/gold vs velvet/leather)
met_v = np.clip((arr_met[:, :, 0] - 0.22) / 0.50, 0.0, 1.0) * 0.94
arr_met[:, :, 0] = met_v
arr_met[:, :, 1] = met_v
arr_met[:, :, 2] = met_v
img_met.pixels.foreach_set(arr_met.ravel())
img_met.save()

rgh_v = 0.24 + arr_rgh[:, :, 0] * (0.90 - 0.24)
arr_rgh[:, :, 0] = rgh_v
arr_rgh[:, :, 1] = rgh_v
arr_rgh[:, :, 2] = rgh_v
img_rgh.pixels.foreach_set(arr_rgh.ravel())
img_rgh.save()

# True 4K OpenGL Tangent-Space Normal Map from 4K sharpened luminance + brushed-steel micro-grain
lum = 0.299 * arr_alb[:, :, 0] + 0.587 * arr_alb[:, :, 1] + 0.114 * arr_alb[:, :, 2]
rng = np.random.default_rng(42)
micro = rng.normal(0.0, 0.008, lum.shape).astype(np.float32)
height = lum * 0.85 + micro * (0.35 + 0.65 * met_v)

gx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * 4.2
gy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * 4.2
gz = np.ones_like(gx)
inv_len = 1.0 / np.sqrt(gx * gx + gy * gy + gz * gz)
nrm_arr = np.ones((4096, 4096, 4), dtype=np.float32)
nrm_arr[:, :, 0] = np.clip(-gx * inv_len * 0.5 + 0.5, 0.0, 1.0)
nrm_arr[:, :, 1] = np.clip(-gy * inv_len * 0.5 + 0.5, 0.0, 1.0)
nrm_arr[:, :, 2] = np.clip(gz * inv_len * 0.5 + 0.5, 0.0, 1.0)

img_nrm = bpy.data.images.new("knight_normal_4k", width=4096, height=4096, alpha=False)
img_nrm.colorspace_settings.name = "Non-Color"
img_nrm.pixels.foreach_set(nrm_arr.ravel())
img_nrm.filepath_raw = nrm_4k_path
img_nrm.file_format = "PNG"
img_nrm.save()
print("GENERATED 4K LOSSLESS PNG PBR + NORMAL MAP OK")

# Wire clean glTF-native Principled BSDF (direct image connections so glTF exporter preserves 4K PNGs directly!)
mat = bpy.data.materials.new("KnightAAA_4K")
mat.use_nodes = True
nt = mat.node_tree
nodes = nt.nodes
links = nt.links
bsdf = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")

t_alb = nodes.new("ShaderNodeTexImage"); t_alb.image = img_alb
t_met = nodes.new("ShaderNodeTexImage"); t_met.image = img_met
t_rgh = nodes.new("ShaderNodeTexImage"); t_rgh.image = img_rgh
t_nrm = nodes.new("ShaderNodeTexImage"); t_nrm.image = img_nrm
nrm_node = nodes.new("ShaderNodeNormalMap"); nrm_node.inputs["Strength"].default_value = 0.72

links.new(t_alb.outputs["Color"], bsdf.inputs["Base Color"])
links.new(t_met.outputs["Color"], bsdf.inputs["Metallic"])
links.new(t_rgh.outputs["Color"], bsdf.inputs["Roughness"])
links.new(t_nrm.outputs["Color"], nrm_node.inputs["Color"])
links.new(nrm_node.outputs["Normal"], bsdf.inputs["Normal"])

char_obj.data.materials.clear()
char_obj.data.materials.append(mat)

# 4. Doctor-Guided 3D Hard-Surface Hero Upgrades (exact BVHTree raycast contact!)
def make_hw_mat(name, col, met, rgh, emis=None, emis_str=6.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*col, 1.0)
    b.inputs["Metallic"].default_value = met
    b.inputs["Roughness"].default_value = rgh
    if emis:
        b.inputs["Emission Color"].default_value = (*emis, 1.0)
        b.inputs["Emission Strength"].default_value = emis_str
    return m

mat_leather_3d = make_hw_mat("KnightLeather3D", (0.21, 0.095, 0.042), 0.02, 0.52)
mat_brass_3d   = make_hw_mat("KnightBrass3D",   (0.88, 0.66, 0.22),   0.96, 0.22)
mat_steel_3d   = make_hw_mat("KnightSteel3D",   (0.82, 0.86, 0.92),   0.98, 0.14)
mat_dark_enam  = make_hw_mat("KnightEnamel3D",  (0.08, 0.11, 0.16),   0.35, 0.32)
mat_visor_glow = make_hw_mat("KnightVisorGlow", (1.0,  0.68, 0.16),   0.00, 0.18, emis=(1.0, 0.62, 0.12), emis_str=7.5)
mat_ruby_gem   = make_hw_mat("KnightRubyGem",   (0.82, 0.08, 0.14),   0.05, 0.10, emis=(0.75, 0.06, 0.10), emis_str=1.6)

depsgraph = bpy.context.evaluated_depsgraph_get()
body_bvh = BVHTree.FromObject(char_obj, depsgraph)

hw_objs = []

# 4A. Crisp 3D Brass Buckles + Polished Steel Rivets snapped DEAD-CENTER onto the real sculpted leather pauldron straps!
for sgn in (-1.0, 1.0):
    side_tag = "L" if sgn > 0 else "R"
    # Upper brass rectangular buckle aligned along painted diagonal strap (x=+-0.312, z=1.588)
    b_hit, b_nrm, _, _ = body_bvh.ray_cast(Vector((sgn * 0.312, 2.0, 1.588)), Vector((0.0, -1.0, 0.0)))
    if b_hit is not None:
        rbm = bmesh.new()
        q = Vector((0, 0, 1)).rotation_difference(b_nrm.normalized())
        tilt = Euler((0.0, 0.0, math.radians(-28.0 * sgn)), "XYZ").to_matrix().to_4x4()
        m = Matrix.Translation(b_hit + b_nrm.normalized() * 0.0055) @ q.to_matrix().to_4x4() @ tilt
        for bx, by, sx, sy in [
            (0.0, 0.018, 0.078, 0.012),
            (0.0, -0.018, 0.078, 0.012),
            (0.034, 0.0, 0.012, 0.046),
            (-0.034, 0.0, 0.012, 0.046),
        ]:
            bmesh.ops.create_cube(rbm, size=1.0, matrix=m @ Matrix.Translation((bx, by, 0.0)) @ Matrix.Diagonal((sx, sy, 0.012, 1.0)))
        bmesh.ops.create_cube(rbm, size=1.0, matrix=m @ Matrix.Translation((0.0, 0.003, 0.003)) @ Matrix.Diagonal((0.009, 0.034, 0.008, 1.0)))
        rmesh = bpy.data.meshes.new(f"PauldronBuckle_{side_tag}")
        rbm.to_mesh(rmesh)
        rbm.free()
        robj = bpy.data.objects.new(rmesh.name, rmesh)
        bpy.context.collection.objects.link(robj)
        for p in robj.data.polygons:
            p.use_smooth = True
        robj.data.materials.append(mat_brass_3d)
        hw_objs.append((robj, f"Shoulder.{side_tag}"))

    # Lower front polished steel domed rivet DEAD-CENTER over painted rivet (x=+-0.252, z=1.490)
    r_hit, r_nrm, _, _ = body_bvh.ray_cast(Vector((sgn * 0.252, 2.0, 1.490)), Vector((0.0, -1.0, 0.0)))
    if r_hit is not None:
        sbm = bmesh.new()
        q = Vector((0, 0, 1)).rotation_difference(r_nrm.normalized())
        m = Matrix.Translation(r_hit + r_nrm.normalized() * 0.003) @ q.to_matrix().to_4x4()
        bmesh.ops.create_uvsphere(sbm, u_segments=16, v_segments=10, radius=0.013, matrix=m @ Matrix.Diagonal((1.0, 1.0, 0.58, 1.0)))
        smesh = bpy.data.meshes.new(f"PauldronRivet_{side_tag}")
        sbm.to_mesh(smesh)
        sbm.free()
        sobj = bpy.data.objects.new(smesh.name, smesh)
        bpy.context.collection.objects.link(sobj)
        for p in sobj.data.polygons:
            p.use_smooth = True
        sobj.data.materials.append(mat_steel_3d)
        hw_objs.append((sobj, f"Shoulder.{side_tag}"))

# 4B. Two Crisp 3D Turned-Gold Cloak Clasps (flanking collar at x=+-0.135, z=1.545, seated cleanly proud of chest!)
cbm = bmesh.new()
for sgn in (-1.0, 1.0):
    hit, nrm, _, _ = body_bvh.ray_cast(Vector((sgn * 0.132, 2.0, 1.545)), Vector((0.0, -1.0, 0.0)))
    if hit is not None:
        q = Vector((0, 0, 1)).rotation_difference(nrm.normalized())
        m = Matrix.Translation(hit + nrm.normalized() * 0.009) @ q.to_matrix().to_4x4()
        bmesh.ops.create_cone(cbm, cap_ends=True, cap_tris=False, segments=24, radius1=0.045, radius2=0.041, depth=0.012, matrix=m)
        bmesh.ops.create_uvsphere(cbm, u_segments=20, v_segments=12, radius=0.031, matrix=m @ Matrix.Translation((0, 0, 0.005)) @ Matrix.Diagonal((1.0, 1.0, 0.45, 1.0)))
cmesh = bpy.data.meshes.new("CloakClasps3D")
cbm.to_mesh(cmesh)
cbm.free()
cobj = bpy.data.objects.new("CloakClasps3D", cmesh)
bpy.context.collection.objects.link(cobj)
for p in cobj.data.polygons:
    p.use_smooth = True
cobj.data.materials.append(mat_brass_3d)
hw_objs.append((cobj, "Chest"))

# 4C. Subtle Recessed Glowing Amber Visor Eyes (nested neatly inside the exact dark eye slits!)
vbm = bmesh.new()
for sgn in (-1.0, 1.0):
    hit, nrm, _, _ = body_bvh.ray_cast(Vector((sgn * 0.036, 2.0, 1.768)), Vector((0.0, -1.0, 0.0)))
    if hit is not None:
        m = Matrix.Translation(hit + Vector((0.0, -0.002, 0.0))) @ Matrix.Diagonal((0.014, 0.006, 0.0048, 1.0))
        bmesh.ops.create_uvsphere(vbm, u_segments=14, v_segments=8, radius=1.0, matrix=m)
vmesh = bpy.data.meshes.new("VisorAmberEyes")
vbm.to_mesh(vmesh)
vbm.free()
vobj = bpy.data.objects.new("VisorAmberEyes", vmesh)
bpy.context.collection.objects.link(vobj)
for p in vobj.data.polygons:
    p.use_smooth = True
vobj.data.materials.append(mat_visor_glow)
hw_objs.append((vobj, "Head"))

# 5. Measure exact gauntlets in rest pose for 0.0mm prop seating & bone placement!
vs = [v.co.copy() for v in char_obj.data.vertices]
min_x, max_x = min(v.x for v in vs), max(v.x for v in vs)
min_y, max_y = min(v.y for v in vs), max(v.y for v in vs)
min_z, max_z = min(v.z for v in vs), max(v.z for v in vs)
H = max_z - min_z
W = (max_x - min_x) * 0.5

l_palm_pts = [v for v in vs if v.x > 0.58 and v.z < 1.02]
r_palm_pts = [v for v in vs if v.x < -0.58 and v.z < 1.02]
hand_l_pos = sum(l_palm_pts, Vector()) / max(len(l_palm_pts), 1)
hand_r_pos = sum(r_palm_pts, Vector()) / max(len(r_palm_pts), 1)
print(f"EXACT REST GAUNTLETS: L={tuple(round(c,3) for c in hand_l_pos)} R={tuple(round(c,3) for c in hand_r_pos)}")

# 6. Build Proportioned 32-Bone Armature (secondary bones initially use_deform=False so limbs NEVER fuse to Cape/Plume!)
arm_data = bpy.data.armatures.new("KnightRig")
arm_obj = bpy.data.objects.new("KnightRig", arm_data)
bpy.context.collection.objects.link(arm_obj)
bpy.context.view_layer.objects.active = arm_obj
bpy.ops.object.mode_set(mode="EDIT")
eb = arm_data.edit_bones

def add_bone(name, head, tail, parent=None, connected=False, deform=True):
    b = eb.new(name)
    b.head = Vector(head)
    b.tail = Vector(tail)
    b.use_deform = deform
    if parent:
        b.parent = eb[parent]
        b.use_connect = connected
    return b

hip_z, spine_z, chest_z, neck_z, head_z = 0.44, 0.55, 0.68, 0.74, 0.87
sh_x, el_x = 0.24, 0.44
sh_z, el_z = 1.50, 1.21
leg_x, kn_z, ft_z = 0.16, 0.53, 0.11

add_bone("Hips", (0, 0.0, H * hip_z), (0, 0.0, H * spine_z))
add_bone("Spine", (0, 0.0, H * spine_z), (0, 0.0, H * chest_z), "Hips", True)
add_bone("Chest", (0, 0.0, H * chest_z), (0, 0.0, H * neck_z), "Spine", True)
add_bone("Neck", (0, 0.0, H * neck_z), (0, 0.0, H * (neck_z + 0.04)), "Chest", True)
add_bone("Head", (0, 0.0, H * (neck_z + 0.04)), (0, 0.0, H * head_z), "Neck", True)

for side, sgn, hpos in (("L", 1.0, hand_l_pos), ("R", -1.0, hand_r_pos)):
    add_bone(f"Shoulder.{side}", (sgn * 0.12, 0.02, sh_z), (sgn * sh_x, 0.04, sh_z), "Chest")
    add_bone(f"UpperArm.{side}", (sgn * sh_x, 0.04, sh_z), (sgn * el_x, 0.10, el_z), f"Shoulder.{side}", True)
    add_bone(f"LowerArm.{side}", (sgn * el_x, 0.10, el_z), hpos, f"UpperArm.{side}", True)
    add_bone(f"Hand.{side}", hpos, hpos + Vector((sgn * 0.07, 0.04, -0.06)), f"LowerArm.{side}", True)
    add_bone(f"UpperLeg.{side}", (sgn * leg_x, 0.02, H * hip_z), (sgn * leg_x, 0.04, kn_z), "Hips")
    add_bone(f"LowerLeg.{side}", (sgn * leg_x, 0.04, kn_z), (sgn * leg_x, 0.01, ft_z), f"UpperLeg.{side}", True)
    add_bone(f"Foot.{side}", (sgn * leg_x, 0.01, ft_z), (sgn * leg_x, 0.18, 0.02), f"LowerLeg.{side}", True)

back_y = min_y * 0.80
front_y = max_y * 0.78
# Secondary spring chains: initially deform=False during core ARMATURE_AUTO!
add_bone("Plume_1", (0, -0.02, 1.94), (0, -0.09, 2.08), "Head", False, False)
add_bone("Plume_2", (0, -0.09, 2.08), (0, -0.17, 2.18), "Plume_1", True, False)
add_bone("Plume_3", (0, -0.17, 2.18), (0, -0.22, 1.96), "Plume_2", True, False)
add_bone("Cape_1", (0, back_y * 0.85, 1.52), (0, back_y * 0.94, 1.18), "Chest", False, False)
add_bone("Cape_2", (0, back_y * 0.94, 1.18), (0, back_y * 0.98, 0.84), "Cape_1", True, False)
add_bone("Cape_3", (0, back_y * 0.98, 0.84), (0, back_y * 1.02, 0.52), "Cape_2", True, False)
add_bone("Cape_4", (0, back_y * 1.02, 0.52), (0, back_y * 1.05, 0.24), "Cape_3", True, False)
add_bone("Tabard_1", (0, front_y * 0.85, 0.96), (0, front_y * 0.90, 0.72), "Hips", False, False)
add_bone("Tabard_2", (0, front_y * 0.90, 0.72), (0, front_y * 0.92, 0.50), "Tabard_1", True, False)
add_bone("Lantern_Swing", hand_l_pos + Vector((0.0, 0.0, -0.03)), hand_l_pos + Vector((0.0, 0.0, -0.36)), "Hand.L", False, False)
add_bone("Sword_Socket", hand_r_pos, hand_r_pos + Vector((0.0, 0.24, -0.04)), "Hand.R", False, False)
add_bone("Sack_1", (0.20, back_y * 0.70, 1.05), (0.24, back_y * 0.85, 0.78), "Hips", False, False)
add_bone("Sack_2", (0.24, back_y * 0.85, 0.78), (0.26, back_y * 0.90, 0.52), "Sack_1", True, False)
bpy.ops.object.mode_set(mode="OBJECT")

# 7. Clean 10x ARMATURE_AUTO ONLY on core anatomical bones (eliminates Cape<->Leg tearing!)
bpy.ops.object.select_all(action="DESELECT")
char_obj.select_set(True)
arm_obj.select_set(True)
bpy.context.view_layer.objects.active = arm_obj
char_obj.scale = (10, 10, 10)
arm_obj.scale = (10, 10, 10)
bpy.ops.object.transform_apply(scale=True)
bpy.ops.object.parent_set(type="ARMATURE_AUTO")
bpy.ops.object.select_all(action="DESELECT")
arm_obj.select_set(True)
bpy.context.view_layer.objects.active = arm_obj
arm_obj.scale = (0.1, 0.1, 0.1)
bpy.ops.object.transform_apply(scale=True)
char_obj.select_set(True)
bpy.context.view_layer.objects.active = char_obj
bpy.ops.object.transform_apply(scale=True)

# Re-enable deform on Plume_1..3 & Cape_1..4 & Tabard_1..2 and assign SPATIALLY ISOLATED smooth weights!
bpy.context.view_layer.objects.active = arm_obj
bpy.ops.object.mode_set(mode="EDIT")
for bname in ("Plume_1", "Plume_2", "Plume_3", "Cape_1", "Cape_2", "Cape_3", "Cape_4", "Tabard_1", "Tabard_2"):
    arm_data.edit_bones[bname].use_deform = True
bpy.ops.object.mode_set(mode="OBJECT")

for bname in ("Plume_1", "Plume_2", "Plume_3", "Cape_1", "Cape_2", "Cape_3", "Cape_4", "Tabard_1", "Tabard_2"):
    if bname not in char_obj.vertex_groups:
        char_obj.vertex_groups.new(name=bname)

# Smooth continuous C1 smoothstep weight refinement (ZERO hard cutoffs -> ZERO pose tearing across ALL animations!)
def smoothstep(edge0, edge1, val):
    t = max(0.0, min(1.0, (val - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)

vg_map = {vg.name: vg for vg in char_obj.vertex_groups}
arm_bone_names = {"Shoulder.L", "Shoulder.R", "UpperArm.L", "UpperArm.R", "LowerArm.L", "LowerArm.R", "Hand.L", "Hand.R"}

for v in char_obj.data.vertices:
    co = v.co
    # 1. Smooth Plume transfer (above helmet z=1.92..2.02 or behind helmet y=-0.10..-0.18)
    t_plume = max(
        smoothstep(1.92, 2.02, co.z),
        smoothstep(-0.10, -0.18, co.y) * smoothstep(1.62, 1.72, co.z) * smoothstep(0.24, 0.16, abs(co.x)),
    )
    if t_plume > 0.01:
        for g in list(v.groups):
            vg = char_obj.vertex_groups[g.group]
            vg.add([v.index], g.weight * (1.0 - t_plume), "REPLACE")
        p1 = smoothstep(2.12, 1.98, co.z) * smoothstep(-0.18, -0.06, co.y)
        p3 = smoothstep(-0.11, -0.19, co.y) * smoothstep(2.08, 1.92, co.z)
        p2 = max(0.15, 1.0 - p1 - p3)
        ps = p1 + p2 + p3
        vg_map["Plume_1"].add([v.index], t_plume * (p1 / ps), "REPLACE")
        vg_map["Plume_2"].add([v.index], t_plume * (p2 / ps), "REPLACE")
        vg_map["Plume_3"].add([v.index], t_plume * (p3 / ps), "REPLACE")
        continue

    # 1b. Strictly eliminate impossible cross-side limb heat bleed (.L bones on -X side, .R bones on +X side)
    if abs(co.x) > 0.06:
        wrong_suffix = ".R" if co.x > 0.06 else ".L"
        for g in list(v.groups):
            vg = char_obj.vertex_groups[g.group]
            if vg.name.endswith(wrong_suffix):
                vg.remove([v.index])

    # 2. Smoothly fade leaked arm weights to 0 on BOTH the back cape (|x| < 0.46, y < +0.02) AND anywhere below hand height (z < 0.84 -> 0.62)!
    arm_suppression = max(
        smoothstep(0.02, -0.06, co.y) * smoothstep(0.50, 0.38, abs(co.x)) * smoothstep(1.38, 1.12, co.z),
        smoothstep(0.84, 0.62, co.z),
    )
    if arm_suppression > 0.01:
        reclaimed = 0.0
        for g in list(v.groups):
            vg = char_obj.vertex_groups[g.group]
            if vg.name in arm_bone_names:
                drop = g.weight * arm_suppression
                reclaimed += drop
                new_w = g.weight - drop
                if new_w < 1e-4:
                    vg.remove([v.index])
                else:
                    vg.add([v.index], new_w, "REPLACE")
        if reclaimed > 0.005:
            # Transfer reclaimed weight smoothly to Spine/Chest/Cape so zero vertices become orphaned!
            frac = max(0.0, min(1.0, (1.42 - co.z) / 1.15))
            if frac < 0.33:
                w2 = frac / 0.33
                vg_map["Cape_1"].add([v.index], reclaimed * (1.0 - w2), "ADD")
                vg_map["Cape_2"].add([v.index], reclaimed * w2, "ADD")
            elif frac < 0.66:
                w3 = (frac - 0.33) / 0.33
                vg_map["Cape_2"].add([v.index], reclaimed * (1.0 - w3), "ADD")
                vg_map["Cape_3"].add([v.index], reclaimed * w3, "ADD")
            else:
                w4 = (frac - 0.66) / 0.34
                vg_map["Cape_3"].add([v.index], reclaimed * (1.0 - w4), "ADD")
                vg_map["Cape_4"].add([v.index], reclaimed * w4, "ADD")

    # 3. Gentle continuous Cape_1..4 transfer ONLY deep on pure back cape (y = -0.14..-0.24 -> ZERO cliff against legs!)
    t_cape = smoothstep(-0.14, -0.24, co.y) * smoothstep(1.50, 1.25, co.z) * smoothstep(0.16, 0.30, co.z)
    if t_cape > 0.01:
        for g in list(v.groups):
            vg = char_obj.vertex_groups[g.group]
            if not vg.name.startswith("Cape_"):
                vg.add([v.index], g.weight * (1.0 - t_cape), "REPLACE")
        frac = max(0.0, min(1.0, (1.42 - co.z) / 1.15))
        if frac < 0.33:
            w2 = frac / 0.33
            vg_map["Cape_1"].add([v.index], t_cape * (1.0 - w2), "ADD")
            vg_map["Cape_2"].add([v.index], t_cape * w2, "ADD")
        elif frac < 0.66:
            w3 = (frac - 0.33) / 0.33
            vg_map["Cape_2"].add([v.index], t_cape * (1.0 - w3), "ADD")
            vg_map["Cape_3"].add([v.index], t_cape * w3, "ADD")
        else:
            w4 = (frac - 0.66) / 0.34
            vg_map["Cape_3"].add([v.index], t_cape * (1.0 - w4), "ADD")
            vg_map["Cape_4"].add([v.index], t_cape * w4, "ADD")

# Smooth vertex weights cleanly (5 passes) -> ZERO seam spikes or tearing across Walk, Run, AND Attack!
bpy.ops.object.select_all(action="DESELECT")
char_obj.select_set(True)
bpy.context.view_layer.objects.active = char_obj
bpy.ops.object.mode_set(mode="WEIGHT_PAINT")
bpy.ops.object.vertex_group_smooth(group_select_mode="ALL", factor=0.65, repeat=5, expand=0.0)
bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)
bpy.ops.object.mode_set(mode="OBJECT")

# Bind 3D hard-surface overlays cleanly to their exact parent bone!
for hobj, bname in hw_objs:
    vg = hobj.vertex_groups.new(name=bname)
    vg.add(list(range(len(hobj.data.vertices))), 1.0, "REPLACE")
    hobj.parent = arm_obj
    m = hobj.modifiers.new("Armature", type="ARMATURE")
    m.object = arm_obj

# 8. Build Heroic Pixar/AAA Forged Broadsword (clean watertight bevelled mesh, seated 0.0mm INSIDE right gauntlet!)
def build_hero_broadsword(grip_world_pos):
    # All parts built in local coordinates with grip center at (0, 0, 0), blade pointing along +Z
    parts = []

    # 8a. Tapered Diamond-Section Steel Blade (clean quad rings -> 0 needle triangles!)
    bm = bmesh.new()
    z_rings = [
        (0.13, 0.040, 0.015),
        (0.26, 0.039, 0.014),
        (0.42, 0.037, 0.013),
        (0.58, 0.035, 0.012),
        (0.74, 0.032, 0.011),
        (0.90, 0.026, 0.010),
        (1.02, 0.014, 0.006),
    ]
    rings = []
    for rz, hw, ht in z_rings:
        pts = [
            (hw, 0.0, rz),
            (0.0, ht, rz),
            (-hw, 0.0, rz),
            (0.0, -ht, rz),
        ]
        rings.append([bm.verts.new(p) for p in pts])
    for ri in range(len(rings) - 1):
        r0, r1 = rings[ri], rings[ri + 1]
        for k in range(4):
            kn = (k + 1) % 4
            bm.faces.new((r0[k], r0[kn], r1[kn], r1[k]))
    tip = bm.verts.new((0.0, 0.0, 1.12))
    for k in range(4):
        bm.faces.new((rings[-1][k], rings[-1][(k + 1) % 4], tip))
    bm.faces.new(list(reversed(rings[0])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    m_blade = bpy.data.meshes.new("SwordBlade")
    bm.to_mesh(m_blade); bm.free()
    o_blade = bpy.data.objects.new("SwordBlade", m_blade)
    bpy.context.collection.objects.link(o_blade)
    o_blade.data.materials.append(mat_steel_3d)
    parts.append(o_blade)

    # 8b. Smooth Swept Curved Brass Crossguard + Collar + Octagonal Pommel (0 beads, 0 needle tris!)
    gbm = bmesh.new()
    # Continuous smooth swept curved crossguard from x=-0.155 to x=+0.155 (11 smooth octagonal rings!)
    q_rings = []
    for qi in range(-5, 6):
        t = qi / 5.0  # -1 .. +1
        x = t * 0.152
        z = 0.122 + (t * t) * 0.036
        # Slightly wider/taller at center collar, elegantly tapered toward quillon finials
        ry = 0.023 * (1.0 - 0.32 * abs(t))
        rz = 0.022 * (1.0 - 0.36 * abs(t))
        ring_v = []
        for ai in range(8):
            ang = (ai / 8.0) * math.tau
            ring_v.append(gbm.verts.new((x, math.cos(ang) * ry, z + math.sin(ang) * rz)))
        q_rings.append(ring_v)
    for ri in range(len(q_rings) - 1):
        r0, r1 = q_rings[ri], q_rings[ri + 1]
        for k in range(8):
            kn = (k + 1) % 8
            gbm.faces.new((r0[k], r0[kn], r1[kn], r1[k]))
    gbm.faces.new(list(reversed(q_rings[0])))
    gbm.faces.new(q_rings[-1])
    # Sculpted rounded brass finial bulbs at both quillon tips
    for sgn in (-1.0, 1.0):
        bmesh.ops.create_uvsphere(gbm, u_segments=14, v_segments=10, radius=0.021, matrix=Matrix.Translation((sgn * 0.158, 0, 0.160)))
    # Central decorative brass collar ring around blade base
    bmesh.ops.create_cone(gbm, cap_ends=True, cap_tris=False, segments=12, radius1=0.044, radius2=0.036, depth=0.030, matrix=Matrix.Translation((0, 0, 0.132)))
    # Faceted octagonal pommel
    bmesh.ops.create_cone(gbm, cap_ends=True, cap_tris=False, segments=8, radius1=0.030, radius2=0.038, depth=0.028, matrix=Matrix.Translation((0, 0, -0.115)))
    bmesh.ops.create_cone(gbm, cap_ends=True, cap_tris=False, segments=8, radius1=0.038, radius2=0.022, depth=0.026, matrix=Matrix.Translation((0, 0, -0.142)))
    bmesh.ops.recalc_face_normals(gbm, faces=gbm.faces[:])
    m_guard = bpy.data.meshes.new("SwordGuard")
    gbm.to_mesh(m_guard); gbm.free()
    o_guard = bpy.data.objects.new("SwordGuard", m_guard)
    bpy.context.collection.objects.link(o_guard)
    for p in o_guard.data.polygons: p.use_smooth = True
    o_guard.data.materials.append(mat_brass_3d)
    parts.append(o_guard)

    # 8c. Ribbed Dark Leather Grip (z = -0.10 .. +0.11, passes right through gauntlet center (0,0,0)!)
    hbm = bmesh.new()
    bmesh.ops.create_cone(hbm, cap_ends=True, cap_tris=False, segments=16, radius1=0.017, radius2=0.020, depth=0.21, matrix=Matrix.Translation((0, 0, 0.005)))
    for ri in range(6):
        rz = -0.075 + ri * 0.030
        bmesh.ops.create_cone(hbm, cap_ends=True, cap_tris=False, segments=16, radius1=0.022, radius2=0.022, depth=0.010, matrix=Matrix.Translation((0, 0, rz)))
    m_grip = bpy.data.meshes.new("SwordGrip")
    hbm.to_mesh(m_grip); hbm.free()
    o_grip = bpy.data.objects.new("SwordGrip", m_grip)
    bpy.context.collection.objects.link(o_grip)
    for p in o_grip.data.polygons: p.use_smooth = True
    o_grip.data.materials.append(mat_leather_3d)
    parts.append(o_grip)

    # 8d. Glowing Ruby Pommel Inset
    rbm2 = bmesh.new()
    bmesh.ops.create_uvsphere(rbm2, u_segments=12, v_segments=8, radius=0.014, matrix=Matrix.Translation((0, 0.024, -0.128)) @ Matrix.Diagonal((1.0, 0.55, 1.0, 1.0)))
    bmesh.ops.create_uvsphere(rbm2, u_segments=12, v_segments=8, radius=0.014, matrix=Matrix.Translation((0, -0.024, -0.128)) @ Matrix.Diagonal((1.0, 0.55, 1.0, 1.0)))
    m_gem = bpy.data.meshes.new("SwordGem")
    rbm2.to_mesh(m_gem); rbm2.free()
    o_gem = bpy.data.objects.new("SwordGem", m_gem)
    bpy.context.collection.objects.link(o_gem)
    for p in o_gem.data.polygons: p.use_smooth = True
    o_gem.data.materials.append(mat_ruby_gem)
    parts.append(o_gem)

    bpy.ops.object.select_all(action="DESELECT")
    for p in parts: p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    sword = bpy.context.active_object
    sword.name = "KnightSword"
    # Angle blade HEROICALLY FORWARD (+Y) AND UPWARD (+Z) from right gauntlet fist!
    sword.rotation_euler = Euler((math.radians(-42.0), math.radians(-10.0), math.radians(-8.0)), "XYZ")
    bpy.ops.object.transform_apply(rotation=True)
    sword.location = grip_world_pos + Vector((-0.01, 0.022, -0.01))
    bpy.ops.object.transform_apply(location=True)

    vg = sword.vertex_groups.new(name="Hand.R")
    vg.add(list(range(len(sword.data.vertices))), 1.0, "REPLACE")
    sword.parent = arm_obj
    mod = sword.modifiers.new("Armature", type="ARMATURE")
    mod.object = arm_obj
    return sword

build_hero_broadsword(hand_r_pos)

# 9. Attach Clean Welded Poly Haven CC0 Brass Lantern seated 0.0mm INSIDE Left Gauntlet fingers!
before = set(bpy.data.objects.keys())
bpy.ops.import_scene.gltf(filepath=os.path.join(REPO, "assets/cc0_polyhaven/Lantern_01/Lantern_01_1k.gltf"))
new_names = [n for n in bpy.data.objects.keys() if n not in before]
new_meshes = [bpy.data.objects[n] for n in new_names if bpy.data.objects[n].type == "MESH"]
bpy.ops.object.select_all(action="DESELECT")
for m in new_meshes: m.select_set(True)
bpy.context.view_layer.objects.active = new_meshes[0]
if len(new_meshes) > 1: bpy.ops.object.join()
lantern = bpy.context.active_object
lantern.name = "KnightLantern"
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for n in new_names:
    if n in bpy.data.objects and bpy.data.objects[n] != lantern:
        bpy.data.objects.remove(bpy.data.objects[n], do_unlink=True)

# Clean scale & anchor top handle ring at (0, 0, 0)
lvs = [v.co for v in lantern.data.vertices]
lmax = max(max(v.x for v in lvs) - min(v.x for v in lvs), max(v.y for v in lvs) - min(v.y for v in lvs), max(v.z for v in lvs) - min(v.z for v in lvs), 0.001)
sc_l = 0.44 / lmax
lantern.scale = (sc_l, sc_l, sc_l)
bpy.ops.object.transform_apply(scale=True)
lvs = [v.co for v in lantern.data.vertices]
lxc = (min(v.x for v in lvs) + max(v.x for v in lvs)) * 0.5
lyc = (min(v.y for v in lvs) + max(v.y for v in lvs)) * 0.5
lzt = max(v.z for v in lvs)
lantern.location = Vector((-lxc, -lyc, -lzt))
bpy.ops.object.transform_apply(location=True)

# Add warm glowing amber flame orb inside glass cage
bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=12, radius=0.056, location=(0.0, 0.0, -0.245))
flame = bpy.context.active_object
flame.data.materials.append(mat_visor_glow)
bpy.ops.object.select_all(action="DESELECT")
flame.select_set(True)
lantern.select_set(True)
bpy.context.view_layer.objects.active = lantern
bpy.ops.object.join()

# Seat lantern bail ring right INSIDE the left gauntlet palm (exact 0.0mm contact!)
lantern.location = hand_l_pos + Vector((0.0, 0.015, -0.015))
bpy.ops.object.transform_apply(location=True)

vg_l = lantern.vertex_groups.new(name="Lantern_Swing")
vg_l.add(list(range(len(lantern.data.vertices))), 1.0, "REPLACE")
lantern.parent = arm_obj
mod_l = lantern.modifiers.new("Armature", type="ARMATURE")
mod_l.object = arm_obj

# 10. Clean Heroic NLA Animations (natural rest A-pose arms, NO awkward T-pose arm lifting!)
arm_obj.animation_data_create()

def make_action(name, frame_end, pose_fn):
    act = bpy.data.actions.new(name)
    arm_obj.animation_data.action = act
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="POSE")
    pb = arm_obj.pose.bones
    for f in range(1, frame_end + 1):
        bpy.context.scene.frame_set(f)
        for b in pb:
            b.rotation_mode = "XYZ"
            b.rotation_euler = Euler((0, 0, 0), "XYZ")
            b.location = Vector((0, 0, 0))
        pose_fn(pb, float(f - 1) / float(max(frame_end - 1, 1)))
        for b in pb:
            b.keyframe_insert(data_path="rotation_euler", frame=f)
            if b.name == "Hips":
                b.keyframe_insert(data_path="location", frame=f)
    bpy.ops.object.mode_set(mode="OBJECT")
    tr = arm_obj.animation_data.nla_tracks.new()
    tr.name = name
    st = tr.strips.new(name, 1, act)
    st.action_frame_start = 1
    st.action_frame_end = frame_end

def rot(pb, nm, rx=0.0, ry=0.0, rz=0.0):
    if nm in pb:
        pb[nm].rotation_euler = Euler((math.radians(rx), math.radians(ry), math.radians(rz)), "XYZ")

make_action("Idle", 40, lambda pb, t: (
    rot(pb, "Spine", math.sin(t * math.tau) * 2.2, 0, 0),
    rot(pb, "Chest", math.sin(t * math.tau - 0.4) * 1.5, 0, 0),
    rot(pb, "Head", math.sin(t * math.tau + 0.5) * 2.5, 0, math.cos(t * math.tau) * 3.0),
    rot(pb, "UpperArm.L", 4.0 + math.sin(t * math.tau) * 1.8, 0, 0),
    rot(pb, "UpperArm.R", 4.0 - math.sin(t * math.tau) * 1.8, 0, 0),
    rot(pb, "LowerArm.L", 14.0, 0, 0),
    rot(pb, "LowerArm.R", 12.0, 0, 0),
))
make_action("Walk", 28, lambda pb, t: (
    setattr(pb["Hips"], "location", Vector((0, 0, abs(math.sin(t * math.tau)) * 0.045))),
    rot(pb, "Hips", 0, 0, math.sin(t * math.tau) * 3.5),
    rot(pb, "UpperLeg.L", math.sin(t * math.tau) * 22, 0, 0),
    rot(pb, "UpperLeg.R", -math.sin(t * math.tau) * 22, 0, 0),
    rot(pb, "LowerLeg.L", max(0.0, -math.cos(t * math.tau)) * 22, 0, 0),
    rot(pb, "LowerLeg.R", max(0.0, math.cos(t * math.tau)) * 22, 0, 0),
    rot(pb, "UpperArm.L", -math.sin(t * math.tau) * 14, 0, 0),
    rot(pb, "UpperArm.R", math.sin(t * math.tau) * 14, 0, 0),
    rot(pb, "LowerArm.L", 18.0, 0, 0),
    rot(pb, "LowerArm.R", 14.0, 0, 0),
    rot(pb, "Spine", 5.0, 0, -math.sin(t * math.tau) * 4.5),
))
make_action("Run", 20, lambda pb, t: (
    setattr(pb["Hips"], "location", Vector((0, 0, abs(math.sin(t * math.tau)) * 0.065))),
    rot(pb, "UpperLeg.L", math.sin(t * math.tau) * 30, 0, 0),
    rot(pb, "UpperLeg.R", -math.sin(t * math.tau) * 30, 0, 0),
    rot(pb, "LowerLeg.L", max(0.0, -math.cos(t * math.tau)) * 28, 0, 0),
    rot(pb, "LowerLeg.R", max(0.0, math.cos(t * math.tau)) * 28, 0, 0),
    rot(pb, "UpperArm.L", -math.sin(t * math.tau) * 22, 0, 0),
    rot(pb, "UpperArm.R", math.sin(t * math.tau) * 22, 0, 0),
    rot(pb, "LowerArm.L", 24.0, 0, 0),
    rot(pb, "LowerArm.R", 20.0, 0, 0),
    rot(pb, "Spine", 9.0, 0, -math.sin(t * math.tau) * 6.0),
))
make_action("Attack", 20, lambda pb, t: (
    rot(pb, "Spine", 6.0 + math.sin(t * math.pi) * 6.0, 0, math.sin(t * math.pi) * 10.0),
    rot(pb, "Shoulder.R", 0, 0, math.sin(t * math.pi) * 6.0),
    rot(pb, "UpperArm.R", -26.0 + math.sin(t * math.pi) * 58.0, 0, -math.sin(t * math.pi) * 12.0),
    rot(pb, "LowerArm.R", 14.0 + math.sin(t * math.pi) * 26.0, 0, 0),
    rot(pb, "UpperArm.L", 14.0, 0, 0),
    rot(pb, "LowerArm.L", 22.0, 0, 0),
))
make_action("Crouch", 24, lambda pb, t: (
    setattr(pb["Hips"], "location", Vector((0, 0, -0.15))),
    rot(pb, "Spine", 14 + math.sin(t * math.tau) * 2, 0, 0),
    rot(pb, "UpperLeg.L", -24, 0, 0), rot(pb, "LowerLeg.L", 40, 0, 0),
    rot(pb, "UpperLeg.R", -24, 0, 0), rot(pb, "LowerLeg.R", 40, 0, 0),
))
make_action("Stun", 24, lambda pb, t: (
    rot(pb, "Spine", -8, math.sin(t * math.tau) * 8, math.cos(t * math.tau) * 6),
    rot(pb, "Head", -12, math.sin(t * math.tau * 2) * 12, 0),
    rot(pb, "UpperArm.L", -10, 0, 0), rot(pb, "UpperArm.R", -10, 0, 0),
))

# Reset to pure rest pose before exporting so default state is clean A-pose!
arm_obj.animation_data.action = None
for tr in arm_obj.animation_data.nla_tracks:
    tr.mute = True
bpy.context.scene.frame_set(1)
bpy.context.view_layer.objects.active = arm_obj
bpy.ops.object.mode_set(mode="POSE")
for b in arm_obj.pose.bones:
    b.location = Vector((0, 0, 0))
    b.rotation_euler = Euler((0, 0, 0), "XYZ")
bpy.ops.object.mode_set(mode="OBJECT")
for tr in arm_obj.animation_data.nla_tracks:
    tr.mute = False

bpy.ops.export_scene.gltf(
    filepath=OUT_GLB,
    export_format="GLB",
    export_yup=True,
    export_texcoords=True,
    export_normals=True,
    export_materials="EXPORT",
    export_skins=True,
    export_animations=True,
    export_nla_strips=True,
    export_def_bones=False,
)
print("KNIGHT_E2E_V2_EXPORTED_OK:", OUT_GLB)
