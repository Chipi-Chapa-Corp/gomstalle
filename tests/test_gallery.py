import subprocess
import tempfile
import unittest
from pathlib import Path

from scripts.art.gallery import catalog


class GalleryTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)

    def test_discovers_new_models_and_nested_images(self):
        self.assertEqual(catalog(self.root), {})
        step = self.root / "elder" / "09-detail"
        (step / "forest").mkdir(parents=True)
        (step / "forest/night.png").touch()
        (step / "front.webp").touch()
        (step / "notes.txt").write_text("Inspect hand")
        (step / "source.tar.gz").touch()
        (step.parent / "frame.cfg").touch()
        references = self.root / "lamp" / "references"
        references.mkdir(parents=True)
        (references / "sources.txt").write_text("Sketch")

        models = catalog(self.root)
        self.assertEqual(list(models), ["elder", "lamp"])
        self.assertEqual(models["elder"][0]["images"], ["forest/night.png", "front.webp"])
        self.assertEqual(models["elder"][0]["notes"], "Inspect hand")
        self.assertEqual(models["lamp"][0]["notes"], "Sketch")

    def test_reviews_and_fixes_follow_capture_history(self):
        def git(*args: str):
            subprocess.run(["git", *args], cwd=self.root, check=True, capture_output=True)

        git("init")
        steps = ["05-core-01-review", "06-core-01-fix", "05-core-02-review", "06-core-02-fix"]
        for name in steps:
            folder = self.root / "elder" / name
            folder.mkdir(parents=True)
            (folder / "overview.png").touch()
            if name != steps[-1]:
                git("add", "elder")
                git(
                    "-c",
                    "user.name=Test",
                    "-c",
                    "user.email=test@example.org",
                    "commit",
                    "-m",
                    name,
                )

        self.assertEqual([step["name"] for step in catalog(self.root)["elder"]], steps)
