# Behind Locked Gates — Stefan household

Optional Upper Pineridge encounter at SOUTH_LOTS[2], across and slightly west of Jacobs. The front gate remains locked, the existing yard dog is motionless, and a distressed voice at the rear fence provides the blue Space interaction.

## Current prototype
- Uses the existing portrait-dialogue interface and keyboard replies with an exploration-only two-floor domestic blockout, ordinary navigation, collision with furniture and boundaries, and separate rescue objectives.
- Provisional SVG room cards and glass debris are in `assets/ui/stefan_house/`. They are not final OVA artwork.
- The meal scene fades in over 1.4 seconds if `assets/ui/stefan_house/a_moment_in_the_sun.png` exists; until the original artwork is committed, it displays the text fallback.
- The blonde daughter establishes contact; Ivan, Frida, Stefan and the injured brother have separate narrative roles.
- Discovery starts two provisional named events (180 and 240 seconds) on the shared mission clock. Late assistance changes the recorded outcome; successful assistance cancels the corresponding event. No visible countdown.
- Bones is a named antagonist in the dialogue and can be reported or remain unaccounted for; his state is retained for later chapters.
- Ivan trust and CPF morale are recorded independently in the scene-tree root optional-outcome dictionary. These values are not yet consumed by later encounter balancing.
- A successful rescue unlocks an optional shared meal: one-time health and exertion restoration, XP and a recorded 30-minute narrative time cost. The global campaign clock does not yet consume that time.
- Leaving the district records an ignored or abandoned outcome. Starting a fresh run clears these records.

## Narrative continuity
Stefan is a former police veteran (exact service history not finalized) and CPF participant. His family's ordeal is connected to the criminal network exploiting the wider unrest. Ivan is the mobile son; the injured brother is a separate character. The mother is absent. The two daughters are the blonde contact and Frida. Bones is recognizable by his pink shirt and disturbing laugh; his unresolved fate can support a later mall appearance. A successful conclusion is a sunlit shared family lunch, "A Moment in the Sun."

## Follow-up
This branch is a dialogue-driven first pass, not a finished two-floor playable house. Final walkable interior art and partitions, bespoke NPC art and animation, complete encounter scripting, uploading the original cinematic lunch artwork and audio, later NPC reappearance, persistent faction consequences, campaign clock, and final numerical balance remain pending. Reuse the established game systems rather than treating this document as a new combat system.

## Approved architectural concept — MagicPath study 01
The user approved the room zoning in MagicPath project 477913178622267392. Ground floor: entrance and circulation, living room, dining room (six-seat table), kitchen, guest bathroom. Upper floor: main bedroom, daughters' rooms, sons' rooms, landing, family bathroom. Preserve the existing carport, established garden and suburban facade. Use cream plaster, timber furniture, warm daylight, patterned textiles and family photographs. Exact dimensions, individual bedroom subdivisions and detailed geometry were not finalized in the approved study.

Room concept artwork: `dining.svg`, `kitchen.svg`, `bedroom.svg`, `bathroom.svg`, plus existing `downstairs.svg` and `upstairs.svg`. The dining artwork is used in the invitation and meal fallback; other room illustrations are available for future presentation. These are stylized SVG concept assets rather than finished OVA backgrounds. The separate walkable room-zoning blockout uses provisional vector furnishings. AutoCook is deferred.
