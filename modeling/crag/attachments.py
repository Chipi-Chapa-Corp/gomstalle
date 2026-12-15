import random
import sys
from pathlib import Path

import numpy as np
from embreex.mesh_construction import TriangleMesh
from embreex.rtcore_scene import EmbreeScene

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts/art/dawn/troll"))
from build import CRAG, Joint, nodes, proportion, torso
from palette import LEATHER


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

    def touches(self, other):
        if np.any(self.high < other.low) or np.any(other.high < self.low):
            return False
        for src, dst in ((self, other), (other, self)):
            distance = dst.scene.run(src.origins, src.edges, query="DISTANCE")
            if np.any((distance >= 0) & (distance < 1.0002)):
                return True
        return False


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
    if node.name == "Body":
        shell, *gear = node.parts
        coat = Patch(shell)
        (sling,) = (vertices for vertices, _, paint in gear if paint[0, 3] == LEATHER and np.ptp(vertices[:, 1]) > 2)
        rails = sling.reshape(-1, 8, 3)[:, [1, 4]]
        assert np.all((rails[0, :, 1] > 0.23) & (rails[0, :, 1] < 0.4))
        tail = rails[(rails[:, :, 1].max(axis=1) < 0.51) & (rails[:, :, 2].min(axis=1) > 0)]
        assert np.all(tail[:, :, 2] + 0.42 * tail[:, :, 0] < 1.105)
        edge = tail.reshape(-1, 3)
        forward = np.tile([0, 0, 1], (len(edge), 1)).astype("f")
        inset = coat.scene.run((edge + forward).astype("f"), -forward, query="DISTANCE") - 1
        print("Fold clearance", inset.min(), inset.max())
        assert np.all((inset > 0) & (inset < 0.11))
        face = rails[rails[:, :, 1].min(axis=1) > 0.58].reshape(-1, 3)
        direction = (face - [0, 1.31, 0]) * [0.35, 0.65, 1]
        direction /= np.linalg.norm(direction, axis=1)[:, None]
        clearance = coat.scene.run((face + direction * 0.6).astype("f"), -direction.astype("f"), query="DISTANCE") - 0.6
        print("Piping clearance", clearance.min(), clearance.max())
        assert np.all((clearance > 0) & (clearance < 0.12))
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
print(len(patterns), "distinct patches with no disconnected groups within joints")
