import argparse
import math
import os
import sys
import bmesh
import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree

argv = sys.argv
args_raw = argv[argv.index("--") + 1:] if "--" in argv else []
parser = argparse.ArgumentParser()
parser.add_argument("--mode", choices=["clay_audit", "bake_and_project"], required=True)
parser.add_argument("--highpoly", required=True)
parser.add_argument("--out_dir", required=True)
parser.add_argument("--plates_dir", default="")
parser.add_argument("--out_glb", default="")
parser.add_argument("--target_tris", type=int, default=55000)
parser.add_argument("--tex_res", type=int, default=2048)
args = parser.parse_args(args_raw)

os.makedirs(args.out_dir, exist_ok=True)
ORTHO_SCALE = 2.40
ORTHO_CENTER_Z = 1.11
ORTHO_DIST = 4.0

ORTHO_VIEWS = [
	("front", Vector((0.0, ORTHO_DIST, ORTHO_CENTER_Z)), Vector((0.0, 1.0, 0.0))),
	("back", Vector((0.0, -ORTHO_DIST, ORTHO_CENTER_Z)), Vector((0.0, -1.0, 0.0))),
	("left", Vector((ORTHO_DIST, 0.0, ORTHO_CENTER_Z)), Vector((1.0, 0.0, 0.0))),
	("right", Vector((-ORTHO_DIST, 0.0, ORTHO_CENTER_Z)), Vector((-1.0, 0.0, 0.0))),
]


def import_and_normalize(filepath):
	bpy.ops.wm.read_factory_settings(use_empty=True)
	if filepath.lower().endswith(".obj"):
		bpy.ops.wm.obj_import(filepath=filepath)
	else:
		bpy.ops.import_scene.gltf(filepath=filepath)
	meshes = [o for o in bpy.data.objects if o.type == "MESH"]
	bpy.ops.object.select_all(action="DESELECT")
	for m in meshes:
		m.select_set(True)
	bpy.context.view_layer.objects.active = meshes[0]
	if len(meshes) > 1:
		bpy.ops.object.join()
	obj = bpy.context.active_object
	obj.name = "KnightHighPoly"
	bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
	obj.rotation_mode = "XYZ"
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	for o in list(bpy.data.objects):
		if o != obj:
			bpy.data.objects.remove(o, do_unlink=True)

	# Auto-align: A-pose is wider on X than Y, height = 2.22m, front faces +Y in Blender (-> -Z in Godot)
	vs = [v.co.copy() for v in obj.data.vertices]
	sx = max(v.x for v in vs) - min(v.x for v in vs)
	sy = max(v.y for v in vs) - min(v.y for v in vs)
	if sy > sx * 1.15:
		obj.rotation_euler.z += math.pi * 0.5
		bpy.ops.object.transform_apply(rotation=True)
	# Check which Y side has the cape (lower Z back cape protrudes further on back side -> keep cape on -Y!)
	vs = [v.co.copy() for v in obj.data.vertices]
	z_min, z_max = min(v.z for v in vs), max(v.z for v in vs)
	h = max(z_max - z_min, 0.001)
	sc = 2.22 / h
	obj.scale = (sc, sc, sc)
	bpy.ops.object.transform_apply(scale=True)
	vs = [v.co.copy() for v in obj.data.vertices]
	cx = (min(v.x for v in vs) + max(v.x for v in vs)) * 0.5
	cy = (min(v.y for v in vs) + max(v.y for v in vs)) * 0.5
	cz = min(v.z for v in vs)
	obj.location = Vector((-cx, -cy, -cz))
	bpy.ops.object.transform_apply(location=True)

	# Ensure cape (between the legs: abs(x) < 0.06, 0.25 < z < 0.60) is on -Y (back) so chest/visor face +Y (front)
	cape_pts = [v.co.y for v in obj.data.vertices if abs(v.co.x) < 0.06 and 0.25 < v.co.z < 0.60]
	if cape_pts and (sum(cape_pts) / len(cape_pts)) > 0.0:
		obj.rotation_euler.z += math.pi
		bpy.ops.object.transform_apply(rotation=True)
		vs = [v.co.copy() for v in obj.data.vertices]
		cx = (min(v.x for v in vs) + max(v.x for v in vs)) * 0.5
		cy = (min(v.y for v in vs) + max(v.y for v in vs)) * 0.5
		obj.location = Vector((-cx, -cy, 0.0))
		bpy.ops.object.transform_apply(location=True)

	for p in obj.data.polygons:
		p.use_smooth = True
	print(f"HIGHPOLY LOADED: verts={len(obj.data.vertices)} polys={len(obj.data.polygons)} cape_pts={len(cape_pts)}")
	return obj


def setup_clay_studio():
	scene = bpy.context.scene
	scene.render.engine = "BLENDER_EEVEE_NEXT"
	scene.eevee.taa_render_samples = 48
	scene.render.resolution_x = 1024
	scene.render.resolution_y = 1024
	scene.view_settings.view_transform = "AgX"

	world = bpy.data.worlds.new("ClayWorld")
	scene.world = world
	world.use_nodes = True
	world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.04, 0.05, 0.07, 1.0)
	world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.65

	def add_light(name, loc, tgt, energy, color, sz=2.2):
		ld = bpy.data.lights.new(name, type="AREA")
		ld.energy = energy
		ld.size = sz
		ld.color = color
		lo = bpy.data.objects.new(name, ld)
		bpy.context.collection.objects.link(lo)
		lo.location = Vector(loc)
		lo.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()

	# Raking sculptural studio lights so EVERY single bevel/lump/crease is brutally visible!
	add_light("Key", (2.8, 2.4, 2.9), (0, 0, 1.15), 620, (1.0, 0.96, 0.90), 1.6)
	add_light("Fill", (-2.8, 2.2, 1.5), (0, 0, 1.10), 180, (0.70, 0.82, 1.0), 2.8)
	add_light("Rim", (-0.8, -3.2, 2.4), (0, 0, 1.25), 360, (0.85, 0.92, 1.0), 1.8)

	mat = bpy.data.materials.new("SculptClay")
	mat.use_nodes = True
	bsdf = mat.node_tree.nodes["Principled BSDF"]
	bsdf.inputs["Base Color"].default_value = (0.52, 0.54, 0.58, 1.0)
	bsdf.inputs["Metallic"].default_value = 0.12
	bsdf.inputs["Roughness"].default_value = 0.42
	return scene, mat


if args.mode == "clay_audit":
	hi_obj = import_and_normalize(args.highpoly)
	scene, clay_mat = setup_clay_studio()
	hi_obj.data.materials.clear()
	hi_obj.data.materials.append(clay_mat)

	cam_d = bpy.data.cameras.new("ClayCam")
	cam_d.type = "ORTHO"
	cam_d.ortho_scale = ORTHO_SCALE
	cam = bpy.data.objects.new("ClayCam", cam_d)
	bpy.context.collection.objects.link(cam)
	scene.camera = cam

	# 1. Exact 4 orthographic clay plates (RGBA transparent background -> exact alpha mask + sculptural bevel guides for Nano Banana!)
	scene.render.film_transparent = True
	scene.render.image_settings.color_mode = "RGBA"
	for vname, loc, _ in ORTHO_VIEWS:
		cam_d.type = "ORTHO"
		cam_d.ortho_scale = ORTHO_SCALE
		cam.location = loc
		cam.rotation_euler = (Vector((0.0, 0.0, ORTHO_CENTER_Z)) - loc).to_track_quat("-Z", "Y").to_euler()
		scene.render.filepath = os.path.join(args.out_dir, f"clay_ortho_{vname}.png")
		bpy.ops.render.render(write_still=True)

	# 2. Brutal macro clay close-ups of FRONT Helmet + Pauldrons + Chest Sunburst + Belt + Arms (ZERO texture hiding flaws!)
	scene.render.film_transparent = False
	scene.render.image_settings.color_mode = "RGB"
	cam_d.type = "PERSP"
	cam_d.lens = 80.0
	cam.location = Vector((0.35, 1.85, 1.48))
	cam.rotation_euler = (Vector((0.0, 0.0, 1.42)) - cam.location).to_track_quat("-Z", "Y").to_euler()
	scene.render.filepath = os.path.join(args.out_dir, "clay_macro_upper.png")
	bpy.ops.render.render(write_still=True)

	cam.location = Vector((0.18, 1.48, 1.15))
	cam.rotation_euler = (Vector((0.0, 0.0, 1.14)) - cam.location).to_track_quat("-Z", "Y").to_euler()
	scene.render.filepath = os.path.join(args.out_dir, "clay_macro_belt_arms.png")
	bpy.ops.render.render(write_still=True)
	print("CLAY_AUDIT_COMPLETE:", args.out_dir)

elif args.mode == "bake_and_project":
	hi_obj = import_and_normalize(args.highpoly)

	# Create clean decimated game mesh copy from the 1M+ sculpt
	lo_obj = hi_obj.copy()
	lo_obj.data = hi_obj.data.copy()
	lo_obj.name = "KnightMesh"
	bpy.context.collection.objects.link(lo_obj)
	bpy.ops.object.select_all(action="DESELECT")
	lo_obj.select_set(True)
	bpy.context.view_layer.objects.active = lo_obj

	lo_obj.data.calc_loop_triangles()
	orig_tris = len(lo_obj.data.loop_triangles)
	if orig_tris > args.target_tris * 1.1:
		dec = lo_obj.modifiers.new("Decimate", type="DECIMATE")
		dec.ratio = float(args.target_tris) / float(orig_tris)
		dec.use_collapse_triangulate = True
		bpy.ops.object.modifier_apply(modifier=dec.name)

	bm = bmesh.new()
	bm.from_mesh(lo_obj.data)
	bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.0005)
	bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
	bm.to_mesh(lo_obj.data)
	bm.free()
	for p in lo_obj.data.polygons:
		p.use_smooth = True

	# Clean Smart UV Project on low-poly game mesh
	bpy.ops.object.mode_set(mode="EDIT")
	bpy.ops.mesh.select_all(action="SELECT")
	bpy.ops.uv.smart_project(angle_limit=math.radians(62.0), island_margin=0.006, area_weight=0.0, correct_aspect=True, scale_to_bounds=True)
	bpy.ops.object.mode_set(mode="OBJECT")

	# Prepare Cycles CPU baker (1-sample exact geometric Normal + 12-sample AO + 1-sample World Position & World Normal for exact UV projection!)
	res = args.tex_res
	scene = bpy.context.scene
	scene.render.engine = "CYCLES"
	scene.cycles.device = "CPU"
	scene.cycles.use_denoising = False

	def new_bake_img(name, non_color=True, float_buf=False):
		img = bpy.data.images.new(name, width=res, height=res, alpha=False, float_buffer=float_buf)
		img.colorspace_settings.name = "Non-Color" if non_color else "sRGB"
		return img

	img_nrm = new_bake_img("knight_baked_normal", True, False)
	img_ao = new_bake_img("knight_baked_ao", True, False)
	img_pos = new_bake_img("knight_baked_pos", True, True)
	img_wnrm = new_bake_img("knight_baked_wnrm", True, True)

	bake_mat = bpy.data.materials.new("BakeTargetMat")
	bake_mat.use_nodes = True
	nt = bake_mat.node_tree
	tex_node = nt.nodes.new("ShaderNodeTexImage")
	lo_obj.data.materials.clear()
	lo_obj.data.materials.append(bake_mat)

	# 1. Bake TRUE High-to-Low Tangent-Space Normal Map (highpoly -> lowpoly, 1 sample = crisp exact geometry!)
	tex_node.image = img_nrm
	nt.nodes.active = tex_node
	bpy.ops.object.select_all(action="DESELECT")
	hi_obj.select_set(True)
	lo_obj.select_set(True)
	bpy.context.view_layer.objects.active = lo_obj
	scene.cycles.samples = 1
	scene.render.bake.use_selected_to_active = True
	scene.render.bake.cage_extrusion = 0.04
	scene.render.bake.max_ray_distance = 0.08
	scene.render.bake.margin = 16
	bpy.ops.object.bake(type="NORMAL", normal_space="TANGENT")
	nrm_path = os.path.join(args.out_dir, "knight_normal_baked.png")
	img_nrm.filepath_raw = nrm_path
	img_nrm.file_format = "PNG"
	img_nrm.save()
	print("BAKED TRUE GEOMETRIC NORMAL MAP:", nrm_path)

	# 2. Bake High-to-Low Ambient Occlusion (12 samples)
	tex_node.image = img_ao
	nt.nodes.active = tex_node
	scene.cycles.samples = 12
	bpy.ops.object.bake(type="AO")
	ao_path = os.path.join(args.out_dir, "knight_ao_baked.png")
	img_ao.filepath_raw = ao_path
	img_ao.file_format = "PNG"
	img_ao.save()
	print("BAKED TRUE GEOMETRIC AO MAP:", ao_path)

	# 3. Bake World Position & World Normal on low-poly (1 sample Emit bake -> exact 3D coordinate of EVERY UV texel!)
	scene.render.bake.use_selected_to_active = False
	scene.cycles.samples = 1
	scene.render.bake.margin = 0
	geom_node = nt.nodes.new("ShaderNodeNewGeometry")
	emit_node = nt.nodes.new("ShaderNodeEmission")
	out_node = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
	nt.links.new(emit_node.outputs["Emission"], out_node.inputs["Surface"])

	# Position bake
	nt.links.new(geom_node.outputs["Position"], emit_node.inputs["Color"])
	tex_node.image = img_pos
	nt.nodes.active = tex_node
	bpy.ops.object.select_all(action="DESELECT")
	lo_obj.select_set(True)
	bpy.context.view_layer.objects.active = lo_obj
	bpy.ops.object.bake(type="EMIT")

	# World Normal bake
	nt.links.new(geom_node.outputs["Normal"], emit_node.inputs["Color"])
	tex_node.image = img_wnrm
	nt.nodes.active = tex_node
	bpy.ops.object.bake(type="EMIT")

	# 4. Vectorized BVHTree-Occluded Multi-View Projection from Nano Banana Orthographic Plates!
	pos_arr = np.empty(res * res * 4, dtype=np.float32)
	img_pos.pixels.foreach_get(pos_arr)
	pos_arr = pos_arr.reshape((res, res, 4))[:, :, :3]

	wn_arr = np.empty(res * res * 4, dtype=np.float32)
	img_wnrm.pixels.foreach_get(wn_arr)
	wn_arr = wn_arr.reshape((res, res, 4))[:, :, :3]

	valid_mask = (np.linalg.norm(wn_arr, axis=-1) > 0.25)
	accum_rgb = np.zeros((res, res, 3), dtype=np.float32)
	accum_w = np.zeros((res, res), dtype=np.float32)

	bvh = BVHTree.FromObject(lo_obj, bpy.context.evaluated_depsgraph_get())

	for vname, cam_loc, cam_dir in ORTHO_VIEWS:
		plate_path = os.path.join(args.plates_dir, f"plate_{vname}.png")
		if not os.path.exists(plate_path):
			print("SKIP MISSING PLATE:", plate_path)
			continue
		p_img = bpy.data.images.load(plate_path)
		pw, ph = p_img.size
		p_arr = np.empty(pw * ph * 4, dtype=np.float32)
		p_img.pixels.foreach_get(p_arr)
		p_arr = p_arr.reshape((ph, pw, 4))
		# Compute orthographic UV coordinates of every world point for this camera
		# Camera looks from cam_loc toward (0, 0, ORTHO_CENTER_Z) with World +Z up
		fwd = (Vector((0.0, 0.0, ORTHO_CENTER_Z)) - cam_loc).normalized()
		right = fwd.cross(Vector((0.0, 0.0, 1.0))).normalized()
		up = right.cross(fwd).normalized()

		# Compute dot(world_normal, toward_cam)
		toward = np.array([cam_dir.x, cam_dir.y, cam_dir.z], dtype=np.float32)
		ndot = np.sum(wn_arr * toward[None, None, :], axis=-1)
		cand = valid_mask & (ndot > 0.12)
		ys, xs = np.where(cand)
		print(f"PROJECTING {vname}: {len(ys)} candidate texels...")

		r_vec = np.array([right.x, right.y, right.z], dtype=np.float32)
		u_vec = np.array([up.x, up.y, up.z], dtype=np.float32)
		ctr_v = np.array([0.0, 0.0, ORTHO_CENTER_Z], dtype=np.float32)

		pts = pos_arr[ys, xs]
		rel = pts - ctr_v[None, :]
		px_u = (np.sum(rel * r_vec[None, :], axis=-1) / ORTHO_SCALE + 0.5) * (pw - 1)
		px_v = (np.sum(rel * u_vec[None, :], axis=-1) / ORTHO_SCALE + 0.5) * (ph - 1)
		in_b = (px_u >= 1) & (px_u < pw - 2) & (px_v >= 1) & (px_v < ph - 2)

		ys, xs = ys[in_b], xs[in_b]
		pts = pts[in_b]
		px_u = np.round(px_u[in_b]).astype(np.int32)
		px_v = np.round(px_v[in_b]).astype(np.int32)
		weights = (ndot[ys, xs] ** 5.0)

		# Visibility check via BVHTree raycast (prevents front-view bleeding through cape/limbs!)
		ray_d = Vector((cam_dir.x, cam_dir.y, cam_dir.z)).normalized()
		vis = np.ones(len(ys), dtype=bool)
		for idx in range(len(ys)):
			pt = Vector((float(pts[idx, 0]), float(pts[idx, 1]), float(pts[idx, 2])))
			hit, _, _, dist = bvh.ray_cast(pt + ray_d * 0.015, ray_d)
			if hit is not None:
				vis[idx] = False

		ys, xs = ys[vis], xs[vis]
		px_u, px_v = px_u[vis], px_v[vis]
		weights = weights[vis]
		sampled = p_arr[px_v, px_u, :3]
		# Ignore near-white background pixels on plate edge
		alpha_ok = (p_arr[px_v, px_u, 3] > 0.5) & ~((sampled[:, 0] > 0.90) & (sampled[:, 1] > 0.90) & (sampled[:, 2] > 0.92))
		ys, xs = ys[alpha_ok], xs[alpha_ok]
		weights = weights[alpha_ok]
		sampled = sampled[alpha_ok]

		accum_rgb[ys, xs] += sampled * weights[:, None]
		accum_w[ys, xs] += weights

	has_col = accum_w > 1e-6
	final_rgb = np.zeros((res, res, 3), dtype=np.float32)
	final_rgb[has_col] = accum_rgb[has_col] / accum_w[has_col, None]

	# Clean iterative dilation to fill any tiny occluded armpit/seam texels + UV margin bleed!
	filled = has_col.copy()
	for _ in range(24):
		if np.all(filled):
			break
		acc = np.zeros_like(final_rgb)
		cnt = np.zeros((res, res), dtype=np.float32)
		for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
			sh_f = np.roll(np.roll(filled, dy, axis=0), dx, axis=1)
			sh_c = np.roll(np.roll(final_rgb, dy, axis=0), dx, axis=1)
			acc += sh_c * sh_f[:, :, None]
			cnt += sh_f.astype(np.float32)
		new_px = (~filled) & (cnt > 0.5)
		if not np.any(new_px):
			break
		final_rgb[new_px] = acc[new_px] / cnt[new_px, None]
		filled[new_px] = True

	alb_out = np.ones((res, res, 4), dtype=np.float32)
	alb_out[:, :, :3] = np.clip(final_rgb, 0.0, 1.0)
	img_alb = new_bake_img("knight_albedo_projected", False, False)
	img_alb.pixels.foreach_set(alb_out.ravel())
	alb_path = os.path.join(args.out_dir, "knight_albedo_projected.png")
	img_alb.filepath_raw = alb_path
	img_alb.file_format = "PNG"
	img_alb.save()
	print("SAVED PROJECTED ALBEDO:", alb_path)
