from pathlib import Path
from sys import argv

import numpy as np
from PIL import Image
from scipy import ndimage

root = Path(__file__).parent
views = sorted((root / argv[1]).glob("*.webp"))
assert len(views) == 12
for view in views:
    pixels = np.asarray(Image.open(view).convert("RGBA"))
    labels, count = ndimage.label(pixels[:, :, 3], np.ones((3, 3)))
    bounds = ndimage.find_objects(labels)
    areas = np.bincount(labels.ravel())[1:]
    main = areas.argmax()
    y, x = bounds[main]
    islands = [(b[1].start, b[0].start, int(areas[i])) for i, b in enumerate(bounds) if i != main and areas[i] >= 6]
    changes = ""
    if len(argv) > 2:
        old = np.asarray(Image.open(root / argv[2] / view.name).convert("RGBA"))
        changes = np.count_nonzero(np.any(np.abs(pixels.astype(np.int16) - old) > 36, axis=2))
    print(view.stem, (x.start, y.start, x.stop, y.stop), changes, islands[:6])
