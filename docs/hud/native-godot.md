# Saafiya's Revenge HUD

The ornamental overlay fills the expanded viewport. The four corner groups, central chapter text, lower dialogue and control hint use anchors derived from the overlay's 2048×1152 coordinates. The desktop build starts fullscreen. The web build requests fullscreen on the first click or keypress. Leaving browser fullscreen while a mission is active pauses the game.

- Health reads `Encounter.player_hp` and displays RGBA heart sprites. The artwork provides full, half and empty states.
- The minimap draws chapter scenery and obstacles through the transparent compass aperture. The map rotates with Saafiya's heading and the chevron remains stationary.
- The equipment nameplate changes with `Encounter.slot`. The fitted seven-segment readout uses the current rounds, reserve magazines and reload clock.
- The quick selector mirrors the inventory's four clockwise slots. Its numbered buttons and keys 1–4 equip the assigned, unlocked weapon.
- Upper Pineridge, the Barricaded House and the Mall Approach share the same story text regions. Inventory remains a separate modal overlay.

See the graphics refinement notes for the gameplay captures and source renderers. [Graphics and animation refinement](../graphics-refinement.md)
