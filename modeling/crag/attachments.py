import random
import sys
from pathlib import Path

import numpy as np
from embreex.mesh_construction import TriangleMesh
from embreex.rtcore_scene import EmbreeScene

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts/art/dawn/troll"))
from build import CRAG, Joint, nodes, proportion, torso


class Patch:
    def __init__(self, part):
        points, triangles, colors = part
        self.tag = round(colors[0, 3] * 100)
        self.center = points.mean(axis=0).round(3).tolist()
        self.low = points.min(axis=0)
        self.high = points.max(axis=0)
        self.scene = EmbreeScene()
        TriangleMesh(self.scene, points.astype("f"), triangles.astype("i"))
        start = triangles.flatten()
        end = np.roll(triangles, 1, axis=1).flatten()
        self.edges = (points[end] - points[start]).astype("f")
        self.origins = points[start].astype("f") - 0.0001 * self.edges

    def crosses(self, origins, edges):
        if np.any(origins.max(axis=0) < self.low) or np.any(origins.min(axis=0) > self.high):
            return False
        distance = self.scene.run(origins.astype("f", copy=False), edges.astype("f", copy=False), query="DISTANCE")
        return np.any((distance >= 0) & (distance < 1.0002))

    def touches(self, other):
        if np.any(self.high < other.low) or np.any(other.high < self.low):
            return False
        return self.crosses(other.origins, other.edges) or other.crosses(self.origins, self.edges)


def groups(parts):
    remaining = set(range(len(parts)))
    while remaining:
        group = {min(remaining)}
        remaining -= group
        stack = list(group)
        while stack:
            part = parts[stack.pop()]
            linked = {i for i in remaining if part.touches(parts[i])}
            stack.extend(linked)
            remaining -= linked
            group |= linked
        yield sorted(group)


random.seed(31)
torso(Joint("Body", Joint("Elder"), (0, 1.58, 0)), CRAG)
proportion(nodes, CRAG)
patterns = {}
for node in nodes:
    for index, (vertices, _, _) in enumerate(node.parts):
        pattern = (vertices - vertices.mean(axis=0)).round(5)
        pattern[pattern == 0] = 0
        key = pattern.tobytes()
        assert key not in patterns, (node.name, index, patterns[key])
        patterns[key] = (node.name, index)
    parts = [Patch(part) for part in node.parts]
    components = list(groups(parts))
    for group in components[1:]:
        print(node.name, group, parts[group[0]].tag, parts[group[0]].center)
    assert len(components) <= 1, node.name
print(len(patterns), "distinct patches")
