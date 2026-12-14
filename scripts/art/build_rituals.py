import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import workshop_geometry as craft
from workshop_geometry import box, cylinder, finish, lathe, material, profile, ring, rod, tube


OUTPUT = Path(__file__).resolve().parents[2] / "assets" / "castle" / "rituals"
OUTPUT.mkdir(parents=True, exist_ok=True)
craft.create_scene("Wayside rituals")

iron = material("Blued iron", (0.044, 0.063, 0.09), 0.53, 0.34)
edge = material("Burnished steel", (0.18, 0.22, 0.25), 0.57, 0.29)
copper = material("Beaten copper", (0.56, 0.20, 0.082), 0.53, 0.39)
brass = material("Aged bronze", (0.38, 0.173, 0.044), 0.55, 0.39)
gold = material("Leaf gold", (0.9, 0.52, 0.144), 0.42, 0.3)
enamel = material("Celestial enamel", (0.025, 0.07, 0.162), 0.35, 0.26)
walnut = material("Black walnut", (0.163, 0.053, 0.026), 0, 0.55)
oak = material("Carved oak", (0.36, 0.149, 0.053), 0, 0.49)
leather = material("Oxblood leather", (0.32, 0.023, 0.03), 0, 0.55)
vellum = material("Gilt edges", (0.89, 0.631, 0.335), 0, 0.66)
jade = material("Vitriol", (0.086, 0.94, 0.20), 0.12, 0.19, 1.7)
azure = material("Luminous ink", (0.13, 0.88, 1.0), 0, 0.37, 1.26)
parchment = material("Blue vellum", (0.012, 0.104, 0.146), 0, 0.49, 0.48)
solar = material("Sunfire", (1.0, 0.32, 0.027), 0, 0.33, 1.41)
ivory = material("Candle wax", (0.94, 0.79, 0.54), 0, 0.66)


def around(count, radius, phase=0.0):
	for index in range(count):
		angle = phase + math.tau * index / count
		yield angle, radius * math.cos(angle), radius * math.sin(angle)


def jewel(center, radius, surface, stretch=(1, 1, 1), subdivisions=2):
	bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivisions, radius=radius, location=center)
	result = finish(bpy.context.object, "Cabochon", surface)
	result.scale = stretch
	return result


def part(name, pivot=(0, 0, 0)):
	bpy.ops.object.select_all(action="DESELECT")
	loose = [obj for obj in craft.assembly.objects if not obj.get("bound")]
	for obj in loose:
		obj.select_set(True)
	bpy.context.view_layer.objects.active = loose[0]
	bpy.ops.object.convert(target="MESH")
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	bpy.ops.object.join()
	result = bpy.context.object
	result.data.transform(Matrix.Translation(-Vector(pivot)))
	result.location = pivot
	result.name = name
	result["bound"] = True
	return result


def export(name):
	bpy.ops.export_scene.gltf(filepath=str(OUTPUT / (name + ".glb")), export_format="GLB",
		export_animations=False, export_texcoords=False, export_cameras=False, export_lights=False)
	for obj in list(craft.assembly.objects):
		bpy.data.objects.remove(obj, do_unlink=True)


def still():
	center = (0, -0.22, 0)
	lathe("Kettle", center, [(0.36, 0.27), (0.48, 0.30), (0.62, 0.43), (0.74, 0.67), (0.75, 0.83),
		(0.71, 0.98), (0.635, 1.11), (0.635, 1.19), (0.703, 1.23), (0.702, 1.31),
		(0.595, 1.31), (0.58, 1.24), (0.605, 1.10), (0.56, 0.98)], iron)
	for height, radius, thickness, surface in [(0.31, 0.47, 0.034, brass), (0.84, 0.744, 0.025, edge),
			(1.09, 0.66, 0.035, copper), (1.24, 0.696, 0.019, gold), (1.303, 0.65, 0.055, edge)]:
		ring("Kettle bead", (0, -0.22, height), radius, thickness, surface, segments=32)
	for angle, horizontal, depth in around(12, 0.745):
		jewel((horizontal, depth - 0.22, 0.79), 0.037, brass, subdivisions=1)
	cylinder("Seal", (0, -0.967, 0.829), 0.195, 0.067, iron, 12).rotation_euler.x = math.pi / 2
	ring("Seal bezel", (0, -1.003, 0.829), 0.177, 0.022, gold, (math.pi / 2, 0, 0), 12)
	for angle, offset, level in around(4, 0.133):
		rod("Drop setting", (offset * 0.7, -1.008, 0.829 + level), (-level * 0.7, -1.008, 0.829 + offset), 0.013, brass)
	jewel((0, -1.015, 0.829), 0.067, jade, (0.72, 0.47, 1.32), 1)
	for side in (-1, 1):
		tube("Chased scroll", [(offset * side, depth, level) for offset, depth, level in [(0.188, -0.962, 0.865), (0.306, -0.896, 0.985),
			(0.413, -0.841, 0.915), (0.377, -0.875, 0.883), (0.335, -0.894, 0.912)]], 0.016, gold)
	for angle, horizontal, depth in around(4, 0.46, math.pi / 4):
		foot = (1.34 * horizontal, depth * 1.34 - 0.22, 0.077)
		rod("Iron paw", foot, (horizontal, depth - 0.22, 0.51), 0.082, iron)
		cylinder("Gilded toe", foot, 0.107, 0.13, brass, 8)
	for side in (-1, 1):
		cylinder("Hinge lug", (0.716 * side, -0.22, 1.005), 0.108, 0.175, brass, 8).rotation_euler.y = math.pi / 2
		ring("Swing handle", (0.819 * side, -0.22, 0.864), 0.17, 0.033, edge, (0, math.pi / 2, 0), 20)
		jewel((0.818 * side, -0.22, 1.005), 0.06, gold)
	cylinder("Furnace", (0, -0.22, 0.15), 0.4, 0.188, jade, 16)
	ring("Grate", (0, -0.22, 0.104), 0.47, 0.057, iron)
	for side in (-1, 1):
		horizontal = side * 0.72
		height = 1.81 if side == -1 else 1.33
		lathe("Retort", (horizontal, 0.49, 0), [(0.35, 0.025), (0.34, 0.135), (0.295, 0.19),
			(0.307, height - 0.22), (0.329, height - 0.19), (0.318, height - 0.108),
			(0.234, height), (0.116, height + 0.069)], copper, 16)
		for level in [0.19, height - 0.19]:
			cylinder("Hoop", (horizontal, 0.49, level), 0.334, 0.103, iron, 16)
			for angle, offset, depth in around(8, 0.335):
				jewel((horizontal + offset, 0.49 + depth, level), 0.026, gold, subdivisions=1)
		cylinder("Pipe collar", (horizontal, 0.49, height + 0.07), 0.136, 0.113, brass, 12)
		tube("Condenser", [(horizontal, 0.49, height + 0.085), (horizontal, 0.49, 2.081),
			(0.61 * side, 0.49, 2.19), (0.22 * side, 0.49, 2.19)], 0.077, copper)
		if side == 1:
			cylinder("Sight glass", (horizontal, 0.49, 1.694), 0.09, 0.432, jade, 16)
			tube("Cooling coil", [(horizontal + 0.123 * math.cos(turn * math.pi / 6),
				0.49 + 0.123 * math.sin(turn * math.pi / 6), 1.512 + turn * 0.0105) for turn in range(36)], 0.019, copper)
			for level in [1.507, 1.899]:
				cylinder("Sleeve", (horizontal, 0.49, level), 0.12, 0.076, brass, 12)
		cylinder("Coupling", (side * 0.26, 0.49, 2.19), 0.097, 0.09, gold, 12).rotation_euler.y = math.pi / 2
	rod("Hot crossover", (-0.23, 0.49, 2.19), (0.23, 0.49, 2.19), 0.065, iron)
	tube("Spout", [(-0.49, 0.31, 1.56), (-0.37, 0.22, 1.665), (-0.21, 0.041, 1.676), (-0.16, -0.021, 1.56)], 0.069, copper)
	cylinder("Lip", (-0.16, -0.021, 1.564), 0.092, 0.081, brass, 12)
	rod("Elixir stream", (-0.16, -0.021, 1.546), (-0.14, -0.05, 1.126), 0.036, jade)
	for depth, radius, thickness, surface in [(0.163, 0.158, 0.122, brass), (0.091, 0.122, 0.031, ivory)]:
		cylinder("Manometer", (-0.72, depth, 1.33), radius, thickness, surface, 24).rotation_euler.x = math.pi / 2
	for angle, horizontal, level in around(12, 0.10):
		if level > -0.04:
			rod("Gauge mark", (-0.72 + horizontal, 0.07, 1.33 + level), (-0.72 + horizontal * 0.78, 0.07, 1.33 + level * 0.78), 0.006, iron)
	part("Still")
	rod("Pointer", (-0.72, 0.059, 1.33), (-0.72, 0.059, 1.426), 0.011, leather)
	jewel((-0.72, 0.059, 1.33), 0.022, iron)
	part("Needle", (-0.72, 0.059, 1.33))
	cylinder("Pool", (0, -0.22, 1.222), 0.604, 0.04, jade, 40)
	part("Elixir", (0, -0.22, 1.242))
	lathe("Ash wood", (0, 0, 0), [(0.055, -1.08), (0.046, -0.83), (0.034, -0.52),
		(0.042, -0.18), (0.057, -0.14), (0.038, -0.09), (0.036, 0)], walnut, 12)
	for level in [-0.82, -0.77, -0.225, -0.14]:
		cylinder("Ladle ferrule", (0, 0, level), 0.056, 0.03, gold, 12)
	jewel((0, 0, -1.027), 0.132, copper, (1, 0.63, 1.24))
	part("Ladle")
	jewel((0, 0, 0), 0.076, leather)
	ring("Grip", (0, 0, -0.023), 0.072, 0.012, gold, segments=16)
	part("Knob")
	export("cauldron")


def page(side, turning=False):
	horizontal = side * 0.39
	box("Leaf", (horizontal, 0, 0.038), (0.758, 0.98, 0.024), parchment, 0.012)
	for direction in (-1, 1):
		box("Illuminated margin", (horizontal + direction * 0.329, 0, 0.053), (0.013, 0.876, 0.009), gold, 0)
		box("Illuminated margin", (horizontal, direction * 0.437, 0.053), (0.67, 0.012, 0.009), gold, 0)
		for end in (-1, 1):
			box("Flourish", (horizontal + direction * 0.297, end * 0.402, 0.057), (0.067, 0.067, 0.01), gold, 0).rotation_euler.z = math.pi / 4
	for index, lengths in enumerate([(0.12, 0.204, 0.092), (0.242, 0.148, 0.106), (0.145, 0.246), (0.176, 0.136, 0.079)]):
		start = horizontal - (sum(lengths) + 0.035 * (len(lengths) - 1)) / 2
		for width in lengths:
			depth = -0.151 - index * 0.065
			box("Incantation", (start + width * 0.5, depth, 0.056), (width, 0.009, 0.007), azure, 0)
			for mark in range(int(width * 25)):
				extent = 0.024 + 0.01 * ((mark + index) % 3)
				box("Ligature", (start + 0.02 + mark * 0.039, depth, 0.055), (0.008, extent, 0.01), azure, 0).rotation_euler.z = -0.36 if mark % 2 else 0.42
			start += width + 0.035
	ring("Ink halo", (horizontal, 0.146, 0.057), 0.208, 0.009, azure, segments=28, sides=6)
	ring("Gold halo", (horizontal, 0.146, 0.056), 0.241, 0.007, gold, segments=36, sides=5)
	for angle, offset, depth in around(8, 0.241):
		box("Compass", (horizontal + offset, 0.146 + depth, 0.063), (0.049, 0.026, 0.009), gold, 0).rotation_euler.z = angle
	if side == -1:
		for direction in (-1, 1):
			tube("Eye", [(horizontal + offset, 0.146 + depth * direction, 0.059)
				for offset, depth in [(-0.19, 0), (-0.08, 0.091), (0, 0.106), (0.08, 0.091), (0.19, 0)]], 0.009, azure)
		ring("Iris", (horizontal, 0.146, 0.061), 0.068, 0.011, gold, segments=20, sides=5)
		jewel((horizontal, 0.146, 0.061), 0.042, azure, (0.65, 1, 0.19))
	if turning:
		ring("Reverse seal", (horizontal, 0, 0.023), 0.214, 0.013, azure, segments=28, sides=6)
		for angle, offset, depth in around(8, 0.204):
			rod("Sunray", (horizontal, 0, 0.023), (horizontal + offset, depth, 0.023), 0.012, azure)


def arch_leaves(obj, width, curl):
	mesh = bmesh.new()
	mesh.from_mesh(obj.data)
	for step in range(-5, 6):
		bmesh.ops.bisect_plane(mesh, geom=[*mesh.edges, *mesh.faces], dist=0.0001,
			plane_co=(step * width / 6, 0, 0), plane_no=(1, 0, 0))
	for vertex in mesh.verts:
		vertex.co.z += curl * math.sin(math.pi * abs(vertex.co.x) / width)
	mesh.to_mesh(obj.data)
	mesh.free()


def lectern():
	for height, width, depth, thickness, surface in [(0.113, 1.51, 1.09, 0.216, walnut), (0.23, 1.44, 1.02, 0.064, brass),
			(0.313, 1.35, 0.96, 0.12, oak), (0.736, 1.19, 0.84, 0.82, walnut), (1.14, 1.44, 0.94, 0.093, brass),
			(1.259, 1.83, 1.17, 0.175, oak), (1.357, 1.895, 1.204, 0.089, walnut)]:
		box("Lectern", (0, 0, height), (width, depth, thickness), surface, 0.036)
	for side in (-1, 1):
		for end in (-1, 1):
			horizontal, depth = 0.536 * side, 0.375 * end
			box("Reed moulding", (horizontal, depth, 0.718), (0.194, 0.196, 0.814), oak)
			for height in [0.431, 1.021]:
				box("Capital", (horizontal, depth, height), (0.243, 0.242, 0.081), brass)
		box("Reliquary", (0, side * 0.431, 0.728), (0.426, 0.072, 0.426), brass).rotation_euler.y = math.pi / 4
		box("Enamel field", (0, side * 0.468, 0.728), (0.344, 0.032, 0.344), enamel).rotation_euler.y = math.pi / 4
		jewel((0, side * 0.498, 0.728), 0.117, azure, (0.66, 0.5, 1.35), 1)
		for end in (-1, 1):
			tube("Scrollwork", [(end * offset, side * 0.438, level) for offset, level in [(0.048, 0.983), (0.23, 1.025),
				(0.382, 0.915), (0.286, 0.824), (0.292, 0.929)]], 0.019, gold)
			box("Leaf corner", (end * 0.865, side * 0.508, 1.366), (0.185, 0.195, 0.09), brass, 0.022)
			jewel((end * 0.87, side * 0.516, 1.412), 0.048, gold, subdivisions=1)
		for index in range(2):
			wick = 1.85 + side * 0.088 - index * 0.24
			horizontal = 0.87 * side
			depth = 0.44 - 0.208 * index
			cylinder("Taper socket", (horizontal, depth, 1.44), 0.108, 0.082, brass, 12)
			cylinder("Wax taper", (horizontal, depth, (1.44 + wick) * 0.5), 0.065, wick - 1.44, ivory, 12)
			jewel((horizontal, depth, wick + 0.061), 0.042, solar, (0.82, 0.82, 1.93))
	part("Lectern")
	for side in (-1, 1):
		horizontal = 0.393 * side
		box("Bound cover", (horizontal, 0, -0.109), (0.862, 1.104, 0.097), leather, 0.029)
		box("Deckled pages", (horizontal, 0, -0.021), (0.77, 1.016, 0.101), vellum, 0.019)
		for end in (-1, 1):
			box("Corner plate", (side * 0.751, end * 0.484, -0.065), (0.15, 0.15, 0.052), gold, 0.016)
			jewel((side * 0.768, end * 0.51, -0.037), 0.028, azure)
		page(side)
	rod("Spine", (0, -0.567, -0.054), (0, 0.567, -0.054), 0.093, brass)
	for depth in [-0.515, -0.34, 0.34, 0.515]:
		ring("Spine rib", (0, depth, -0.054), 0.092, 0.015, gold, (math.pi / 2, 0, 0), 16)
	box("Bookmark", (-0.18, -0.605, -0.063), (0.082, 0.32, 0.019), leather, 0.006)
	arch_leaves(part("Codex"), 0.83, 0.077)
	page(1, True)
	arch_leaves(part("TurningLeaf"), 0.83, 0.089)
	for direction in (-1, 1):
		corners = [(0.39 + offset, 0.146 + depth * direction, 0.062) for angle, offset, depth in around(3, 0.17, math.pi / 2)]
		for index in range(3):
			rod("Seal", corners[index - 1], corners[index], 0.011, azure)
	arch_leaves(part("Sigil0"), 0.83, 0.083)
	tube("Crescent", [(0.39 + offset, 0.146 + depth, 0.062) for offset, depth in [
		(0.048, 0.16), (-0.155, 0.04), (-0.084, -0.13), (0.149, -0.07),
		(-0.02, -0.04), (-0.049, 0.066), (0.048, 0.16)]], 0.014, azure)
	jewel((0.484, 0.212, 0.067), 0.038, gold, (0.76, 1.53, 0.33), 1)
	arch_leaves(part("Sigil1"), 0.83, 0.083)
	for direction in (-1, 1):
		height = 0.146 + 0.134 * direction
		rod("Sand glass", (0.28, height, 0.062), (0.50, height, 0.062), 0.014, azure)
		rod("Neck", (0.28, height, 0.062), (0.50, 0.292 - height, 0.062), 0.014, azure)
		jewel((0.39, 0.146 + 0.088 * direction, 0.067), 0.031, gold, (1.3, 0.89, 0.37), 1)
	arch_leaves(part("Sigil2"), 0.83, 0.083)
	for angle, offset, depth in around(8, 0.158):
		rod("Crown", (0.39 + offset * 0.51, 0.146 + depth * 0.51, 0.062), (0.39 + offset, 0.146 + depth, 0.062), 0.014, azure)
	jewel((0.39, 0.146, 0.069), 0.071, solar, (1, 1, 0.32))
	arch_leaves(part("Sigil3"), 0.83, 0.083)
	for name in ["LeftLeaf", "RightLeaf"]:
		box("Loose page", (0, 0, 0), (0.347, 0.457, 0.012), vellum, 0.007)
		for index, length in enumerate([0.15, 0.22, 0.179, 0.203]):
			box("Runes", (0, 0.021 - index * 0.058, 0.008), (length, 0.016, 0.008), brass, 0)
		ring("Sigil", (0, 0.117, 0.008), 0.049, 0.009, parchment, segments=16, sides=5)
		arch_leaves(part(name), 0.19, 0.023)
	export("grimoire")


def orrery():
	lathe("Porphyry pedestal", (0, 0, 0), [(0.78, 0.014), (0.803, 0.129), (0.678, 0.19), (0.611, 0.214),
		(0.491, 0.31), (0.425, 0.518), (0.516, 0.627), (0.676, 0.692), (0.735, 0.822)], enamel, 12)
	for height, radius, thickness in [(0.145, 0.761, 0.032), (0.285, 0.524, 0.031), (0.57, 0.476, 0.042),
			(0.732, 0.716, 0.065), (0.842, 0.737, 0.032), (0.836, 0.544, 0.018)]:
		ring("Gilding", (0, 0, height), radius, thickness, brass, segments=24)
	for angle, horizontal, depth in around(12, 0.643):
		box("Hour mark", (horizontal, depth, 0.839), (0.119, 0.036, 0.028), gold, 0.008).rotation_euler.z = angle
		rod("Foot rib", (horizontal, depth, 0.185), (horizontal * 0.646, depth * 0.646, 0.538), 0.026, brass)
		jewel((0.783 * horizontal, 0.783 * depth, 0.399), 0.055, solar, (1, 1, 1.45), 1)
	for side in (-1, 1):
		coordinates = [(side * horizontal, height) for horizontal, height in [(0.531, 0.734), (0.753, 0.737), (0.986, 1.37),
			(0.997, 1.721), (0.922, 1.863), (0.852, 1.695), (0.866, 1.48)]]
		profile("Crescent bracket", (0, 0, 0), coordinates, 0.159, brass)
		rod("Bearing", (0.795 * side, 0, 1.708), (1.036 * side, 0, 1.708), 0.067, gold)
		jewel((0.955 * side, -0.082, 1.708), 0.08, azure, (1, 0.6, 1))
	part("Plinth")
	for index, radius in enumerate([0.813, 0.639, 0.47]):
		ring("Ecliptic", (0, 0, 0), radius, 0.032 if index == 0 else 0.023, gold)
		if index == 0:
			ring("Filigree", (0, 0, 0), radius - 0.065, 0.012, brass)
			for angle, horizontal, depth in around(24, radius - 0.03):
				box("Graduation", (horizontal, depth, 0), (0.093, 0.021, 0.042), brass, 0.004).rotation_euler.z = angle
		else:
			planet = azure if index == 1 else copper
			jewel((0, radius, 0), 0.121 if index == 1 else 0.11, planet)
			ring("Planet ring", (0, radius, 0), 0.159, 0.015, brass, (math.pi / 6, 0, 0), 24)
			jewel((0, -radius, 0), 0.062, ivory)
		part("Orbit" + str(index))
	jewel((0, 0, 0), 0.239, solar)
	for angle, horizontal, depth in around(8, 0.284):
		jewel((horizontal, depth, 0), 0.078, solar, (1.43, 0.59, 0.48), 1).rotation_euler.z = angle
	part("Sun")
	lathe("Axle", (0, 0, 0), [(0.061, 0), (0.061, 0.61), (0.089, 0.63), (0.089, 0.95),
		(0.117, 0.96), (0.117, 1.0)], brass, 12)
	cylinder("Collar", (0, 0, 0.65), 0.099, 0.055, gold, 12)
	part("Axle")
	ring("Handwheel", (0, 0, 0), 0.278, 0.036, brass)
	for level in [-0.023, 0.023]:
		ring("Inlay", (0, 0, level), 0.283, 0.017, gold)
	for angle, horizontal, depth in around(16, 0.322):
		box("Tooth", (horizontal, depth, 0), (0.058, 0.059, 0.06), brass, 0.009).rotation_euler.z = angle
	for angle, horizontal, depth in around(8, 0.276):
		rod("Spoke", (0, 0, 0), (horizontal, depth, 0), 0.018, gold)
		jewel((horizontal, depth, 0.032), 0.026, azure if horizontal < -0.255 else enamel, subdivisions=1)
	cylinder("Hub", (0, 0, 0), 0.11, 0.091, enamel, 12)
	ring("Hub inlay", (0, 0, 0.043), 0.103, 0.013, gold, segments=12)
	jewel((0, 0, 0.052), 0.064, solar)
	cylinder("Crank", (0.273, 0, 0.087), 0.037, 0.17, gold, 12)
	jewel((0.273, 0, 0.173), 0.079, enamel)
	ring("Finial", (0.273, 0, 0.151), 0.074, 0.011, gold, segments=16)
	part("Handwheel")
	export("orrery")


still()
lectern()
orrery()
