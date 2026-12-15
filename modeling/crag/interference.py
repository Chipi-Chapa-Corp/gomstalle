import json
import sys
from collections import Counter

import numpy as np
from attachments import Patch, nodes
from palette import APRON, COIL, LEAD, LEATHER


def flex(part, pose):
    vertices, triangles, colors = part
    up = np.array(pose["height"])
    height = vertices @ up[:3] + up[3]
    travel = np.maximum(0, 0.134 - height)
    angle = np.minimum(travel / 0.103, np.pi / 2)
    lift = travel - 0.103 * np.sin(angle)
    slide = travel - 0.103 * angle + 0.103 * (1 - np.cos(angle))
    result = vertices.copy()
    normal = up[1:3]
    result[:, 1:] += (np.outer(lift, normal) + np.outer(slide, [-normal[1], normal[0]])) / (normal @ normal)
    return result, triangles, colors


def combined(parts):
    vertices = []
    triangles = []
    offset = 0
    for points, faces, _ in parts:
        vertices.append(points)
        triangles.append(faces + offset)
        offset += len(points)
    return Patch((np.vstack(vertices), np.vstack(triangles), np.zeros((1, 4))))


def crosses(target, moving, pose):
    basis, offset = pose[:3], pose[3]
    origins = moving.origins @ basis + offset
    if np.any(origins.max(axis=0) < target.low) or np.any(origins.min(axis=0) > target.high):
        return False
    distances = target.scene.run(origins.astype("f"), (moving.edges @ basis).astype("f"), query="DISTANCE")
    return np.any((distances >= 0) & (distances < 1.0002))


samples = {}
with open(sys.argv[1]) as log:
    for row in log:
        if row.startswith("CRAG "):
            _, label, data = row.split(" ", 2)
            samples[label] = json.loads(data)
assert len(samples) == 252
parts = {joint.name: joint.parts for joint in nodes}
body = parts["Body"]
leaves = [p for p in body if p[2][0, 3] in (APRON, LEATHER) and p[0][:, 1].min() < -0.5]
rear, front = sorted(leaves, key=lambda p: p[0][:, 2].mean())
coil = [p for p in body if p[2][0, 3] == COIL]
assert len(coil) == 6
for part in [front, *coil]:
    lowest = min((flex(part, pose)[0] @ np.array(pose["height"][:3])).min() + pose["height"][3] for pose in samples.values())
    assert lowest > 0.03, lowest
rigid = np.vstack([v for v, _, c in body if c[0, 3] not in (APRON, COIL, LEAD)])
ground = np.column_stack((rigid, np.ones(len(rigid)))) @ np.array([s["height"] for s in samples.values()]).T
print("Lowest rigid body point", ground.min())
assert ground.min() > 0
band = combined(p for p in body if np.ptp(p[0][:, 0]) > 2 and p[0][:, 1].min() > 0.18 and p[0][:, 1].max() < 0.45)
collar = combined(p for p in body if p[0][:, 2].min() > 0.45 and 0.61 < p[0][:, 1].min() < 1.6)
tests = [
    ("band", band, "ThighEast"),
    ("band", band, "ThighWest"),
    ("rope", coil, "ThighEast"),
    ("rear", Patch(rear), "Sack"),
    ("front", [front], "ThighEast"),
    ("front", [front], "ThighWest"),
    ("collar", collar, "Braid"),
]
for name, target, joint in tests:
    moving = combined(parts[joint])
    hits = []
    for label, poses in samples.items():
        fixed = combined(flex(p, poses) for p in target) if isinstance(target, list) else target
        if crosses(fixed, moving, np.array(poses[joint])):
            hits.append(label)
    print(name, joint, len(hits), Counter(label.split("-")[0] for label in hits), hits[:2])
    assert not hits
