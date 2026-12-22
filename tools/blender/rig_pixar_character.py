import bpy
import bmesh
import math
import os
import sys
from mathutils import Vector, Euler, Matrix

argv = sys.argv
args = argv[argv.index("--") + 1:] if "--" in argv else []
if len(args) < 3:
    print("Usage: blender --background --python rig_pixar_character.py -- <input_glb> <output_glb> <archetype> [target_height] [target_tris]")
    sys.exit(1)

input_glb = os.path.abspath(args[0])
output_glb = os.path.abspath(args[1])
archetype = args[2].lower()
default_heights = {
    "knight": 2.22,
    "gnome": 0.78,
    "witch": 1.88,
    "goblin": 1.35,
    "wizard": 2.05,
    "mouse": 0.62,
    "owl": 1.45,
}
target_height = float(args[3]) if len(args) > 3 else default_heights.get(archetype, 1.80)
target_tris = int(args[4]) if len(args) > 4 else 48000
os.makedirs(os.path.dirname(output_glb), exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
if input_glb.lower().endswith(".obj"):
    bpy.ops.wm.obj_import(filepath=input_glb)
    # Wire metallic & roughness PBR maps from Hunyuan3D-2.1 Paint output
    base_no_ext = input_glb[:-4]
    for mat in bpy.data.materials:
        if not mat.use_nodes:
            continue
        nt = mat.node_tree
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if not bsdf:
            continue
        import numpy as np
        for suffix, inp_name in [("_metallic.jpg", "Metallic"), ("_roughness.jpg", "Roughness")]:
            map_path = base_no_ext + suffix
            if os.path.exists(map_path):
                img = bpy.data.images.load(map_path)
                img.colorspace_settings.name = "Non-Color"
                px = np.array(img.pixels[:], dtype=np.float32).reshape((-1, 4))
                if inp_name == "Roughness":
                    lo, hi = (0.30, 0.88) if archetype == "knight" else (0.58, 0.96)
                    px[:, :3] = lo + px[:, :3] * (hi - lo)
                elif inp_name == "Metallic" and archetype != "knight":
                    px[:, :3] = px[:, :3] * 0.25
                img.pixels.foreach_set(px.ravel())
                img.update()
                img.pack()
                tex = nt.nodes.new("ShaderNodeTexImage")
                tex.image = img
                nt.links.new(tex.outputs["Color"], bsdf.inputs[inp_name])
else:
    bpy.ops.import_scene.gltf(filepath=input_glb)

mesh_objs = [o for o in bpy.data.objects if o.type == "MESH"]
if not mesh_objs:
    raise RuntimeError(f"No meshes found in {input_glb}")

# Apply transforms and join into one clean character mesh
bpy.ops.object.select_all(action="DESELECT")
for obj in mesh_objs:
    obj.select_set(True)
bpy.context.view_layer.objects.active = mesh_objs[0]
if len(mesh_objs) > 1:
    bpy.ops.object.join()
char_obj = bpy.context.active_object
char_obj.name = f"{archetype.capitalize()}Mesh"
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

# Remove any empty/non-mesh leftovers from raw import
for obj in list(bpy.data.objects):
    if obj != char_obj:
        bpy.data.objects.remove(obj, do_unlink=True)

# Weld split OBJ vertices (preserving UV seams cleanly) & remove tiny floating islands
bm = bmesh.new()
bm.from_mesh(char_obj.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
bm.verts.ensure_lookup_table()
visited = set()
components = []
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
    components.append(comp)

if len(components) > 1:
    largest = max(len(c) for c in components)
    to_del = []
    for c in components:
        if len(c) < max(20, int(largest * 0.01)):
            to_del.extend(c)
    if to_del:
        bmesh.ops.delete(bm, geom=to_del, context="VERTS")
bm.to_mesh(char_obj.data)
bm.free()

# Decimate if above target_tris while preserving UVs and texture borders
char_obj.data.calc_loop_triangles()
orig_tris = len(char_obj.data.loop_triangles)
if orig_tris > target_tris * 1.15:
    mod = char_obj.modifiers.new("Decimate", type="DECIMATE")
    mod.ratio = max(0.12, min(0.95, float(target_tris) / float(orig_tris)))
    mod.use_collapse_triangulate = False
    bpy.ops.object.modifier_apply(modifier=mod.name)

# Ensure smooth shading
for poly in char_obj.data.polygons:
    poly.use_smooth = True

# Normalize scale, center X/Y, and ground Z = 0.000
# Hunyuan3D-2.1 outputs facing +Y (or +X depending on convention); verify front faces +Y in Blender -> -Z in Godot.
# Hunyuan3D-2.1 default glb exports with front facing +Z in glTF, which imports into Blender as -Y!
# Rotating +180° around Z makes it face +Y in Blender, which exports as -Z forward in Godot!
# Let's check width (X) vs depth (Y): A-pose characters are wider along X than deep along Y!
verts_co = [v.co.copy() for v in char_obj.data.vertices]
xs = [v.x for v in verts_co]
ys = [v.y for v in verts_co]
zs = [v.z for v in verts_co]
span_x = max(xs) - min(xs)
span_y = max(ys) - min(ys)

# If character came in rotated 90° around Z (deeper than wide in A-pose), rotate 90° first
if archetype in ("knight", "gnome", "witch", "goblin", "wizard", "mouse") and span_y > span_x * 1.15:
    char_obj.rotation_euler.z += math.pi * 0.5
    bpy.ops.object.transform_apply(rotation=True)

# Rotate 180° so glTF +Z front (Blender -Y) becomes Blender +Y front (Godot -Z forward!)
char_obj.rotation_euler.z += math.pi
bpy.ops.object.transform_apply(rotation=True)

verts_co = [v.co.copy() for v in char_obj.data.vertices]
min_x, max_x = min(v.x for v in verts_co), max(v.x for v in verts_co)
min_y, max_y = min(v.y for v in verts_co), max(v.y for v in verts_co)
min_z, max_z = min(v.z for v in verts_co), max(v.z for v in verts_co)
cur_h = max(max_z - min_z, 0.001)
scale_f = target_height / cur_h

char_obj.scale = (scale_f, scale_f, scale_f)
bpy.ops.object.transform_apply(scale=True)

verts_co = [v.co.copy() for v in char_obj.data.vertices]
min_x, max_x = min(v.x for v in verts_co), max(v.x for v in verts_co)
min_y, max_y = min(v.y for v in verts_co), max(v.y for v in verts_co)
min_z, max_z = min(v.z for v in verts_co), max(v.z for v in verts_co)
cx = (min_x + max_x) * 0.5
cy = (min_y + max_y) * 0.5
char_obj.location = Vector((-cx, -cy, -min_z))
bpy.ops.object.transform_apply(location=True)

verts_co = [v.co.copy() for v in char_obj.data.vertices]
min_x, max_x = min(v.x for v in verts_co), max(v.x for v in verts_co)
min_y, max_y = min(v.y for v in verts_co), max(v.y for v in verts_co)
min_z, max_z = min(v.z for v in verts_co), max(v.z for v in verts_co)
H = max_z - min_z
W = (max_x - min_x) * 0.5

def slice_x_bounds(z0_frac, z1_frac):
    z0, z1 = min_z + H * z0_frac, min_z + H * z1_frac
    pts = [v for v in verts_co if z0 <= v.z <= z1]
    if not pts:
        return (-W * 0.4, W * 0.4, 0.0)
    return (min(v.x for v in pts), max(v.x for v in pts), sum(v.y for v in pts) / len(pts))

def slice_y_bounds(z0_frac, z1_frac, x_abs_max=99.0):
    z0, z1 = min_z + H * z0_frac, min_z + H * z1_frac
    pts = [v for v in verts_co if z0 <= v.z <= z1 and abs(v.x) <= x_abs_max]
    if not pts:
        return (-0.1, 0.1)
    return (min(v.y for v in pts), max(v.y for v in pts))

# Enhance PBR materials so they look lush under Godot ACES + moonlight (prevent overly shiny plastic)
for mat in char_obj.data.materials:
    if mat and mat.use_nodes:
        bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf and not bsdf.inputs["Roughness"].is_linked:
            bsdf.inputs["Roughness"].default_value = max(0.45, bsdf.inputs["Roughness"].default_value)

# Build proportioned Armature with core bones + secondary spring-physics bone chains
arm_data = bpy.data.armatures.new(f"{archetype.capitalize()}Rig")
arm_obj = bpy.data.objects.new(f"{archetype.capitalize()}Rig", arm_data)
bpy.context.collection.objects.link(arm_obj)
bpy.context.view_layer.objects.active = arm_obj
bpy.ops.object.mode_set(mode="EDIT")
eb = arm_data.edit_bones

def add_bone(name, head, tail, parent=None, connected=False):
    b = eb.new(name)
    b.head = Vector(head)
    b.tail = Vector(tail)
    if (b.tail - b.head).length < 0.01:
        b.tail = b.head + Vector((0.0, 0.0, 0.05))
    if parent:
        b.parent = eb[parent]
        b.use_connect = connected
    return b

if archetype == "owl":
    add_bone("Hips", (0, 0, H * 0.25), (0, 0, H * 0.48))
    add_bone("Chest", (0, 0, H * 0.48), (0, 0, H * 0.72), "Hips", True)
    add_bone("Head", (0, 0, H * 0.72), (0, 0, H * 0.94), "Chest", True)
    add_bone("Tuft_L", (W * 0.35, 0, H * 0.88), (W * 0.62, -0.02, H * 1.02), "Head")
    add_bone("Tuft_R", (-W * 0.35, 0, H * 0.88), (-W * 0.62, -0.02, H * 1.02), "Head")
    add_bone("Wing_L", (W * 0.45, -0.02, H * 0.65), (W * 0.85, -0.08, H * 0.30), "Chest")
    add_bone("Wing_R", (-W * 0.45, -0.02, H * 0.65), (-W * 0.85, -0.08, H * 0.30), "Chest")
    add_bone("Tail_1", (0, min_y * 0.65, H * 0.28), (0, min_y * 0.95, H * 0.14), "Hips")
    add_bone("Foot.L", (W * 0.24, 0.02, H * 0.18), (W * 0.24, 0.12, H * 0.02), "Hips")
    add_bone("Foot.R", (-W * 0.24, 0.02, H * 0.18), (-W * 0.24, 0.12, H * 0.02), "Hips")
else:
    # Proportion presets matched to each stylized Pixar character
    if archetype == "gnome":
        hip_z, spine_z, chest_z, neck_z, head_z = 0.28, 0.38, 0.50, 0.56, 0.76
        sh_x, el_x, ha_x = W * 0.38, W * 0.68, W * 0.92
        sh_z, el_z, ha_z = 0.50, 0.39, 0.29
        leg_x, kn_z, ft_z = W * 0.20, 0.16, 0.04
    elif archetype == "mouse":
        hip_z, spine_z, chest_z, neck_z, head_z = 0.28, 0.38, 0.50, 0.56, 0.86
        sh_x, el_x, ha_x = W * 0.36, W * 0.66, W * 0.92
        sh_z, el_z, ha_z = 0.50, 0.42, 0.34
        leg_x, kn_z, ft_z = W * 0.20, 0.16, 0.04
    elif archetype == "goblin":
        hip_z, spine_z, chest_z, neck_z, head_z = 0.36, 0.48, 0.62, 0.70, 0.95
        sh_x, el_x, ha_x = W * 0.34, W * 0.64, W * 0.90
        sh_z, el_z, ha_z = 0.62, 0.50, 0.37
        leg_x, kn_z, ft_z = W * 0.18, 0.20, 0.05
    elif archetype == "witch":
        hip_z, spine_z, chest_z, neck_z, head_z = 0.42, 0.52, 0.64, 0.70, 0.84
        sh_x, el_x, ha_x = W * 0.28, W * 0.62, W * 0.90
        sh_z, el_z, ha_z = 0.63, 0.53, 0.42
        leg_x, kn_z, ft_z = W * 0.15, 0.22, 0.04
    elif archetype == "wizard":
        hip_z, spine_z, chest_z, neck_z, head_z = 0.44, 0.54, 0.67, 0.74, 0.92
        sh_x, el_x, ha_x = W * 0.30, W * 0.62, W * 0.90
        sh_z, el_z, ha_z = 0.66, 0.56, 0.44
        leg_x, kn_z, ft_z = W * 0.14, 0.22, 0.05
    else:  # knight
        hip_z, spine_z, chest_z, neck_z, head_z = 0.44, 0.55, 0.68, 0.75, 0.88
        sh_x, el_x, ha_x = W * 0.36, W * 0.66, W * 0.90
        sh_z, el_z, ha_z = 0.68, 0.55, 0.42
        leg_x, kn_z, ft_z = W * 0.19, 0.24, 0.05

    add_bone("Hips", (0, 0, H * hip_z), (0, 0, H * spine_z))
    add_bone("Spine", (0, 0, H * spine_z), (0, 0, H * chest_z), "Hips", True)
    add_bone("Chest", (0, 0, H * chest_z), (0, 0, H * neck_z), "Spine", True)
    add_bone("Neck", (0, 0, H * neck_z), (0, 0, H * (neck_z + 0.04)), "Chest", True)
    add_bone("Head", (0, 0, H * (neck_z + 0.04)), (0, 0, H * head_z), "Neck", True)

    # Arms (Left is +X when facing +Y, Right is -X)
    for side, sgn in (("L", 1.0), ("R", -1.0)):
        add_bone(f"Shoulder.{side}", (sgn * sh_x * 0.45, 0, H * sh_z), (sgn * sh_x, 0, H * sh_z), "Chest")
        add_bone(f"UpperArm.{side}", (sgn * sh_x, 0, H * sh_z), (sgn * el_x, 0, H * el_z), f"Shoulder.{side}", True)
        add_bone(f"LowerArm.{side}", (sgn * el_x, 0, H * el_z), (sgn * ha_x, 0, H * ha_z), f"UpperArm.{side}", True)
        add_bone(f"Hand.{side}", (sgn * ha_x, 0, H * ha_z), (sgn * (ha_x + 0.08 * H), 0, H * (ha_z - 0.05)), f"LowerArm.{side}", True)

    if archetype == "wizard":
        add_bone("RobeTrail_1", (0, 0, H * 0.42), (0, -0.02, H * 0.28), "Hips")
        add_bone("RobeTrail_2", (0, -0.02, H * 0.28), (0, -0.03, H * 0.14), "RobeTrail_1", True)
        add_bone("RobeTrail_3", (0, -0.03, H * 0.14), (0, -0.02, H * 0.02), "RobeTrail_2", True)
    else:
        for side, sgn in (("L", 1.0), ("R", -1.0)):
            add_bone(f"UpperLeg.{side}", (sgn * leg_x, 0, H * hip_z), (sgn * leg_x, 0.01, H * kn_z), "Hips")
            add_bone(f"LowerLeg.{side}", (sgn * leg_x, 0.01, H * kn_z), (sgn * leg_x, -0.01, H * ft_z), f"UpperLeg.{side}", True)
            add_bone(f"Foot.{side}", (sgn * leg_x, -0.01, H * ft_z), (sgn * leg_x, 0.10 * H, H * 0.01), f"LowerLeg.{side}", True)

    # Secondary spring-physics chains (exact zones on mesh!)
    back_y = min_y * 0.72
    front_y = max_y * 0.72

    if archetype == "knight":
        add_bone("Plume_1", (0, -0.02, H * 0.87), (0, -0.07, H * 0.94), "Head")
        add_bone("Plume_2", (0, -0.07, H * 0.94), (0, -0.14, H * 0.99), "Plume_1", True)
        add_bone("Plume_3", (0, -0.14, H * 0.99), (0, -0.18, H * 0.90), "Plume_2", True)
        add_bone("Cape_1", (0, back_y * 0.75, H * 0.70), (0, back_y * 0.88, H * 0.54), "Chest")
        add_bone("Cape_2", (0, back_y * 0.88, H * 0.54), (0, back_y * 0.96, H * 0.38), "Cape_1", True)
        add_bone("Cape_3", (0, back_y * 0.96, H * 0.38), (0, back_y * 1.02, H * 0.22), "Cape_2", True)
        add_bone("Cape_4", (0, back_y * 1.02, H * 0.22), (0, back_y * 1.05, H * 0.12), "Cape_3", True)
        add_bone("Tabard_1", (0, front_y * 0.82, H * 0.44), (0, front_y * 0.88, H * 0.33), "Hips")
        add_bone("Tabard_2", (0, front_y * 0.88, H * 0.33), (0, front_y * 0.90, H * 0.23), "Tabard_1", True)
        # Socket bones for mounted props (Lantern + Sword + Sack)
        add_bone("Lantern_Swing", (ha_x + 0.02 * H, 0.04, H * ha_z - 0.04), (ha_x + 0.02 * H, 0.04, H * ha_z - 0.36), "Hand.L")
        add_bone("Sword_Socket", (-ha_x - 0.02 * H, 0.04, H * ha_z), (-ha_x - 0.08 * H, 0.28, H * ha_z - 0.10), "Hand.R")
        add_bone("Sack_1", (W * 0.28, back_y * 0.55, H * 0.48), (W * 0.34, back_y * 0.75, H * 0.36), "Hips")
        add_bone("Sack_2", (W * 0.34, back_y * 0.75, H * 0.36), (W * 0.36, back_y * 0.80, H * 0.24), "Sack_1", True)
    elif archetype == "gnome":
        add_bone("Hat_1", (0, 0, H * 0.72), (0, -0.01, H * 0.82), "Head")
        add_bone("Hat_2", (0, -0.01, H * 0.82), (0.01, -0.02, H * 0.92), "Hat_1", True)
        add_bone("Hat_3", (0.01, -0.02, H * 0.92), (0.02, -0.03, H * 1.00), "Hat_2", True)
        add_bone("Beard_1", (0, front_y * 0.75, H * 0.56), (0, front_y * 0.88, H * 0.48), "Head")
        add_bone("Beard_2", (0, front_y * 0.88, H * 0.48), (0, front_y * 0.82, H * 0.38), "Beard_1", True)
        add_bone("Ear_L", (W * 0.34, 0.0, H * 0.63), (W * 0.54, -0.02, H * 0.66), "Head")
        add_bone("Ear_R", (-W * 0.34, 0.0, H * 0.63), (-W * 0.54, -0.02, H * 0.66), "Head")
        add_bone("Pouch_Swing", (W * 0.30, front_y * 0.45, H * 0.30), (W * 0.34, front_y * 0.48, H * 0.20), "Hips")
    elif archetype == "witch":
        add_bone("Hat_1", (0, 0, H * 0.82), (0, -0.02, H * 0.90), "Head")
        add_bone("Hat_2", (0, -0.02, H * 0.90), (0.04, -0.04, H * 0.99), "Hat_1", True)
        add_bone("Braid_L", (W * 0.14, front_y * 0.55, H * 0.72), (W * 0.16, front_y * 0.65, H * 0.56), "Head")
        add_bone("Braid_R", (-W * 0.14, front_y * 0.55, H * 0.72), (-W * 0.16, front_y * 0.65, H * 0.56), "Head")
        add_bone("Cape_1", (0, back_y * 0.75, H * 0.66), (0, back_y * 0.90, H * 0.46), "Chest")
        add_bone("Cape_2", (0, back_y * 0.90, H * 0.46), (0, back_y * 0.98, H * 0.24), "Cape_1", True)
    elif archetype == "goblin":
        add_bone("Ear_L", (W * 0.24, 0, H * 0.80), (W * 0.56, -0.04, H * 0.86), "Head")
        add_bone("Ear_R", (-W * 0.24, 0, H * 0.80), (-W * 0.56, -0.04, H * 0.86), "Head")
        add_bone("Pack_Swing", (0, back_y * 0.75, H * 0.66), (0, back_y * 0.98, H * 0.50), "Chest")
        add_bone("Pouch_Swing", (W * 0.28, front_y * 0.55, H * 0.40), (W * 0.30, front_y * 0.60, H * 0.28), "Hips")
    elif archetype == "wizard":
        add_bone("Beard_1", (0, front_y * 0.75, H * 0.70), (0, front_y * 0.88, H * 0.56), "Head")
        add_bone("Beard_2", (0, front_y * 0.88, H * 0.56), (0, front_y * 0.82, H * 0.42), "Beard_1", True)
        add_bone("Cape_1", (0, back_y * 0.75, H * 0.68), (0, back_y * 0.92, H * 0.45), "Chest")
        add_bone("Cape_2", (0, back_y * 0.92, H * 0.45), (0, back_y * 0.98, H * 0.24), "Cape_1", True)
    elif archetype == "mouse":
        add_bone("Ear_L", (W * 0.28, 0, H * 0.74), (W * 0.50, -0.01, H * 0.82), "Head")
        add_bone("Ear_R", (-W * 0.28, 0, H * 0.74), (-W * 0.50, -0.01, H * 0.82), "Head")
        add_bone("Cape_1", (0, back_y * 0.70, H * 0.54), (0, back_y * 0.92, H * 0.36), "Chest")
        add_bone("Cape_2", (0, back_y * 0.92, H * 0.36), (0, back_y * 1.00, H * 0.18), "Cape_1", True)
        add_bone("Tail_1", (0, back_y * 0.60, H * 0.16), (-W * 0.25, back_y * 0.95, H * 0.08), "Hips")
        add_bone("Tail_2", (-W * 0.25, back_y * 0.95, H * 0.08), (-W * 0.55, back_y * 0.85, H * 0.04), "Tail_1", True)

bpy.ops.object.mode_set(mode="OBJECT")

# Parent mesh with Automatic Heat Weights (try 10x scale first so Blender's heat solver handles thin capes/plates cleanly)
bpy.ops.object.select_all(action="DESELECT")
char_obj.select_set(True)
arm_obj.select_set(True)
bpy.context.view_layer.objects.active = arm_obj
char_obj.scale = (10.0, 10.0, 10.0)
arm_obj.scale = (10.0, 10.0, 10.0)
bpy.ops.object.transform_apply(scale=True)
try:
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
except Exception as e:
    print(f"ARMATURE_AUTO warning ({e}), falling back to smooth distance weights")
    bpy.ops.object.parent_set(type="ARMATURE_NAME")
bpy.ops.object.select_all(action="DESELECT")
arm_obj.select_set(True)
bpy.context.view_layer.objects.active = arm_obj
arm_obj.scale = (0.1, 0.1, 0.1)
bpy.ops.object.transform_apply(scale=True)
char_obj.select_set(True)
bpy.context.view_layer.objects.active = char_obj
bpy.ops.object.transform_apply(scale=True)

# Guarantee EVERY vertex has smooth skin weights (multi-bone inverse-distance fallback if heat weighting missed any verts)
deform_bones = [b for b in arm_data.bones if not b.name.endswith("_Socket") and b.name not in ("Lantern_Swing", "Sack_1", "Sack_2")]
vg_map = {vg.name: vg for vg in char_obj.vertex_groups}
for b in arm_data.bones:
    if b.name not in vg_map:
        vg_map[b.name] = char_obj.vertex_groups.new(name=b.name)

bone_segs = [(b.name, b.head_local.copy(), b.tail_local.copy()) for b in deform_bones]

def dist_to_seg(pt, a, b):
    ab = b - a
    denom = ab.length_squared
    if denom < 1e-8:
        return (pt - a).length
    t = max(0.0, min(1.0, (pt - a).dot(ab) / denom))
    return (pt - (a + ab * t)).length

fixed_verts = 0
for v in char_obj.data.vertices:
    total_w = sum(g.weight for g in v.groups)
    if total_w < 0.01:
        dists = [(dist_to_seg(v.co, a, b), name) for name, a, b in bone_segs]
        dists.sort(key=lambda item: item[0])
        top = dists[:3]
        inv = [(1.0 / ((d + 0.04) ** 3), name) for d, name in top]
        s_inv = sum(w for w, _ in inv)
        for w, name in inv:
            vg_map[name].add([v.index], w / s_inv, "REPLACE")
        fixed_verts += 1
print(f"SKINNING: total_verts={len(char_obj.data.vertices)} fallback_fixed={fixed_verts}")

# For Knight: mount REAL CC0 Poly Haven Lantern_01 (warm amber glow!) + antique_estoc sword!
if archetype == "knight":
    repo_root = os.path.abspath(os.path.join(os.path.dirname(output_glb), "..", ".."))
    lantern_gltf = os.path.join(repo_root, "assets", "cc0_polyhaven", "Lantern_01", "Lantern_01_1k.gltf")
    sword_gltf = os.path.join(repo_root, "assets", "cc0_polyhaven", "antique_estoc", "antique_estoc_1k.gltf")

    def import_and_attach_prop(gltf_path, prop_name, bone_name, target_len, local_offset, local_rot_deg, emissive_glass=False):
        if not os.path.exists(gltf_path):
            print(f"Prop not found: {gltf_path}")
            return
        before_names = set(bpy.data.objects.keys())
        bpy.ops.import_scene.gltf(filepath=gltf_path)
        new_names = [n for n in bpy.data.objects.keys() if n not in before_names]
        new_meshes = [bpy.data.objects[n] for n in new_names if bpy.data.objects[n].type == "MESH"]
        if not new_meshes:
            return
        bpy.ops.object.select_all(action="DESELECT")
        for m in new_meshes:
            m.select_set(True)
        bpy.context.view_layer.objects.active = new_meshes[0]
        if len(new_meshes) > 1:
            bpy.ops.object.join()
        prop_obj = bpy.context.active_object
        prop_obj.name = prop_name
        bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        for n in new_names:
            if n in bpy.data.objects and bpy.data.objects[n] != prop_obj:
                bpy.data.objects.remove(bpy.data.objects[n], do_unlink=True)

        pvs = [v.co for v in prop_obj.data.vertices]
        px0, px1 = min(v.x for v in pvs), max(v.x for v in pvs)
        py0, py1 = min(v.y for v in pvs), max(v.y for v in pvs)
        pz0, pz1 = min(v.z for v in pvs), max(v.z for v in pvs)
        pmax = max(px1 - px0, py1 - py0, pz1 - pz0, 0.001)
        sc = target_len / pmax
        prop_obj.scale = (sc, sc, sc)
        bpy.ops.object.transform_apply(scale=True)

        # Anchor top-center for lantern, grip-center for sword
        pvs = [v.co for v in prop_obj.data.vertices]
        pxc = (min(v.x for v in pvs) + max(v.x for v in pvs)) * 0.5
        pyc = (min(v.y for v in pvs) + max(v.y for v in pvs)) * 0.5
        if prop_name == "KnightLantern":
            pza = max(v.z for v in pvs)
        else:
            pza = min(v.z for v in pvs) + (max(v.z for v in pvs) - min(v.z for v in pvs)) * 0.20
        prop_obj.location = Vector((-pxc, -pyc, -pza))
        bpy.ops.object.transform_apply(location=True)

        if emissive_glass:
            # Add warm glowing amber inner flame bulb inside the lantern!
            bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=12, radius=target_len * 0.14, location=(0, 0, -target_len * 0.55))
            flame = bpy.context.active_object
            fmat = bpy.data.materials.new("LanternAmberFlame")
            fmat.use_nodes = True
            fbsdf = fmat.node_tree.nodes.get("Principled BSDF")
            fbsdf.inputs["Base Color"].default_value = (1.0, 0.68, 0.20, 1.0)
            fbsdf.inputs["Emission Color"].default_value = (1.0, 0.62, 0.14, 1.0)
            fbsdf.inputs["Emission Strength"].default_value = 6.5
            flame.data.materials.append(fmat)
            bpy.ops.object.select_all(action="DESELECT")
            flame.select_set(True)
            prop_obj.select_set(True)
            bpy.context.view_layer.objects.active = prop_obj
            bpy.ops.object.join()

        # Position cleanly at target bone head in world space, then rigid-skin to that bone
        b = arm_data.bones[bone_name]
        prop_obj.rotation_euler = Euler(tuple(math.radians(a) for a in local_rot_deg), "XYZ")
        bpy.ops.object.transform_apply(rotation=True)
        prop_obj.location = b.head_local + Vector(local_offset)
        bpy.ops.object.transform_apply(location=True)

        # Skin prop 100% to target bone on armature
        vg = prop_obj.vertex_groups.new(name=bone_name)
        vg.add(list(range(len(prop_obj.data.vertices))), 1.0, "REPLACE")
        prop_obj.parent = arm_obj
        mod = prop_obj.modifiers.new("Armature", type="ARMATURE")
        mod.object = arm_obj
        print(f"ATTACHED CC0 PROP: {prop_name} -> bone {bone_name}")

    import_and_attach_prop(lantern_gltf, "KnightLantern", "Lantern_Swing", 0.44, (-0.02, 0.02, 0.05), (0, 0, 0), emissive_glass=True)
    import_and_attach_prop(sword_gltf, "KnightSword", "Hand.R", 1.24, (-0.05, 0.02, -0.05), (120, 0, -6), emissive_glass=False)

# Create clean keyframed NLA animations for Godot AnimationPlayer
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
        t = float(f - 1) / float(max(frame_end - 1, 1))
        pose_fn(pb, t)
        for b in pb:
            b.keyframe_insert(data_path="rotation_euler", frame=f)
            if b.name == "Hips":
                b.keyframe_insert(data_path="location", frame=f)
    bpy.ops.object.mode_set(mode="OBJECT")
    track = arm_obj.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, 1, act)
    strip.action_frame_end = frame_end
    arm_obj.animation_data.action = None

def set_rot(pb, name, rx=0.0, ry=0.0, rz=0.0):
    if name in pb:
        pb[name].rotation_euler = Euler((math.radians(rx), math.radians(ry), math.radians(rz)), "XYZ")

def idle_pose(pb, t):
    s = math.sin(t * math.tau)
    c = math.cos(t * math.tau)
    if "Hips" in pb:
        pb["Hips"].location = Vector((0, 0, 0.012 * H * s))
    set_rot(pb, "Spine", 1.5 * s, 0, 1.0 * c)
    set_rot(pb, "Head", -1.5 * s, 2.0 * c, 0)
    # Relaxed arms down slightly from A-pose
    set_rot(pb, "UpperArm.L", 4.0 * s, 0, -22.0)
    set_rot(pb, "UpperArm.R", -4.0 * s, 0, 22.0)
    set_rot(pb, "LowerArm.L", -14.0 + 3.0 * s, 0, 0)
    set_rot(pb, "LowerArm.R", -12.0 - 3.0 * s, 0, 0)
    set_rot(pb, "Cape_1", 3.0 * s, 0, 0)
    set_rot(pb, "Cape_2", 5.0 * c, 0, 0)
    set_rot(pb, "Plume_2", 4.0 * s, 0, 0)
    set_rot(pb, "Hat_2", 4.0 * s, 0, 3.0 * c)
    set_rot(pb, "Wing_L", 0, 0, 3.0 * s)
    set_rot(pb, "Wing_R", 0, 0, -3.0 * s)

def walk_pose(pb, t):
    s = math.sin(t * math.tau)
    c = math.cos(t * math.tau)
    if "Hips" in pb:
        pb["Hips"].location = Vector((0, 0, 0.025 * H * abs(c)))
    set_rot(pb, "Hips", 2.0, 4.0 * s, 2.5 * s)
    set_rot(pb, "Spine", 4.0, -4.0 * s, 0)
    set_rot(pb, "UpperLeg.L", 24.0 * s, 0, 0)
    set_rot(pb, "UpperLeg.R", -24.0 * s, 0, 0)
    set_rot(pb, "LowerLeg.L", max(0.0, -28.0 * s), 0, 0)
    set_rot(pb, "LowerLeg.R", max(0.0, 28.0 * s), 0, 0)
    set_rot(pb, "UpperArm.L", -18.0 * s, 0, -24.0)
    set_rot(pb, "UpperArm.R", 18.0 * s, 0, 24.0)
    set_rot(pb, "LowerArm.L", -16.0, 0, 0)
    set_rot(pb, "LowerArm.R", -16.0, 0, 0)
    set_rot(pb, "Cape_1", 8.0 + 4.0 * abs(s), 0, 0)
    set_rot(pb, "Cape_2", 6.0 * c, 0, 0)

def run_pose(pb, t):
    s = math.sin(t * math.tau)
    c = math.cos(t * math.tau)
    if "Hips" in pb:
        pb["Hips"].location = Vector((0, 0, 0.045 * H * abs(c)))
    set_rot(pb, "Hips", 8.0, 7.0 * s, 4.0 * s)
    set_rot(pb, "Spine", 10.0, -8.0 * s, 0)
    set_rot(pb, "Head", -12.0, 0, 0)
    set_rot(pb, "UpperLeg.L", 40.0 * s, 0, 0)
    set_rot(pb, "UpperLeg.R", -40.0 * s, 0, 0)
    set_rot(pb, "LowerLeg.L", max(0.0, -48.0 * s), 0, 0)
    set_rot(pb, "LowerLeg.R", max(0.0, 48.0 * s), 0, 0)
    set_rot(pb, "UpperArm.L", -34.0 * s, 0, -22.0)
    set_rot(pb, "UpperArm.R", 34.0 * s, 0, 22.0)
    set_rot(pb, "LowerArm.L", -36.0, 0, 0)
    set_rot(pb, "LowerArm.R", -36.0, 0, 0)
    set_rot(pb, "Cape_1", 18.0 + 6.0 * abs(s), 0, 0)
    set_rot(pb, "Cape_2", 12.0 + 8.0 * c, 0, 0)
    set_rot(pb, "Hat_2", -12.0 + 6.0 * s, 0, 0)

def attack_pose(pb, t):
    swing = math.sin(t * math.pi)
    wind = math.sin(t * math.tau)
    set_rot(pb, "Spine", 12.0 * swing, -22.0 * wind, 0)
    set_rot(pb, "UpperArm.R", -85.0 * swing, 25.0 * wind, 18.0)
    set_rot(pb, "LowerArm.R", -35.0 * swing, 0, 0)
    set_rot(pb, "UpperArm.L", -15.0 * swing, 0, -24.0)

def crouch_pose(pb, t):
    s = math.sin(t * math.tau)
    if "Hips" in pb:
        pb["Hips"].location = Vector((0, 0, -0.14 * H))
    set_rot(pb, "Spine", 22.0 + 2.0 * s, 0, 0)
    set_rot(pb, "Head", -18.0, 0, 0)
    set_rot(pb, "UpperLeg.L", -35.0, 0, 0)
    set_rot(pb, "UpperLeg.R", -35.0, 0, 0)
    set_rot(pb, "LowerLeg.L", 62.0, 0, 0)
    set_rot(pb, "LowerLeg.R", 62.0, 0, 0)
    set_rot(pb, "UpperArm.L", -12.0, 0, -20.0)
    set_rot(pb, "UpperArm.R", -12.0, 0, 20.0)

def stun_pose(pb, t):
    s = math.sin(t * math.tau)
    c = math.cos(t * math.tau)
    set_rot(pb, "Spine", -10.0 + 6.0 * s, 10.0 * c, 8.0 * s)
    set_rot(pb, "Head", 12.0 * s, 18.0 * c, 12.0 * s)
    set_rot(pb, "UpperArm.L", -20.0, 0, -10.0)
    set_rot(pb, "UpperArm.R", -20.0, 0, 10.0)

make_action("Idle", 36, idle_pose)
make_action("Walk", 28, walk_pose)
make_action("Run", 20, run_pose)
make_action("Attack", 20, attack_pose)
make_action("Crouch", 28, crouch_pose)
make_action("Stun", 24, stun_pose)

# Reset rest pose before export
bpy.context.view_layer.objects.active = arm_obj
bpy.ops.object.mode_set(mode="POSE")
for b in arm_obj.pose.bones:
    b.rotation_euler = Euler((0, 0, 0), "XYZ")
    b.location = Vector((0, 0, 0))
bpy.ops.object.mode_set(mode="OBJECT")

bpy.ops.export_scene.gltf(
    filepath=output_glb,
    export_format="GLB",
    export_yup=True,
    export_texcoords=True,
    export_normals=True,
    export_materials="EXPORT",
    export_skins=True,
    export_animations=True,
    export_nla_strips=True,
)
char_obj.data.calc_loop_triangles()
print(
    f"RIGGED OK: {output_glb} | archetype={archetype} tris={len(char_obj.data.loop_triangles)} "
    f"bones={len(arm_data.bones)} anims={len(bpy.data.actions)} height={H:.3f}m min_z={min_z:.4f}"
)
