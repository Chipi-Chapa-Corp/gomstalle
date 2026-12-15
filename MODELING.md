# Modeling

Use this workflow for every model, rework and placement. **You must actually look at the model.** Open the images with a vision tool that shows you their pixels. The lead agent personally inspects every part, instance and connection, even when someone else made or reviewed it. Each reviewer must do the same for their assignment.

Rendering an image, reading its filename, examining source, running a test, reading a report or seeing a thumbnail does not count as looking. Tools may expose a problem, produce views or measure a gap. They cannot accept artwork. If you cannot see a detail clearly, it remains **unseen**. Obtain a better view before continuing. If you cannot inspect it, report the exact limitation and leave it open.

## Independent visual review

Use fresh subagents without the builder's conversation for independent reviews. Give each a small, explicit area, paths to the actual views and access to additional angles. Withhold the design explanation, previous verdicts, defect list, test results and suggestive filenames until the first observations are recorded. For a blind read send this section alone, excluding the worked examples below.

> Open each assigned image yourself. Start with what you see. Work edge to edge, including the spaces between parts. List every distinct feature, trace every visible contour to both ends, and describe how the assembly appears to work. Point out anything you can't account for. Look for defects even when the object is recognizable.
>
> Step back and judge the combined form even if every component could be attached correctly. Which shapes look inflated, generic, repetitive or cut from the same profile? What would you flatten, merge, reshape or remove? Explain what a simpler version would lose or improve. Naming every layer is insufficient.
>
> For each finding give the image, precise location, visible evidence, consequence and the view needed to settle any uncertainty. Separate observation from inference. If something disappears behind a surface, say where you lose it. Never invent the hidden continuation. Inspect beyond the first problem. Return your observations before reading the intended design.

Assign separate reviewers for **construction** (support, attachment, interference, movement) and **art** (identity, silhouette, material, repetition, unnecessary forms). Both can flag anything. After their blind read, give them the references and specification to find omissions and deviations. Require another look at corrected images. Give a fresh final reviewer the assembled model to find omissions across assignments. A reviewer who cannot see the evidence must say so.

The lead opens every cited view and resolves disagreements by exposing the disputed area from another angle, in section or in motion. Preserve dissent until the evidence settles it. No voting, self-approval or automatic acceptance after a fixed number of passes. If independent review is unavailable, continue the lead inspection and leave independent review outstanding.

## Work in this order

### 1. Preserve the starting point and establish identity

Follow [the history rules](#keep-the-evidence-in-the-repo) before editing. Open the references, baseline views, latest state and every piece of user feedback. For a rework, continue from the current asset. Distinguish the original design from later changes. Write down what makes this particular subject recognizable, what may change and what must survive. Include proportions, silhouette, expression, clothing, materials and characteristic asymmetries. Label references by purpose. A sibling character used for scale or quality is never a substitute design.

Reproduce reported defects in the current model from the user's angles. Give each its own open finding. If a previous review missed one, invalidate its approval and look for the same failure everywhere else. Preserve the old evidence.

### 2. Design the whole assembly in writing

Before building, describe the subject's origin, use, environment, scale and visual language. Work from the whole down to a tree of assemblies, individual parts and their smallest meaningful features. Include hidden construction, repeated instances, both sides, ends, holes and spaces needed for movement. Give each a stable, readable ID. A mesh, material or bone is not an inventory.

Keep two linked lists in the step's notes. Start every entry unseen.

| Entry | Establish before building |
| --- | --- |
| Part or feature | Why it belongs, what removing it loses, its reference, dimensions, position, profile, changing thickness and how it was made, worn or grown. Explain decorative choices as precisely as functional ones. |
| Connection or clearance | Which regions meet, how each end is retained, what carries the load, assembly order, motion, intended gaps and what must never intersect. Specify where any deliberate embedding starts and stops and why. |

Describe how each material bends, compresses, frays, fractures or holds a shape. Plan surface layers, grain, texture scale, roughness, metallic response, wear, light maps, baked shading and moving highlights. Tie these to actual forces, growth or use.

Walk through assembling, using and taking apart the object where applicable. Trace each continuous path from end to end. For example, draw the route of a belt through its hardware and explain exactly what stops it slipping. Ask what would fall off, jam, cut through or have no reason to exist. Plan a view or demonstration that could reveal each failure.

Have independent subagents challenge the written design before geometry. One reconstructs the assembly and material behavior. Another compares it with the original identity and argues for removing or simplifying each questionable detail. Resolve their objections, reconcile missing parts and connections, and revise the design. Use different fresh reviewers for the subsequent blind visual read.

### 3. Establish proportions, then work one item at a time

Establish the whole silhouette and the space each assembly needs. On a rework use the current model for this, retaining satisfactory work. Compare against the references from matching views and at game scale before investing in detail. Mark all temporary shapes unfinished. Build the supporting structure first, then dependent layers and accessories. For placement, include the surroundings, scale, support, sight lines and player interactions.

Take the smallest item that can be inspected meaningfully. Build mating parts together where necessary to demonstrate the connection. Keep a separate decision for each part, each instance and each relationship. **Finish the loop below before starting an unrelated item.** A strap cannot pass while one end is unresolved. A row of teeth cannot pass on the evidence of one tooth.

### 4. Repeat for every item and connection

1. **Build and expose it.** Rebuild, reimport and capture the actual result. Save the isolated part, its installed position with neighbors and a wider context view. Show bare geometry, finished surfaces, reverse side, underside and grazing angles. Expose hidden layers with cutaways, separated views or temporary visibility changes. Always return to the intact assembly to check the fit.
2. **Look first.** Open the images yourself before reading test output or other reviews. Follow the [visual inspection procedure](#visual-inspection-procedure). Write down what you see while each view is open. Have the two [independent reviewers](#independent-visual-review) inspect the same revision separately.
3. **Reconcile in both directions.** Compare the observed inventory with the design. Find every planned item in the images and account for every visible feature, including stray slivers and negative spaces. Check the source and exported instance list for hidden or merged parts you missed. Add unplanned neighbors and contacts to the review. An unexplained shape or a missing connection is a finding, even if it looks neat.
4. **Challenge the result.** Apply every question below. Inspect the part in use. Run relevant measurements and tests after the visual read. Check potential neighbors across the motion range, including unexpected pairs outside the design. Distinguish sampled poses from continuous coverage. Investigate disagreements between measurements and appearance. Clear measurements cannot excuse a visually broken result.
5. **Correct and look again.** Fix the underlying construction or remove the unjustified feature. Update the design when it was wrong. Rebuild and reopen the same failing view beside its replacement, then inspect other angles, neighboring surfaces and motion for regressions. Reopen every affected approval, including earlier steps, after changes to shape, fit, pose, material, lighting or export. Repeat the loop until each finding is visibly resolved and independently rechecked.

### Visual inspection procedure

Start with the full silhouette. Open each full-size view, then scan it systematically in overlapping regions at native detail. Follow contours across region boundaries. Inspect the gaps as carefully as the objects. Look from both directions along every seam, edge, binding and layer. Trace both ends of each strand, strap and fastener, including the portions behind other geometry.

For each entry, name the images in which you can actually distinguish its shape, boundaries and contacts. Check off the visible regions as you inspect them. If an edge is too small, obscured, foreshortened or lost in shadow, move the camera, change the light, hide the occluder or render a section. Enlarging a blurry overview adds no evidence. Inspect the new pixels yourself. Keep looking after finding the first defect.

| Challenge | What to look for |
| --- | --- |
| Does it work? | Trace load, support, tension, pivots, closures and routes. Show how a fastening holds and releases. Look for severed loops, buried ends, unsupported weight, missing anchors and joints that could never move. |
| Does it fit? | Check every neighbor, including parts on the same bone, self-contact and objects inside other objects. Distinguish separation, support, attachment, embedding, wrapping, articulation and organic growth. Look for daylight, penetration, coincident surfaces, disappearing edges, abrupt transitions and impossible layering. Verify deliberate overlaps locally from both sides. |
| Does it belong? | Identify each visible mark and protrusion. Compare with the feature hidden. Remove anything whose absence improves the design. Reject after-the-fact stories for arbitrary details. |
| Does the shape earn its complexity? | Compare wireframe, untextured and finished views. Compare with a simpler version at game scale and close up. Reject generic inflated tubes, perfect blocks, uniform bevels, radial clumps, repeated spikes and geometry that contributes nothing to silhouette, shading, function or deformation. Random jitter cannot rescue a repeated shape. |
| Does the material read? | Look at thickness, cut edges, folds, crushed areas, grain direction and wear under changing light. Check whether a supposedly soft strap conforms under tension and whether a hard plate keeps its shape. Look for patterns that run across unrelated materials. |
| Does it still work in play? | Watch the actual game instance through the relevant actions and transitions. Pause around closest approaches and inspect neighboring frames, extreme poses, load states and player views under actual lighting. Check what happens between sampled poses. Follow [ANIMATION.md](ANIMATION.md) when animating. |

Whenever form or necessity is in question, render a simpler alternative. For optional details also show the object without them. Match the camera and lighting, vary presentation order and withhold the preferred answer. The lead and art reviewer must each look at the alternatives alongside the references and identify what visibly improves or gets worse. Keep the simpler version when the extra complexity adds nothing.

### 5. Inspect the integrated model from scratch

At the end of the core build and again after dressing or placement, start a fresh visual inventory without consulting earlier verdicts. Sweep the entire model, including boundaries between assignments. Compare all sides with the original references and the starting state. Check silhouette and character at game distance, close-up craft, actual gameplay and the full range of relevant interactions. Have the independent auditor do the same before revealing the inventory. Reconcile both lists against the design, source, export and each other.

Return every discrepancy to the individual loop. Repeat integration after corrections. Completion requires every entry and relationship seen and accepted on the current result, every user example revisited, no unresolved objections and no unexplored areas. Save the final captures in the history and a representative preview next to the model. Report exactly what was inspected and disclose limits. Never describe a partial inspection as final.

## What counts as evidence

Keep the current work list at the top of each iteration's `notes.txt`. Carry forward unresolved IDs and the next view needed so another session can resume. Link unchanged entries to their last inspected revision. Use one short record per part and connection, including when it passes.

| Record | Required evidence |
| --- | --- |
| ID and revision | Part or relationship, affected neighbors, source and capture step. |
| Lead's visual read | Named image, region or crop coordinates, pose, what you see there and what you still cannot see. Record the distinguishing visual fact even for a pass. |
| Independent reads | Preserve each reviewer's first observations separately, then the comparison with the design. Keep all objections. |
| Decision | **Unseen** if coverage is missing, **open** if defective or disputed, **accepted** only after direct inspection and independent agreement. Link before and after views and identify the visible change that closed each finding. |

For example, consider [Crag's tooth binding](modeling/crag/references/inspection/08.png). In [front.webp](modeling/crag/20-final/front.webp), crop `580x420+1305+1220`, a short brown strip ends bluntly on the pale face of each of the three teeth on the viewer's right. I can follow the two longer runs across the teeth but cannot trace the shorter ends back around them. Show the reverse and underside of each wrap. Check all three on the other side too. A note saying “six tied teeth” would miss this.

### Test the review itself

Every escaped defect becomes a permanent visual example. Save its original image, the wider context, and eventually the corrected view at the same angle. When one instance fails, reopen every instance made the same way, including mirrored or partly hidden ones.

When introducing or changing a review method, give fresh reviewers unlabeled examples mixed with known-good views. Include both whole views where they must discover the trouble spot and close-ups where they must explain it. Compare their findings with the recorded failures only afterwards. Record missed defects and false alarms separately. If no good examples exist yet, state that false alarms remain untested. Improve the views or instructions and repeat with fresh eyes. For a numerical check, also introduce a known failure in a disposable copy and confirm the check detects that specific failure.

Use the [Crag inspection set](modeling/crag/references/inspection) and the [original full views](modeling/crag/20-final) to practice finding failures. Keep the [review key](modeling/crag/references/sources.txt) out of the blind assignment. These are rejected examples. A plausible description, a count of images opened or a passing test cannot close any of them.

## Keep the evidence in the repo

Use `modeling/<model>/` for the whole history. Give each step and each iteration its own numbered directory. Never overwrite an earlier result.

- **Save every reference** in `references/` as soon as you receive, create or use it. Keep the original files, crops, sketches and annotated feedback. Record the source, URL where applicable, and what each reference establishes in `references/sources.txt`. A link, chat attachment or temporary file alone is insufficient.
- **Before touching an existing model**, check whether its initial state is already preserved. If missing, save the original model, its editable source, materials, textures, rig, current preview and baseline captures. A committed, reproducible state can be preserved by recording its full Git revision, paths and build command alongside the captures. Copy any uncommitted inputs into the repository. When revisiting a model, keep that original and record the actual starting state of this rework too.
- **Keep every iteration reproducible.** Save the descriptions, observations, decisions, pose, capture settings and changes in that step’s `notes.txt` alongside the images. Preserve the exact model and sources with a scoped local Git commit or a snapshot in that directory. During text-only work, reference the unchanged baseline and save the descriptions and reference material.
- **Capture what changed.** Use the full series below for the baseline, silhouette, core, dressed model, placement, final review and any change affecting the whole. During an individual item loop capture the item, its connections and its context at every revision. Save matching close-ups of every correction. Reuse an earlier view only for unchanged geometry under identical conditions. If unsure what changed, capture the full series.
- **Show the user the result at each step before moving on.** Include the actual close-ups you inspected, point out each finding in a named view and show the same angle after repair. Include the overview for full captures and link the full views and notes. Do this for every iteration, including the final inspection. Do not batch the history into a final report.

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

## Hard rules

- Never build finished objects from geometric primitives. Shape each component around its construction, load, growth and wear.
- Build the layers and fine structure that give each material its real appearance. Game instances may reuse a model. Never copy identical elements within one model.
- Nothing may float unless airborne. Allow only intentional, explained intersections. Mesh contact alone proves nothing about construction.
- Judge the geometry that exists. Never assume a missing part or infer more than a check proves. Any failed or unverified entry blocks approval.
