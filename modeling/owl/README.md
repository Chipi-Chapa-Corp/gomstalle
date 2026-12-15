# Owl Sentinel

The original asset and this rework start at fcae75d804804bd435aa66f0c88a48060e1ede45. Restore scenes/dawn/owl at that revision for the exact GLB, preview, imports, motion and shader. The editable input is the GLB with its embedded color, UV and three mesh nodes. No earlier generator is tracked. Reimport with GodotSteam 4.5.1 and run from the project root on an isolated display.

```sh
godot --path . --audio-driver Dummy --resolution 64x64 --fixed-fps 60 --script res://scripts/art/capture_model.gd -- res://modeling/owl/pose.gd res://modeling/owl STEP
```

Use the checked-in frame.cfg, seed 31 and the unchanged rest transform. The pose runs the actual setup including its material override.
