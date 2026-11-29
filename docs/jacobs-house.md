# Jacobs house encounter

The mission begins behind the last house in Upper Pineridge. Talk to Jacobs with **E**, choose a reply, and take the key. At the Mustang’s driver’s door, **E** opens a separate cabin stash. The Gothic stiletto is an optional pickup, described in the inventory as a good-condition R400 knife from the early 2000s. The cabin also contains cigarettes.

Inside the house, hold **Space** when the blue prompt appears and click a sector. **Command** escorts a compliant or sufficiently pressured looter to the pantry. **Intimidate**, **Diplomacy**, and **Bluff** use the visible speech checks. Keep escorted looters in sight and stay nearby. They stop if they lose sight of Saafiya, show a question mark, then may run. Press **E** at the exterior side of the concertina door when they have reached the pantry to close it and turn the key.

The upper floor has four looters. Gunfire downstairs increases pressure and can trigger the alerted scene, which includes the stairwell chair, the wardrobe and its pillowcase, and two looters near the bedroom. Move away from the chair’s landing point or crouch to avoid being knocked back downstairs.

When grabbed, tap the left mouse button to fill the struggle bar. It drains between presses. A second holder increases resistance and can take the equipped pistol if Saafiya loses. A recovered firearm returns to its equipment slot with its remaining ammunition. If Saafiya breaks free while armed, the counter can subdue the first holder. A critically injured looter stays down as the blood pool grows. A close contextual right click can finish them. Nonlethal defeat shows a separate unconscious screen with **R** to restart.

The inventory accepts a knife or flashlight in **Offhand**. Middle click draws or stows it, and right click uses it. Press **H** to holster the firearm. A drawn knife can be used with left click when held alone. With a pistol, the knife stays in the left hand and the pistol remains in the right. The flashlight only projects a directional light cone in this version.

## Balance and future work

Open `balance/jacobs_house.tres` in the Godot Inspector to edit struggle gains and decay, timing, awareness and escort thresholds, pressure gains, provisional speech attributes, offhand spread, and critical blood-loss timing. Defaults are defined in `scripts/jacobs_balance.gd`. The three provisional speech attributes are Presence, Composure, and Guile. Character progression, additional flashlight functions, and story consequences for unconsciousness are future work. The current stiletto render is registered to the existing inventory item and can be swapped when updated art is available.
