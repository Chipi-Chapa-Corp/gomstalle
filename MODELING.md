# Modeling

Strictly follow this workflow when creating, reworking or placing a model in the game. Keep the ten steps in order. **Three iterations are the minimum for each review loop. Keep going until there’s not a single nitpick.**

## Keep the evidence in the repo

Use `modeling/<model>/` for the whole history. Give each step and each iteration its own numbered directory. Never overwrite an earlier result.

- **Save every reference** in `references/` as soon as you receive, create or use it. Keep the original files, crops, sketches and annotated feedback. Record the source, URL where applicable, and what each reference establishes in `references/sources.txt`. A link, chat attachment or temporary file alone is insufficient.
- **Before touching an existing model**, check whether its initial state is already preserved. If missing, save the original model, its editable source, materials, textures, rig, current preview and baseline captures. A committed, reproducible state can be preserved by recording its full Git revision, paths and build command alongside the captures. Copy any uncommitted inputs into the repository. When revisiting a model, keep that original and record the actual starting state of this rework too.
- **At every step, including every validation and correction**, call the capture script below on the current model. Save the descriptions, findings, decisions, changes and current result in that step’s `notes.txt` alongside the images. Keep the exact model and sources recoverable at each step with a scoped local Git commit or a snapshot in that directory. Include the pose, capture settings and any extra close-ups. If no geometry exists yet, persist the descriptions and reference material, then begin captures as soon as there is geometry.
- **Send the user the description and current result at each step before moving on.** Show the overview, link the full views and notes, and show close-ups of the relevant details. During a review, point to each defect in a named view. After correcting it, show the same view and explain what changed. Do this for every iteration, including the final inspection. Do not batch the history into a final report.

## Repeatable captures

Use [capture_model.gd](scripts/art/capture_model.gd) in an imported Godot project with a rendering display. For agent-owned Linux captures, run the command through the isolated-gui helper on its private display. Use the same engine, renderer, pose, seed and history directory throughout. For example, the Elder’s [pose script](scripts/art/dawn/elder_pose.gd) sets up the game materials, hand and lantern together.

```sh
godot --path . --audio-driver Dummy --resolution 64x64 --fixed-fps 60 \
	--script res://scripts/art/capture_model.gd -- \
	res://scripts/art/dawn/elder_pose.gd res://modeling/elder 01-elements
```

The three arguments are the model, history directory and a fresh step name such as `00-baseline`, `05-core-01-review`, `06-core-01-fix` or `09-detail-04-fix`. Use a `.glb` or `.tscn` with a 3D root, or a `Node3D` pose script that assembles the actual model synchronously in `_ready()`. Persist the pose script. Orient the front toward +Z with +Y up. Rebuild and reimport changed assets before capturing.

The first capture locks the center, orthographic scale and crop in `frame.cfg`. Keep that file. The same three lights follow the camera. Each step produces individual WebP views and an `overview.png` in this order.

| First | Second | Third | Fourth |
| --- | --- | --- | --- |
| Front | Right | Back | Left |
| Front right | Back right | Back left | Front left |
| Top | Bottom | High | Low |

Inspect every full-size view. Check hidden attachments with additional close-ups, cutaways or poses. If the model outgrows the frame, keep the old series. Copy `frame.cfg` into a new series directory, increase `size`, set `margin` to zero and recapture the starting state and subsequent steps with that wider frame. Include in-game views under actual lighting as well.

## Workflow

1. **Describe every single tiny element.** Give its purpose, exact position, shape, size, construction, texture and how light should reflect off it. Think through what lies beneath the surface. Do not merely build the shell or bloat the model with elements.
2. **Describe how the elements combine.** Explain how each part is connected, how it cannot be connected and what actually makes sense. Trace every connection from end to end. What bears the weight? What keeps it in place? Where does it bend, fasten or terminate? For example, show how a strap is secured at both ends and how it passes through its hardware. Mesh contact alone proves nothing about construction. Nothing may float unless airborne. Allow only intentional, explained intersections. Every connection must look good and be absolutely meaningful.
3. **Describe the materials and light maps.** For each material specify its real rigidity, metallic response, roughness, wear, reflections, baked shading and response to moving light. Softness, hardness, stiffness and feel must be clear by looking at it.
4. **Build the core model.** Establish the base, silhouette, proportions, structure and points of contact without additional accessories or decorations.
5. **Validate.** Is this what we asked for? Which rules or descriptions from steps 1–3 does it break? What looks odd, artificial or like kid art? Ask “Why would anybody build it this way?”, “Why is it so perfect?” and “Why does this thing go this awkwardly?” Inspect every element and connection from every side, including the underside and normally hidden areas. There is never a perfect model on the first try. Record concrete findings, however small.
6. **Solve every issue found in step 5.** Correct the underlying construction or material. Rebuild, capture, and check each fix against its description and the previous images. Check for regressions from other angles and in use.
7. **Review the core at least 3 times, and repeat until there’s not a single nitpick.** Each iteration is a complete pass through steps 5–6. Never accept “nothing more to change” as a reason to skip a pass. Inspect the corrected core again before proceeding.
8. **Refine the details.** Build the accessories, fastenings, tiny parts, surface layers and wear. Apply steps 1–3 to any new elements and check how they attach to the core.
9. **Review the refined model at least 3 times, and repeat until there’s not a single nitpick.** Repeat steps 5–6 independently of the core passes. Inspect how the final assembly behaves in the game. If any issue remains, fix it and inspect again.
10. **Verify and save the final model.** Go over every explicit and implicit rule, compare the result with the request and all references, and verify it in context. If you find anything, return to the relevant review loop. Capture the finished model and save a representative image next to the model for easy reference. Keep the full history in the repo.

## Hard rules

- Never use primitive geometric shapes to build finished objects. The model must never look like “a bunch of primitive geometry glued together”. Nothing in the world is perfect. Perfect spheres, lines, rectangles, planes or stems look like kid art. Shape each component around its construction, load, growth and wear.
- Surfaces must look like their real materials. Avoid glossy plastic with a texture. Grass is ground covered with many small stems and leaves across the whole surface. A flat green surface with a few stems fails this test.
- Never take shortcuts. Finishes, surfaces and environments consist of multiple layers of tiny details. Filling the floor with yellow does not make sand. Game instances may reuse a model, but within a single model never copy-paste identical elements. Build distinct, unique ones.
- Always ask “Does my model look like it would look in the real world, or am I taking shortcuts?” Recognizing the subject is only the beginning.
