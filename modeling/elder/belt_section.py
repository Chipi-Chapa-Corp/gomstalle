import sys

import numpy as np
from PIL import Image, ImageDraw

from elder_garb import belt
from palette import METAL
from sculpt import Joint


body = Joint("Body")
belt(body)
image = Image.new("RGB", (1080, 720), "#20282f")
draw = ImageDraw.Draw(image)
for row, height in enumerate((0.301, 0.382)):
	for vertices, indices, colors in body.parts:
		faces = vertices[indices]
		edges = np.roll(faces, -1, axis=1) - faces
		mask = (faces[:, :, 1] > height) != (np.roll(faces[:, :, 1], -1, axis=1) > height)
		start = faces[mask]
		delta = edges[mask]
		points = start + delta * ((height - start[:, 1]) / delta[:, 1])[:, None]
		screen = np.column_stack((points[:, 0] + 0.38, 1.07 - points[:, 2] + row * 0.36)) * 1000
		for segment in screen.reshape(-1, 4):
			draw.line(segment.tolist(), fill="#ffd46a" if colors[0, 3] == METAL else "#d48562", width=3)
image.save(sys.argv[1])
