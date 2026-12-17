import hashlib
import json
import sys
from pathlib import Path

import bpy
import numpy as np
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Vector
from mathutils.bvhtree import BVHTree


HEROES = ("01   Embercap", "04   Rowan", "05   Waylight", "06   Honeylight")
WIDE = "01   Hollow"
GNOME = "05   The little pilgrim"
ROLES = {
	"stone": ("01   Glacial slate",),
	"earth": ("01   Hollow lane",),
	"leaf": ("01   October oak",),
	"support": ("03   Gravel", "02   Pleurocarp", "04   Velvet", "05   Trailing lappets",
		"02   Draped rock", "04   Moss", "03   Hazel fork", "04   Oak nut", "05   Oak nut"),
	"water": ("02   Last rain",),
}


def meshes(scene, role):
	return [item for item in scene.objects if item.type == "MESH" and not item.hide_render
		and (item.get("hollow_role") == role or item.name.startswith(ROLES[role]))]


def values(elements, field, size, dtype):
	array = np.empty((len(elements), size), dtype=dtype)
	elements.foreach_get(field, array.ravel())
	return array


def locked(scene):
	signatures = {}
	for item in scene.objects:
		if item.type == "MESH" and any(group.name.startswith(HEROES) for group in item.users_collection):
			mesh = item.data
			signatures[item.name] = (
				hashlib.sha256(values(mesh.vertices, "co", 3, "f")).hexdigest(),
				hashlib.sha256(values(mesh.loops, "vertex_index", 1, "i")).hexdigest(),
				tuple(item.data.materials.keys()), item.hide_render, item.visible_camera,
				tuple((modifier.type, modifier.show_render) for modifier in item.modifiers),
			)
		elif item.type == "CAMERA" and item.name in (WIDE, GNOME):
			lens = item.data
			signatures[item.name] = (lens.type, lens.lens, lens.sensor_width, lens.sensor_height,
				lens.sensor_fit, lens.shift_x, lens.shift_y, lens.dof.use_dof,
				lens.dof.focus_distance, lens.dof.aperture_fstop, lens.clip_start, lens.clip_end)
		else:
			continue
		signatures[item.name] += tuple(component for row in item.matrix_world for component in row)
	return signatures


def surface(item, graph):
	tree = BVHTree.FromObject(item, graph)
	matrix = item.evaluated_get(graph).matrix_world.copy()
	inverse = matrix.inverted()

	def hit(origin, direction):
		point = tree.ray_cast(inverse @ origin, inverse.to_3x3() @ direction)[0]
		return matrix @ point if point is not None else None

	return hit


def bank_profiles(scene):
	camera = scene.objects[WIDE]
	graph = bpy.context.evaluated_depsgraph_get()
	surfaces = [surface(item, graph) for item in meshes(scene, "stone")]
	origin = camera.matrix_world.translation
	right, _, left, top = camera.data.view_frame(scene=scene)
	profiles = {}
	for bank, center, height in (("lantern", 722, 777), ("right", 1709, 824)):
		depths = []
		for row in range(height - 74, height + 75, 6):
			for column in range(center - 118, center + 119, 6):
				local = top + (right - top) * (column / 1920) + (left - top) * (row / 1080)
				direction = camera.matrix_world.to_3x3() @ local
				hits = [point for cast in surfaces if (point := cast(origin, direction)) is not None]
				depths.append(min((round((point - origin).length * 800) for point in hits), default=0))
		profiles[bank] = depths
	return profiles


def islands(item, graph):
	evaluated = item.evaluated_get(graph)
	mesh = evaluated.to_mesh()
	mesh.transform(evaluated.matrix_world)
	points = values(mesh.vertices, "co", 3, "f")
	faces = values(mesh.loop_triangles, "vertices", 3, "i")
	evaluated.to_mesh_clear()
	labels = np.arange(len(points))
	while True:
		previous = labels.copy()
		np.minimum.at(labels, faces, labels[faces].min(axis=1)[:, None])
		labels = labels[labels]
		if np.array_equal(previous, labels):
			break
	for label in np.unique(labels[faces[:, 0]]):
		indices, local = np.unique(faces[labels[faces[:, 0]] == label], return_inverse=True)
		yield points[indices], local.reshape(-1, 3)


def shoreline(scene, blockers):
	graph = bpy.context.evaluated_depsgraph_get()
	terrain = [surface(item, graph) for item in meshes(scene, "earth")]
	down = Vector((0, 0, -1))

	def buried(point):
		origin = Vector((point[0], point[1], 3))
		return any((hit := cast(origin, down)) is not None and hit.z >= point[2] for cast in terrain)

	for item in meshes(scene, "water"):
		for vertices, faces in islands(item, graph):
			edges = np.stack((faces, np.roll(faces, 1, axis=1)), axis=2).reshape(-1, 2)
			pairs, counts = np.unique(np.sort(edges, axis=1), axis=0, return_counts=True)
			rim = np.unique(pairs[counts == 1])
			if not len(rim) or not all(buried(point) for point in vertices[rim]):
				blockers.append(f"Check exposed or unmeasurable water boundary: {item.name}")
	for item in meshes(scene, "stone"):
		for index, (vertices, faces) in enumerate(islands(item, graph)):
			tree = BVHTree.FromPolygons(vertices, faces, all_triangles=True)
			if any(not set(faces[first]).intersection(faces[second])
					for first, second in tree.overlap(tree) if first < second):
				blockers.append(f"Self-intersecting stone: {item.name} part {index}")
			if not any(buried(point) for point in vertices[np.argsort(vertices[:, 2])]):
				blockers.append(f"Stone lacks terrain contact: {item.name} part {index}")


def contact(scene, blockers):
	graph = bpy.context.evaluated_depsgraph_get()
	surfaces = [surface(item, graph) for role in ("earth", "stone", "support") for item in meshes(scene, role)]
	leaves = []
	for item in meshes(scene, "leaf"):
		for vertices, faces in islands(item, graph):
			tree = BVHTree.FromPolygons(vertices, faces, all_triangles=True)
			leaves.append((vertices, tree, vertices.min(axis=0), vertices.max(axis=0)))
	if not leaves:
		blockers.append("No oak blades evaluated")
	down = Vector((0, 0, -1))
	measurements = []
	for index, (vertices, own, low, high) in enumerate(leaves):
		others = [tree for _, tree, bottom, top in leaves if tree != own
			and (top[:2] >= low[:2]).all() and (bottom[:2] <= high[:2]).all()]
		gaps = []
		for point in vertices:
			origin = Vector(point)
			origin.z += .05
			hits = [hit.z for cast in surfaces if (hit := cast(origin, down)) is not None]
			origin.z = point[2] + .0019
			hits.extend(hit.z for tree in others if (hit := tree.ray_cast(origin, down)[0]) is not None)
			if not hits:
				blockers.append(f"Leaf {index} has unmeasured support")
				break
			gaps.append((float(point[2]) - max(hits)) * 1000 * scene.unit_settings.scale_length)
		if len(gaps) != len(vertices):
			continue
		projected = world_to_camera_view(scene, scene.camera, Vector(vertices.mean(axis=0)))
		if min(gaps) > 1.55:
			blockers.append(f"Leaf {index} floats by at least {min(gaps):.1f} mm")
		measurements.append({
			"blade": index, "pixel": [round(1920 * projected.x), round(1080 * (1 - projected.y))],
			"lowest_mm": round(min(gaps), 2), "median_mm": round(float(np.median(gaps)), 2),
			"contact_fraction": round(float((np.abs(gaps) <= 1.55).mean()), 3),
		})
	return sorted(measurements, key=lambda row: row["contact_fraction"])


def inspect(scene, original, profiles):
	blockers = []
	lighting = {}
	current = locked(scene)
	for name in sorted(original.keys() | current.keys()):
		if original.get(name) != current.get(name):
			blockers.append(f"Changed protected object or camera: {name}")
	if scene.camera.name != WIDE or abs(scene.unit_settings.scale_length - .8) > .00001:
		blockers.append("Restore the wide camera and 0.8 m per unit")
	if scene.render.pixel_aspect_x != scene.render.pixel_aspect_y or (scene.render.resolution_x, scene.render.resolution_y) != (1920, 1080):
		blockers.append("Restore the 1920 x 1080 frame and square pixels")
	if not meshes(scene, "earth") or not meshes(scene, "water"):
		blockers.append("Missing ground or puddle")
	for image in bpy.data.images:
		if image.source == "FILE" and (not image.packed_file or not all(image.size)):
			blockers.append(f"Unpacked or missing image: {image.name}")
	if bpy.data.libraries:
		blockers.append("Localize linked data for a self-contained review")
	for item in scene.objects:
		if item.type == "LIGHT" and not item.hide_render and item.data.energy > 0:
			lighting[item.name] = {"energy": item.data.energy, "diffuse": item.visible_diffuse,
				"glossy": item.visible_glossy, "transmission": item.visible_transmission}
			if item.visible_glossy and item.data.specular_factor > 0 and (not item.visible_diffuse or not item.data.diffuse_factor):
				blockers.append(f"Reflection-only light: {item.name}")
	for mesh in bpy.data.meshes:
		if not np.isfinite(values(mesh.vertices, "co", 3, "f")).all() or mesh.validate():
			raise ValueError(f"Invalid mesh: {mesh.name}")
	trees = [owner.node_tree for owner in [*bpy.data.materials, *bpy.data.worlds] if owner.node_tree]
	for tree in [*trees, *bpy.data.node_groups]:
		if any(not link.is_valid for link in tree.links):
			blockers.append(f"Invalid node link: {tree.name}")
	changes = {}
	for bank, depths in bank_profiles(scene).items():
		changes[bank] = sum(before != after for before, after in zip(profiles[bank], depths, strict=True))
		if not any(depths):
			blockers.append(f"No sampled stone on {bank} bank")
		elif not changes[bank]:
			blockers.append(f"Unchanged {bank} bank stone profile from After Rain")
	shoreline(scene, blockers)
	leaves = contact(scene, blockers)
	return {"blockers": blockers, "changed_depth_samples": changes, "leaves": leaves, "lights": lighting}


def capture(scene, output, draft):
	render = scene.render
	render.use_border = False
	render.use_stamp = False
	render.use_persistent_data = False
	render.image_settings.file_format = "PNG"
	render.image_settings.color_mode = "RGB"
	render.image_settings.color_depth = "8"
	render.resolution_percentage = 100
	scene.render.engine = "CYCLES"
	scene.cycles.use_denoising = True

	def shoot(name, camera, width=1280):
		scene.camera = camera
		render.resolution_x = width // 2 if draft else width
		render.resolution_y = render.resolution_x * 9 // 16
		scene.cycles.samples = 3 if draft else 24
		render.filepath = str(output / f"{name}.png")
		bpy.ops.render.render(write_still=True)

	def oblique(name, location, focus, lens):
		camera = bpy.data.objects.new(name, bpy.data.cameras.new(name))
		scene.collection.objects.link(camera)
		camera.location = location
		camera.rotation_euler = (Vector(focus) - Vector(location)).to_track_quat("-Z", "Y").to_euler()
		camera.data.lens = lens
		shoot(name, camera)

	wide = scene.objects[WIDE]
	shoot("wide", wide, 1920)
	shoot("gnome", scene.objects[GNOME], 1536)
	oblique("shore", (1.255, -2.116, .196), (1.83, -1.057, .042), 42)
	oblique("contact", (1.485, -2.15, .235), (.85, -1.48, .09), 35)

	for item in scene.objects:
		if item.type == "LIGHT":
			item.hide_render = True
	scene.world = bpy.data.worlds.new("Overcast")
	scene.world.node_tree.nodes["Background"].inputs["Color"].default_value = (.58, .58, .58, 1)
	scene.view_settings.exposure = 0
	scene.view_settings.look = "None"
	daylight = bpy.data.lights.new("Soft key", "AREA")
	daylight.energy = 280
	daylight.size = 3.5
	key = bpy.data.objects.new("Soft key", daylight)
	scene.collection.objects.link(key)
	key.location = (-1.3, -2.7, 4)
	key.rotation_euler = (Vector((1.6, -1, .1)) - key.location).to_track_quat("-Z", "Y").to_euler()
	fill = key.copy()
	fill.data = daylight.copy()
	fill.data.energy = 135
	scene.collection.objects.link(fill)
	fill.location = (3.4, -2.7, 1.8)
	fill.rotation_euler = (Vector((1, -.6, .1)) - fill.location).to_track_quat("-Z", "Y").to_euler()
	shoot("neutral", wide, 1920)

	land = set(meshes(scene, "earth") + meshes(scene, "stone"))
	for item in scene.objects:
		if item.type not in ("LIGHT", "CAMERA") and item not in land:
			item.hide_render = True
	clay = bpy.data.materials.new("Matte clay")
	shader = clay.node_tree.nodes["Principled BSDF"]
	shader.inputs["Base Color"].default_value = (.22, .22, .22, 1)
	shader.inputs["Roughness"].default_value = 1
	fill.hide_render = True
	scene.world.node_tree.nodes["Background"].inputs["Color"].default_value = (.18, .18, .18, 1)
	bpy.context.view_layer.material_override = clay
	shoot("clay", wide, 1920)
	oblique("planes", (1.64, -2.13, .504), (.872, -.443, .243), 51)
	oblique("right-planes", (1.65, -2.01, .37), (2.5, -.60, .12), 46)


def main():
	baseline, candidate, directory, mode = sys.argv[sys.argv.index("--") + 1:]
	bpy.ops.wm.open_mainfile(filepath=baseline, load_ui=False, use_scripts=False)
	original = locked(bpy.context.scene)
	profiles = bank_profiles(bpy.context.scene)
	bpy.ops.wm.open_mainfile(filepath=candidate, load_ui=False, use_scripts=False)
	scene = bpy.context.scene
	result = inspect(scene, original, profiles)
	output = Path(directory)
	(output / "audit.json").write_text(json.dumps(result, indent=2))
	if mode == "draft" or (mode == "capture" and not result["blockers"]):
		capture(scene, output, mode == "draft")


if __name__ == "__main__":
	main()
