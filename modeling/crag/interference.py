import json
import sys
from collections import Counter

import numpy as np
from attachments import Patch, nodes
from palette import LEATHER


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
leaves = [p for p in body if p[2][0, 3] == LEATHER and p[0][:, 1].min() < -0.5]
rear, front = sorted(leaves, key=lambda p: p[0][:, 2].mean())
rope = combined(p for p in body if p[0][:, 1].min() < -0.06 and p[0][:, 0].min() > 0.3 and p[0][:, 2].min() > 0.4)
collar = combined(p for p in body if p[0][:, 2].min() > 0.45 and 0.61 < p[0][:, 1].min() < 1.6)
tests = [
    ("rope", rope, "ThighEast"),
    ("rear", Patch(rear), "Sack"),
    ("front", Patch(front), "ThighEast"),
    ("front", Patch(front), "ThighWest"),
    ("collar", collar, "Braid"),
]
for name, target, joint in tests:
    moving = combined(parts[joint])
    hits = [label for label, poses in samples.items() if crosses(target, moving, np.array(poses[joint]))]
    print(name, joint, len(hits), Counter(label.split("-")[0] for label in hits), hits[:2])
