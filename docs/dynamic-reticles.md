# Dynamic weapon reticles

The campaign uses Godot. The reticle follows the pointer in viewport coordinates while the game converts that same pointer to the world coordinates used to aim. The equipped weapon determines the shape and tuning. Its four independently positioned arms expand and recover continuously.

## Implementation

| Files | Changes |
| --- | --- |
| `scripts/weapon_accuracy.gd` | Defines family mappings and per-weapon resting spread, movement, shot buildup, and recovery. Uses Dexterity and crouching and accepts a normalized fatigue input. |
| `scripts/weapon_reticle.gd` | Draws the directional components and each family's decorative details. Shows the reload and unavailable symbols when the encounter reports those states. Restores the operating-system cursor for menus and clickable controls. |
| `scripts/encounter.gd`, `scripts/upper_ridge.gd`, `scripts/house_one.gd`, `scripts/main.gd` | Share one spread value between shots and the reticle. Prevent world interactions while reloading, preserve existing equipment cancellations, and return cursor control to modal interfaces. |
| `assets/ui/reticles/`, `tools/render_reticle_parts.py` | Store the transparent PNG arms and state symbols and the script that renders them. |
| `tools/reticle_preview.tscn`, `tools/reticle_preview.gd` | Preview all four shapes and vary movement, Dexterity, fatigue, crouching, and firing. The controls affect only the preview. |
| `tools/reticle_smoke.gd`, `.github/workflows/godot.yml` | Check spread, recovery, cursor states, firing restrictions, and the return of interactions after reload. |

## Preview and validation

Open `tools/reticle_preview.tscn` in Godot and run the scene. Move the pointer off the controls to see the active reticle. Click in the preview area to build up spread.

The reticle smoke test covers all four families, resting accuracy, movement, repeated firing, recovery at different time steps, and fatigue. It checks an actual Jacobs House interaction before and after reload and tests both holstering and offhand reload cancellation. The existing campaign, sprite, encounter, and HUD smoke tests cover the surrounding gameplay. The browser check verifies pointer alignment and restoration of the system cursor in inventory.

## Tuning and limits

- The current weapon coefficients are starting balance values in `weapon_accuracy.gd`. The graphically bounded maximum gap in `weapon_reticle.gd` keeps severe penalties legible. Dexterity is already part of the character sheet.
- The campaign has no stamina meter or weapon familiarity stat. Fatigue defaults to zero and can be exercised in the preview. Existing offhand and pepper-spray modifiers feed the live spread directly.
- Beretta, CZ, and AKM reticles are used in the campaign. The revolver and shotgun shapes are available in the preview and mapped to the existing weapon catalogue IDs.
- The original reference sheet was displayed in chat and its image file was unavailable in the workspace. The shipped PNGs were redrawn from that visual reference. The rendering script preserves their source geometry and palette.
