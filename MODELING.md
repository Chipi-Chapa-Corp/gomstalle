# Modeling

Strictly follow this workflow when creating, reworking or placing a model in the game. Keep the ten steps in order. **Three iterations are the minimum for each review loop. Keep going until there’s not a single nitpick.**

## Keep the evidence in the repo

Use `modeling/<model>/` for the whole history. Give each step and each iteration its own numbered directory. Never overwrite an earlier result.

- **Save every reference** in `references/` as soon as you receive, create or use it. Keep the original files, crops, sketches and annotated feedback. Record the source, URL where applicable, and what each reference establishes in `references/sources.txt`. A link, chat attachment or temporary file alone is insufficient.
- **Before touching an existing model**, check whether its initial state is already preserved. If missing, save the original model, its editable source, materials, textures, rig, current preview and baseline captures. A committed, reproducible state can be preserved by recording its full Git revision, paths and build command alongside the captures. Copy any uncommitted inputs into the repository. When revisiting a model, keep that original and record the actual starting state of this rework too.
- **At every step, including every validation and correction**, call the capture script below on the current model. Save the descriptions, findings, decisions, changes and current result in that step’s `notes.txt` alongside the images. Keep the exact model and sources recoverable at each step with a scoped local Git commit or a snapshot in that directory. Include the pose, capture settings and any extra close-ups. If no geometry exists yet, persist the descriptions and reference material, then begin captures as soon as there is geometry.
- **Send the user the description and current result at each step before moving on.** Show the overview, link the full views and notes, and show close-ups of the relevant details. During a review, point to each defect in a named view. After correcting it, show the same view and explain what changed. Do this for every iteration, including the final inspection. Do not batch the history into a final report.

## Browse the history

Run `python3 scripts/art/gallery.py` from the repository root and open [the local gallery](http://127.0.0.1:8765/). Refresh to pick up new models and steps. Select an iteration, use the arrow keys to change views, or choose **Compare with** to see two iterations from the same angle. Click an image for full resolution.

## Repeatable captures

Use [capture_model.gd](scripts/art/capture_model.gd) in an imported Godot project with a rendering display. For agent-owned Linux captures, run the command through the isolated-gui helper on its private display. Use the same engine, renderer, pose, seed and history directory throughout.

```sh
godot --path . --audio-driver Dummy --resolution 64x64 --fixed-fps 60 \
	--script res://scripts/art/capture_model.gd -- \
	"$model_path" "res://modeling/$model_name" "$step_name"
```

Set the model resource path, model name and a fresh numbered step name before running the command. Use a `.glb` or `.tscn` with a 3D root, or a `Node3D` pose script that assembles the actual model synchronously in `_ready()`. Persist the pose script. Orient the front toward +Z with +Y up. Rebuild and reimport changed assets before capturing.

The first capture locks the center, orthographic scale and crop in `frame.cfg`. Keep that file. The same three lights follow the camera. Each view renders at 3840 × 3840 before cropping to WebP. The 3840 × 2880 `overview.png` combines the views in this order.

| First | Second | Third | Fourth |
| --- | --- | --- | --- |
| Front | Right | Back | Left |
| Front right | Back right | Back left | Front left |
| Top | Bottom | High | Low |

Inspect every full-size view. Check hidden attachments with additional close-ups, cutaways or poses. If the model outgrows the frame, keep the old series. Copy `frame.cfg` into a new series directory, increase `size`, set `margin` to zero and recapture the starting state and subsequent steps with that wider frame. Include in-game views under actual lighting as well.

## Workflow

1. **List every element.** Break each part down to its smallest meaningful details, including hidden ones. Describe each element’s purpose, exact position, shape, size, construction, texture and response to light.
2. **List every relationship.** Work through how the model forms or is assembled, used and taken apart where applicable. Trace each connection end to end. Explain what supports each part, what holds it in place and how it moves. Add anything missing to the inventory.
3. **Describe the materials and light maps.** For each material specify its real rigidity, metallic response, roughness, wear, reflections, baked shading and response to moving light. Softness, hardness, stiffness and feel must be clear by looking at it.
4. **Build the core model.** Establish the base, silhouette, proportions, structure and points of contact without additional accessories or decorations.
5. **Review every element and relationship.** Before reading earlier notes, list everything again from scratch. Inspect the bare geometry and finished surfaces from all sides. Isolate parts and use close-ups, sections and different poses to expose hidden construction and actual contact. Compare inventories and account for every discrepancy. Question the design itself even when it matches the plan.

   Write a short review for each entry in `notes.txt`. State what the geometry shows, whether the construction, function and appearance make sense, and which view or measurement proves it. Record every defect. Missing or inconclusive evidence leaves the entry unverified.
6. **Solve every issue found in step 5.** Correct the underlying construction or material. Rebuild, capture, and check each fix against its description and the previous images. Check for regressions from other angles and in use.
7. **Complete at least three passes through steps 5–6 on the core.** Continue until no new entries emerge and every core entry passes. Reinspect the corrected core before proceeding.
8. **Refine the details.** Build the accessories, fastenings, tiny parts, surface layers and wear. Apply steps 1–3 to any new elements and check how they attach to the core.
9. **Repeat the full review loop in step 7 on the assembled model.** Start a fresh count. Check every detail and observe each interaction in the game.
10. **Verify and save the final model.** Go over every explicit and implicit rule, compare the result with the request and all references, and verify it in context. If you find anything, return to the relevant review loop. Capture the finished model and save a representative image next to the model for easy reference. Keep the full history in the repo.

## Hard rules

- Never build finished objects from geometric primitives. Shape each component around its construction, load, growth and wear.
- Build the layers and fine structure that give each material its real appearance. Game instances may reuse a model. Never copy identical elements within one model.
- Nothing may float unless airborne. Allow only intentional, explained intersections. Mesh contact alone proves nothing about construction.
- Judge the geometry that exists. Never assume a missing part or infer more than a check proves. Any failed or unverified entry blocks approval.
