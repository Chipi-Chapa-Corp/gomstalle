import random

import numpy as np
from build import ELDER, Joint, nodes, proportion, torso
from embreex.mesh_construction import TriangleMesh
from embreex.rtcore_scene import EmbreeScene
from scipy.spatial.transform import Rotation

random.seed(31)
torso(Joint("Body", Joint("Elder"), (0, 1.58, 0)), ELDER)
proportion(nodes, ELDER)
parts = {node.name: node for node in nodes}
head = parts["Head"]
skin, skull_faces, _ = head.parts[0]
skull = EmbreeScene()
TriangleMesh(skull, skin.astype("f"), skull_faces.astype("i"))


def attached(vertices, faces):
	triangles = vertices[faces]
	edges = np.roll(triangles, -1, axis=1) - triangles
	hits = skull.run(triangles.reshape(-1, 3).astype("f"), edges.reshape(-1, 3).astype("f"), query="INTERSECT", output=1)
	return np.any((hits["primID"] >= 0) & (hits["tfar"] <= 1))


for tag, side in (("West", -1), ("East", 1)):
	eye = parts["Eye" + tag]
	brow = parts["Brow" + tag]
	eye.assemble()
	brow.assemble()
	for pose, tilt, lift, opening in [("rest", 0.014, 0, 1), ("blink", 0.014, 0, 0.05), ("bellow", 0.254, 0, 1), ("shock", -0.25, 0.08, 1.15)]:
		arch = Rotation.from_euler("z", side * tilt).apply(brow.verts) + brow.offset + [0, lift, 0]
		iris = eye.verts * [1, opening, 1] + eye.offset
		assert attached(arch, brow.parts[0][1]) and attached(iris, eye.triangles), (tag, pose)
		scene = EmbreeScene()
		TriangleMesh(scene, arch.astype("f"), brow.triangles.astype("i"))
		pupil = iris[-64:]
		hits = scene.run(pupil.astype("f"), np.tile([0, 0, 1], (len(pupil), 1)).astype("f"))
		print(tag, pose, "pupil vertices visible past brow", np.count_nonzero(hits < 0))
		assert np.all(hits[-32:] < 0), (tag, pose)
