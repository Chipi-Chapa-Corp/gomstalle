import json
import struct
from math import ceil, cos, pi, sin, sqrt, tau

import numpy as np
from embreex import rtcore_scene
from embreex.mesh_construction import TriangleMesh


def unit(vec):
    return vec / np.maximum(np.linalg.norm(vec, axis=-1, keepdims=True), 1e-14)


def sample(points, steps, loop):
    points = np.array(points, float)
    if steps == 1:
        return points
    before = np.roll(points, 1, axis=0)
    after = np.roll(points, -1, axis=0)
    if not loop:
        before[0] = points[0]
        after[-1] = points[-1]
    tangent = (after - before) * 0.46
    next_tangent = np.roll(tangent, -1, axis=0)[:, None, :]
    section = np.arange(steps)[None, :, None] / steps
    blend = section**2 * (3 - 2 * section)
    result = points[:, None, :] * (1 - blend) + after[:, None, :] * blend + tangent[:, None, :] * section * (1 - section) ** 2 - next_tangent * (1 - section) * section**2
    if loop:
        return result.reshape((-1, points.shape[1]))
    return np.vstack((result[:-1].reshape((-1, points.shape[1])), points[-1]))


def rgb(color):
    return np.array(tuple(bytes.fromhex(color))).astype(float) / 255.0


def tint(color, scalar):
    return bytes(np.clip(rgb(color) * 255 * scalar, 0, 255).astype(np.uint8)).hex()


def rounded(values, shape):
    return np.sign(values) * np.abs(values) ** shape


def path_axes(points, loop, preferred):
    before = np.roll(points, 1, axis=0)
    after = np.roll(points, -1, axis=0)
    if not loop:
        before[0] = points[0]
        after[-1] = points[-1]
    tangent = unit(unit(after - points) + unit(points - before))
    right = unit(np.cross(tangent, preferred))
    if np.min(np.linalg.norm(right, axis=-1)) < 0.01:
        right = unit(np.cross(tangent, [0.1, 0.2, 1.3]))
    return right, np.cross(right, tangent)


def oval(center, radius, count=24, plane="xz"):
    index = np.arange(count) * tau / count
    pts = np.zeros((count, 3))
    pts[:, "xyz".index(plane[0])] = radius[0] * np.cos(index)
    pts[:, "xyz".index(plane[1])] = radius[1] * np.sin(index)
    return pts + np.array(center)


nodes = []


class Joint:
    def __init__(self, name, parent=None, offset=(0, 0, 0)):
        self.name = name
        self.offset = np.array(offset, float)
        self.world = self.offset.copy()
        self.children = []
        self.parts = []
        self.uv = []
        self.poses = {}
        if parent:
            parent.children.append(len(nodes))
            self.world += parent.world
        nodes.append(self)

    def strips(self, verts, color, mark=0, loop=False, reverse=False, shade=1, caps=()):
        length, width = verts.shape[:2]
        ids = np.arange(length * width).reshape((length, width))
        above = np.roll(ids, -1, axis=0)
        right = np.roll(ids, -1, axis=1)
        diag = np.roll(above, -1, axis=1)
        tris = np.stack([ids, above, right, right, above, diag], axis=-1)
        if not loop:
            tris = tris[:-1]
        tris = tris.reshape((-1, 3))
        for end in caps:
            ring = ids[end, ::1 if end == 0 else -1]
            cap = np.column_stack((np.full(width - 2, ring[0]), ring[1:-1], ring[2:]))
            tris = np.vstack((tris, cap))
        if reverse:
            tris = tris[:, ::-1]
        cols = np.zeros((length, width, 4))
        cols[:, :, :3] = rgb(color) * np.broadcast_to(shade, (length, width))[..., None]
        cols[:, :, 3] = mark
        self.parts.append((verts.reshape((-1, 3)), tris, cols.reshape((-1, 4))))

    def form(self, color, sections, faces=20, steps=1, mark=0, shape=1, warp=None, caps=()):
        data = sample([tuple(row) + (0,) * (5 - len(row)) for row in sections], steps, False)
        height, width, depth, forward, side = data.T[:, :, None]
        theta = np.arange(faces)[None, :] * tau / faces
        verts = np.stack(
            [
                side + rounded(np.cos(theta), shape) * np.maximum(0.0002, width),
                np.broadcast_to(height, (len(data), faces)),
                forward + rounded(np.sin(theta), shape) * np.maximum(0.0002, depth),
            ],
            axis=-1,
        )
        if warp:
            warp(verts, theta, np.linspace(0, 1, len(data))[:, None])
        self.strips(verts, color, mark, caps=caps)

    def oval(self, color, center, size, faces=14, rings=8, tilt=0, mark=0, shape=1, yaw=0):
        elevation = np.linspace(-pi / 2, pi / 2, rings + 1)[:, None]
        theta = np.arange(faces)[None, :] * tau / faces
        side = rounded(np.cos(theta) * np.cos(elevation), shape) * size[0]
        height = rounded(np.sin(elevation), shape) * size[1]
        depth = rounded(np.sin(theta) * np.cos(elevation), shape) * size[2]
        side, height = side * cos(tilt) - height * sin(tilt), height * cos(tilt) + side * sin(tilt)
        side, depth = side * cos(yaw) + depth * sin(yaw), depth * cos(yaw) - side * sin(yaw)
        self.strips(np.stack([side, height, depth], axis=-1) + np.array(center), color, mark)

    def path(self, color, points, radius, faces=9, steps=2, mark=0, loop=False, up=(0, 0, 1), aspect=1, shade=1, shape=1):
        coords = sample(np.column_stack([points, np.broadcast_to(radius, len(points))]), steps, loop)
        arc = coords[:, :3]
        right, normal = path_axes(arc, loop, up)
        theta = np.arange(faces)[None, :, None] * tau / faces
        offset = right[:, None, :] * rounded(np.cos(theta), shape) + normal[:, None, :] * rounded(np.sin(theta), shape) * aspect
        verts = arc[:, None, :] + offset * np.maximum(coords[:, None, 3:4], 0.0001)
        self.strips(verts, color, mark, loop=loop, shade=shade)

    def hoop(self, color, center, size, radius, mark=0, plane="xz", count=24, faces=8):
        up = {"xz": (0, 1, 0), "xy": (0, 0, 1), "yz": (1, 0, 0)}[plane]
        self.path(color, oval(center, size, count, plane), radius, faces, 1, mark, True, up)

    def rope(self, color, points, radius, twists, up=(0, 0, 1), loop=False):
        arc = sample(points, max(1, ceil(twists * 8 / len(points))), loop)
        right, normal = path_axes(arc, loop, up)
        phase = np.linspace(0, twists * tau, len(arc), endpoint=not loop)[:, None]
        for strand in range(3):
            curve = arc + radius * 0.43 * (np.sin(phase) * right + np.cos(phase) * normal)
            self.path(tint(color, 1 - 0.045 * strand), curve, radius * 0.58, 6, 1, loop=loop, up=up)
            phase += tau / 3

    def assemble(self):
        verts, triangles, colors = zip(*self.parts)
        offset = np.cumsum([0] + [len(part) for part in verts])
        self.verts = np.vstack(verts)
        self.triangles = np.vstack([tris + index for tris, index in zip(triangles, offset)])
        self.colors = np.vstack(colors)
        first, second, third = self.verts[self.triangles].transpose((1, 0, 2))
        vectors = np.cross(second - first, third - first)
        normals = np.zeros_like(self.verts)
        for side in self.triangles.T:
            np.add.at(normals, side, vectors)
        normals = unit(normals)
        rounded = np.round(self.verts, 5)
        _, inverse = np.unique(rounded, return_inverse=True, axis=0)
        smooth = np.zeros_like(self.verts)
        np.add.at(smooth, inverse, normals)
        self.normals = unit(smooth[inverse])

    def pose(self, label, sculpt, *args):
        baseline = self.parts
        self.parts = []
        sculpt(self, *args)
        self.assemble()
        self.poses[label] = (self.verts, self.normals)
        self.parts = baseline


def occlude(quality, meshes, reach):
    scene = rtcore_scene.EmbreeScene()
    vertices = []
    normals = []
    for node in meshes:
        positions = (node.verts + node.world).astype("f")
        TriangleMesh(scene, positions, node.triangles.astype("i"))
        vertices.append(positions)
        normals.append(node.normals)
    vertices = np.concatenate(vertices)
    normals = np.concatenate(normals).astype("f")
    offset = vertices + normals * (reach * (0.008 / 0.17))
    total = np.zeros(len(vertices))
    for index in range(quality):
        height = 2 * (index + 0.5) / quality - 1
        angle = index * pi * (3 - sqrt(5))
        horizontal = sqrt(1 - height**2)
        direction = np.array([horizontal * cos(angle), height, horizontal * sin(angle)], dtype="f")
        rays = unit(normals + direction)
        distance = scene.run(offset, rays, query="DISTANCE")
        total += np.exp(-np.maximum(0, distance) / reach)
    index = 0
    for node in meshes:
        count = len(node.verts)
        occlusion = total[index : index + count] / quality
        index += count
        strength = np.where(node.colors[:, 3] > 0.65, 0.26, 0.56)
        node.colors[:, :3] *= 1 - (occlusion * strength)[:, None] * [0.85, 0.94, 1.0]


def export(path, quality=64, *, separate=False, reach=0.17):
    doc = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [], "meshes": [], "buffers": [], "bufferViews": [], "accessors": []}
    binary = bytearray()

    def data(array, dtype):
        column = 1 if array.ndim == 1 else array.shape[1]
        info = {
            "bufferView": len(doc["bufferViews"]),
            "componentType": {"f": 5126, "B": 5121, "H": 5123}[dtype],
            "type": ["", "SCALAR", "VEC2", "VEC3", "VEC4"][column],
            "count": len(array),
        }
        if dtype == "f":
            info["min"] = array.min(axis=0).tolist()
            info["max"] = array.max(axis=0).tolist()
        if dtype == "B":
            info["normalized"] = True
        raw = array.astype(dtype).tobytes()
        view = {"buffer": 0, "byteLength": len(raw), "byteOffset": len(binary)}
        binary.extend(raw)
        binary.extend(bytes((-len(binary)) % 4))
        doc["bufferViews"].append(view)
        doc["accessors"].append(info)
        return len(doc["accessors"]) - 1

    for node in nodes:
        if node.parts:
            node.assemble()
    print("Triangles", sum(len(node.triangles) for node in nodes if node.parts))
    meshes = [node for node in nodes if node.parts]
    for group in ([[node] for node in meshes] if separate else [meshes]):
        occlude(quality, group, reach)
    for node in nodes:
        entry = {"name": node.name, "translation": node.offset.tolist()}
        if node.children:
            entry["children"] = node.children
        if node.parts:
            assert len(node.verts) < 65535
            entry["mesh"] = len(doc["meshes"])
            color = np.clip(node.colors, 0, 1)
            color[:, :3] = np.where(color[:, :3] < 0.04045, color[:, :3] / 12.92, ((color[:, :3] + 0.055) / 1.055) ** 2.4)
            primitive = {
                "attributes": {"POSITION": data(node.verts, "f"), "NORMAL": data(node.normals, "f"), "COLOR_0": data(np.round(color * 255), "B")},
                "indices": data(node.triangles.ravel(), "H"),
            }
            mesh = {"name": node.name, "primitives": [primitive]}
            if node.uv:
                uv = np.vstack(node.uv)
                assert uv.shape == (len(node.verts), 2)
                primitive["attributes"]["TEXCOORD_0"] = data(uv, "f")
            if node.poses:
                uv = node.verts[:, :2] + node.verts[:, 2, None] * [0.31, 0.43]
                primitive["attributes"]["TEXCOORD_0"] = data(uv, "f")
                mesh["extras"] = {"targetNames": list(node.poses)}
                mesh["weights"] = [0.0] * len(node.poses)
                primitive["targets"] = [{"POSITION": data(verts - node.verts, "f"), "NORMAL": data(normals - node.normals, "f")} for verts, normals in node.poses.values()]
            doc["meshes"].append(mesh)
        doc["nodes"].append(entry)
    doc["buffers"].append({"byteLength": len(binary)})
    header = json.dumps(doc, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    with open(path, "wb") as output:
        output.write(struct.pack("<4sIII4s", b"glTF", 2, 28 + len(header) + len(binary), len(header), b"JSON"))
        output.write(header)
        output.write(struct.pack("<I4s", len(binary), b"BIN\0"))
        output.write(binary)
