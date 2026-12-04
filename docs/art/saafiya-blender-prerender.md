# Saafiya — proper pre-rendered 3D sprite pipeline (work in progress)

**Status: merged technical pipeline; optional static idle/game viewer prototype. Full animated sprite replacement and visual approval remain pending.**

## Director's approved reference

The user supplied a 1774×887 transparent four-view Saafiya illustration in the
2 December 2026 conversation. The original file's SHA-256 is:

\`ec7cd50b5596b7001c6de7fc599ff426fbd0d5c94b041d34b73f8b463523fefb\`

The reference is available to the project conversation but is **not yet stored
as raw binary inside this repository**. Do not claim exact visual fidelity
until the model has been compared against the original bytes. The source must
remain unmodified and archived under \`assets/characters/reference/\` once
transferred. It supersedes the previous low-fidelity turnaround as the target.

Must-have silhouette: strong burgundy piled curls, face-framing locks, ochre
eyes and winged liner, dark lips, hoops and crescent choker; black-purple
off-shoulder lace, corset buckles, layered asymmetrical skirt, fishnet
stockings, strapped thigh magazine pouches, and heavy buckled platform boots.
Keep correct left-handed equipment. Do not mirror asymmetrical costume props.

## Astra's established source instructions

The prior HTML engine stores Astra's original, detailed instructions:

- \`cryogenized-spec/Hero-shooter/.agents/skills/hero-3d-character-studio/SKILL.md\`
- \`.../references/mesh-repair.md\`
- \`.../.agents/skills/hero-sprite-bearings/SKILL.md\`
- \`.../docs/art/sprite-bearing-contract.md\`

Treat those as the modelling and QA skill, **not** as executable instructions
for the Godot runtime. Its 32×48 / 40×48 sprite sizes, JS methods and npm
commands are for the older HTML project and **must not** replace this project's
128×128 atlases or Godot test suite. Adapt the facing semantics explicitly.

### Accepted direction semantics

South = front, Southwest = front-quarter toward screen-left, West = screen-left
profile, Northwest = rear-quarter toward screen-left, North = back, Northeast =
rear-quarter toward screen-right, East = screen-right profile, Southeast =
front-quarter toward screen-right.

Grid / test filenames: \`S, SW, W, NW, N, NE, E, SE\`. Screen +Y down.
Godot's present actor rotates a single overhead source; this is **not yet**
equivalent to selecting a genuine per-direction pre-rendered atlas. Preserve
movement-facing and aim-facing as separate concepts when upgrading playback.

## Source and version control

- Source: \`docs/sprite-kit/source/saafiya-sprite-kit.blend\`
- Existing procedural source: \`tools/sprite_kit/\`
- Legacy active painted sprites: \`assets/characters/saafiya_painted_alt/\`
- Active loader: \`scripts/actor.gd\` (\`USE_PAINTED_SAAFIYA := true\`)
- QA script: \`tools/sprite_kit/blender_prerender.py\`
- QA validator: \`tools/sprite_kit/verify_blender_prerender.py\`
- Output: \`art_prototypes/saafiya/blender_source_baseline/\`

The current model is editable but its model continuity is not equivalent to
the submitted illustration. It is a baseline for inspection, not automatically
approved quality. Do not overwrite the existing model, portrait, or active
atlases until the visual gate is reviewed.

## Quality gates before replacing runtime art

1. Inspect source Blender mesh, joints, skin weights, silhouette, materials and
   accessory contacts. A smooth render of disjoint primitive geometry is **not**
   a satisfactory asset.
2. Compare front, both profiles, back and 3/4 to the approved reference.
   Inspect facial anatomy, integrated nose/lips, curls, outfit and boots.
3. Approve the south/front idle pose and one full walk loop **before**
   generating other bearings, consistent with Astra's sprite-bearing skill.
4. Produce complete game atlas families (idle, walk, run, crouch, equipped,
   reload, actions, pickup, reaction and defeat), with stable pivots/scale and
   left-hand placement. Never substitute one turned bitmap for all views.
5. Update \`scripts/actor.gd\` through an **opt-in** new sprite path with
   preserved fallback. Add Godot tests for all scenes, facing selection, poses,
   weapons, inventory and chapter continuity.
6. Capture **real** gameplay screenshots at native view size and compare the
   final art against the approved reference. A script import or CI success
   cannot replace visual art inspection.

## Prototype render (baseline only)

From a Blender 4.3+ installation:

\`\`\`bash
blender -b docs/sprite-kit/source/saafiya-sprite-kit.blend \
  --python tools/sprite_kit/blender_prerender.py -- \
  --out art_prototypes/saafiya/blender_source_baseline --mode qa --samples 8

python3 tools/sprite_kit/verify_blender_prerender.py \
  --input art_prototypes/saafiya/blender_source_baseline --mode qa
\`\`\`

The experimental eight-angle mode, if required for inspection, is:
\`--mode eight-way\`. It renders static direction samples only; it is not a
complete animated gameplay atlas.

**Do not represent this as a finished sprite upgrade.** The current task is to
establish trustworthy 3D input and inspect the real baseline before correcting
its geometry and painting/rigging. Existing gameplay remains unchanged.


## First verified Blender render — 2 December 2026

GitHub Actions [visual gate #46964615029](https://github.com/cryogenized-spec/Pineridge-Crisis-Saafiya-s-Revenge/actions/runs/46964615029) **succeeded**. It loaded the actual .blend model, rendered five PNG views, validated RGBA geometry/frame bounds, and stored a labelled four-view contact sheet:

[Actual four-view 3D render — baseline only](../../art_prototypes/saafiya/blender_source_baseline/QA-fullbody.jpg)

**Art-director fidelity assessment: NOT APPROVED.** Against the user's 1774×887 character illustration, current master geometry has a blocky/flattened face, tubular uniformly sized hair curls, exaggerated cylinder-like sleeves and visually stubby hands. Several surfaces and details read as constructed components rather than one cohesive stylized character. The general outfit arrangement (corset, lace neckline, hoop earrings, fishnet stockings, boots, skirt, crescent pendant) is present; that alone does not mean the likeness is correct.

**Next engineering step:** remodel organic head/face and hair using a smooth, sculptable base mesh (an appropriately licensed premade Blender/MPFB core human mesh is one option), then remodel shoulder/sleeve/hand continuity and transfer/retopologize the costume. Repaint materials. Preserve a revisioned original Blender file. Re-render and compare front/profile/back at the same framing. Do not prematurely activate these baseline frames or generate a full action atlas from a visibly inadequate model.

The technical pipeline is validated; producing a truly approved high-fidelity master character is a **separate, unfinished** asset-production milestone.


## Engine proof of concept (integrated, opt-in)

The Blender pipeline also produces a `512×256` transparent sheet of eight
**actual separate 3D-view** renders, `saafiya-turn-eight.png`, with `128×128`
cells ordered `[S, SW, W, NW, N, NE, E, SE]`.

Preview the unapproved direction set in the existing Godot 2D renderer with
`res://scenes/saafiya_prerender_preview.tscn`. Left/Right cycles directions;
the tool explicitly labels the art as non-final. The test is now also accessible
from the in-game **Before the Storm** character viewer using its
**Show Blender 3D prototype / Show painted sprite** source control.

The separate **3D idle test: ON/OFF** setting in Before the Storm is **OFF by
default**. When enabled, the actual character uses a static eight-bearing
Blender render in neutral standing poses only. Walking, running, crouching,
equipment actions, reactions and defeat still use the legacy painted animation
atlases, so changes in appearance while moving are expected. The choice is
stored with the campaign state and survives Continue. No full animation sprite
set is claimed or activated.

Automated smoke QA:
`godot --headless --path . --script tools/saafiya_prerender_smoke.gd --quit-after 300`.

The actual preview: [eight-direction label sheet](../../art_prototypes/saafiya/blender_eight_way/QA-eight-directions.jpg), and
[raw 128px 4x2 atlas](../../art_prototypes/saafiya/blender_eight_way/saafiya-turn-eight.png).
The visual likeness remains rejected pending sculpt/paint revisions.
