import bpy
import bmesh
import math
import os
import sys
from mathutils import Vector

argv = sys.argv
args = argv[argv.index("--") + 1:] if "--" in argv else []
if len(args) < 4:
    print("Usage: blender --background --python finalize_landmark.py -- <input_glb> <output_glb> <target_height> [target_tris] [rot_z_deg]")
    sys.exit(1)

input_glb = os.path.abspath(args[0])
output_glb = os.path.abspath(args[1])
target_height = float(args[2])
target_tris = int(args[3]) if len(args) > 3 else 28000
rot_z_deg = float(args[4]) if len(args) > 4 else 180.0
os.makedirs(os.path.dirname(output_glb), exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
if input_glb.lower().endswith(".obj"):
    bpy.ops.wm.obj_import(filepath=input_glb)
    base_no_ext = input_glb[:-4]
    for mat in bpy.data.materials:
        if not mat.use_nodes:
            continue
        nt = mat.node_tree
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if not bsdf:
            continue
        for suffix, inp_name in [("_metallic.jpg", "Metallic"), ("_roughness.jpg", "Roughness")]:
            map_path = base_no_ext + suffix
            if os.path.exists(map_path):
                img = bpy.data.images.load(map_path)
                img.colorspace_settings.name = "Non-Color"
                tex = nt.nodes.new("ShaderNodeTexImage")
                tex.image = img
                if inp_name == "Roughness":
                    mr = nt.nodes.new("ShaderNodeMapRange")
                    mr.inputs["To Min"].default_value = 0.45
                    mr.inputs["To Max"].default_value = 0.94
                    nt.links.new(tex.outputs["Color"], mr.inputs["Value"])
                    nt.links.new(mr.outputs["Result"], bsdf.inputs[inp_name])
                else:
                    nt.links.new(tex.outputs["Color"], bsdf.inputs[inp_name])
else:
    bpy.ops.import_scene.gltf(filepath=input_glb)

meshes = [o for o in bpy.data.objects if o.type == "MESH"]
bpy.ops.object.select_all(action="DESELECT")
for m in meshes:
    m.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
if len(meshes) > 1:
    bpy.ops.object.join()
obj = bpy.context.active_object
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for o in list(bpy.data.objects):
    if o != obj:
        bpy.data.objects.remove(o, do_unlink=True)

# Strip tiny floaters
bm = bmesh.new()
bm.from_mesh(obj.data)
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
    to_del = [v for c in comps if len(c) < max(20, int(largest * 0.015)) for v in c]
    if to_del:
        bmesh.ops.delete(bm, geom=to_del, context="VERTS")
        bm.to_mesh(obj.data)
bm.free()

obj.data.calc_loop_triangles()
orig_tris = len(obj.data.loop_triangles)
if orig_tris > target_tris * 1.15:
    mod = obj.modifiers.new("Decimate", type="DECIMATE")
    mod.ratio = max(0.10, min(0.95, float(target_tris) / float(orig_tris)))
    bpy.ops.object.modifier_apply(modifier=mod.name)

for poly in obj.data.polygons:
    poly.use_smooth = True

obj.rotation_euler.z += math.radians(rot_z_deg)
bpy.ops.object.transform_apply(rotation=True)

vs = [v.co for v in obj.data.vertices]
min_z, max_z = min(v.z for v in vs), max(v.z for v in vs)
sc = target_height / max(max_z - min_z, 0.001)
obj.scale = (sc, sc, sc)
bpy.ops.object.transform_apply(scale=True)

vs = [v.co for v in obj.data.vertices]
cx = (min(v.x for v in vs) + max(v.x for v in vs)) * 0.5
cy = (min(v.y for v in vs) + max(v.y for v in vs)) * 0.5
min_z = min(v.z for v in vs)
obj.location = Vector((-cx, -cy, -min_z))
bpy.ops.object.transform_apply(location=True)

bpy.ops.export_scene.gltf(
    filepath=output_glb,
    export_format="GLB",
    export_yup=True,
    export_texcoords=True,
    export_normals=True,
    export_materials="EXPORT",
)
obj.data.calc_loop_triangles()
vs = [v.co for v in obj.data.vertices]
print(f"LANDMARK OK: {output_glb} | tris={len(obj.data.loop_triangles)} height={max(v.z for v in vs)-min(v.z for v in vs):.3f}m min_z={min(v.z for v in vs):.4f}")
