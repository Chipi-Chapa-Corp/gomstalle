import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import review


class ReviewTests(unittest.TestCase):
	def setUp(self):
		temporary = tempfile.TemporaryDirectory()
		self.addCleanup(temporary.cleanup)
		self.folder = Path(temporary.name)
		self.scene = self.folder / "fixture.blend"
		self.scene.write_bytes(b"fixture")
		views = self.folder / "views"
		views.mkdir()
		for name in [*review.VIEWS, *review.CROPS, "target", "cave-stone"]:
			(views / f"{name}.png").write_text(name)
		for name in review.CROPS:
			(views / f"target-{name}.png").write_text(name)
		target = patch.object(review, "TARGET_HASH", review.digest(views / "target.png"))
		target.start()
		self.addCleanup(target.stop)
		self.audit = self.folder / "audit.json"
		self.audit.write_text(json.dumps({"blockers": []}))
		self.manifest = self.folder / "manifest.json"
		self.record = {
			"scene": review.digest(self.scene), "mode": "capture", "audit": review.digest(self.audit),
			"images": review.inventory(self.folder), "rig": review.digest(review.ROOT / "hollow_scene.py"),
		}
		self.manifest.write_text(json.dumps(self.record))
		self.verdict = self.folder / "verdict.json"
		self.findings = {
			"packet": review.digest(self.manifest), "reviewer": "test fixture",
			"regions": {name: {"check": prompt, "result": "pass", "evidence": "wide.png test fixture"}
				for name, prompt in review.REVIEW.items()},
		}
		self.verdict.write_text(json.dumps(self.findings))

	def test_complete_record(self):
		review.verify(self.scene, self.folder)

	def test_scene_changed(self):
		self.scene.write_bytes(b"edited")
		with self.assertRaisesRegex(ValueError, "Scene changed"):
			review.verify(self.scene, self.folder)

	def test_unreviewed_or_inconclusive(self):
		for result in ("pending", "fail", "inconclusive"):
			with self.subTest(result=result), self.assertRaisesRegex(ValueError, "moss"):
				self.findings["regions"]["moss"]["result"] = result
				self.verdict.write_text(json.dumps(self.findings))
				review.verify(self.scene, self.folder)

	def test_missing_or_changed_view(self):
		view = self.folder / "views" / "right-bank.png"
		view.write_bytes(b"wrong camera")
		with self.assertRaisesRegex(ValueError, "images"):
			review.verify(self.scene, self.folder)
		view.unlink()
		with self.assertRaises(FileNotFoundError):
			review.verify(self.scene, self.folder)

	def test_no_unanchored_praise(self):
		self.findings["regions"]["water"]["evidence"] = "looks good"
		self.verdict.write_text(json.dumps(self.findings))
		with self.assertRaisesRegex(ValueError, "water"):
			review.verify(self.scene, self.folder)

	def test_wrong_packet(self):
		self.findings["packet"] = "different"
		self.verdict.write_text(json.dumps(self.findings))
		with self.assertRaisesRegex(ValueError, "stale"):
			review.verify(self.scene, self.folder)

	def test_draft_is_never_final(self):
		self.record["mode"] = "draft"
		self.manifest.write_text(json.dumps(self.record))
		with self.assertRaisesRegex(ValueError, "Draft"):
			review.verify(self.scene, self.folder)

	def test_technical_defect(self):
		self.audit.write_text(json.dumps({"blockers": ["light"]}))
		with self.assertRaisesRegex(ValueError, "Changed audit"):
			review.verify(self.scene, self.folder)
		self.record["audit"] = review.digest(self.audit)
		self.manifest.write_text(json.dumps(self.record))
		with self.assertRaisesRegex(ValueError, "technical"):
			review.verify(self.scene, self.folder)


if __name__ == "__main__":
	unittest.main()
