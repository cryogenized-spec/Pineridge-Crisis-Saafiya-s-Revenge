# Behind Locked Gates — Stefan household

Optional Upper Pineridge encounter at SOUTH_LOTS[2], across and slightly west of Jacobs. The front gate remains locked, the existing yard dog is motionless, and a distressed voice at the rear fence provides the blue Space interaction.

## Current prototype
- Uses the existing portrait-dialogue interface and keyboard replies with an exploration-only two-floor domestic blockout, ordinary navigation, collision with furniture and boundaries, and separate rescue objectives.
- Provisional SVG room cards and glass debris are in `assets/ui/stefan_house/`. They are not final OVA artwork.
- The meal scene now always uses a full-screen presentation, with a 1.4-second illustration fade and recovery summary. If `assets/ui/stefan_house/a_moment_in_the_sun.png` exists, the original is selected automatically; otherwise `meal_fallback.svg` is used.
- The blonde daughter establishes contact; Ivan, Frida, Stefan and the injured brother have separate narrative roles. All five use the painted game sprites and dialogue portraits. The injured brother switches from a lying pose to seated recovery after assistance.
- Discovery starts two provisional named events (180 and 240 seconds) on the shared mission clock. Late assistance changes the recorded outcome; successful assistance cancels the corresponding event. No visible countdown.
- Ivan's existing report displays a recollection assembled from Bones' painted portrait and the three household looter sprites. Bones can be reported or remain unaccounted for; his state is retained for later chapters.
- Ivan trust and CPF morale are recorded independently in the scene-tree root optional-outcome dictionary. The next chapter displays a civilian narrative update based on the recorded resolution. The broader encounter-balancing consumer is not implemented.
- A successful rescue unlocks an optional shared meal: one-time health and exertion restoration, XP and a recorded 30-minute narrative time cost. The global campaign clock does not yet consume that time.
- Leaving the district records an ignored or abandoned outcome. Starting a fresh run clears these records.

## Narrative continuity
Stefan is a former police veteran (exact service history not finalized) and CPF participant. His family's ordeal is connected to the criminal network exploiting the wider unrest. Ivan is the mobile son; the injured brother is a separate character. The mother is absent. The two daughters are the blonde contact and Frida. Bones is recognizable by his pink shirt and disturbing laugh; his unresolved fate can support a later mall appearance. A successful conclusion is a sunlit shared family lunch, "A Moment in the Sun."

## Follow-up
The branch has walkable floors, collidable partitions, contextual civilian dialogue, event state changes, a meal cinematic and initial downstream continuity. It is not the complete intended encounter. Final interior art, bespoke animated NPC assets, the separate antagonist encounter, original cinematic lunch artwork and audio, later character reappearance, broader faction consequences, campaign clock integration, and final balance remain pending. Reuse the established game systems rather than treating this document as a new combat system.

## Approved architectural concept — MagicPath study 01
The user approved the room zoning in MagicPath project 477913178622267392. Ground floor: entrance and circulation, living room, dining room (six-seat table), kitchen, guest bathroom. Upper floor: main bedroom, daughters' rooms, sons' rooms, landing, family bathroom. Preserve the existing carport, established garden and suburban facade. Use cream plaster, timber furniture, warm daylight, patterned textiles and family photographs. Exact dimensions, individual bedroom subdivisions and detailed geometry were not finalized in the approved study.

Room concept artwork: `dining.svg`, `kitchen.svg`, `bedroom.svg`, `bathroom.svg`, plus existing `downstairs.svg` and `upstairs.svg`. The dining artwork is used in the invitation; the full-screen provisional meal illustration is separate. These are stylized SVG concept assets rather than finished OVA backgrounds. The separate walkable room-zoning blockout uses provisional vector furnishings. AutoCook is deferred.

## Family asset replacement

The ten provisional SVGs live in `assets/characters/stefan_household/fallback/`. Final PNG portraits are loaded from `portraits/` using the names in `PORTRAITS` in `scripts/stefan_rescue.gd`. Directional world PNGs are loaded from `world/` using the name prefixes in `WORLD_PREFIXES` and the suffix `_idle_front`, `_idle_back`, `_idle_left`, or `_idle_right`. Missing individual directions retain their SVG fallback. Final animated atlases require an integration pass; this loader does not automatically interpret atlas layouts.

`intruder_recollection.png` combines `bones_portrait_smug.png` with his front-facing world sprite and the revolver, knife and axe looters' ready poses from the Stefan household art pack. The source sprites are available in the same asset folders for the planned antagonist encounter.

## Verification

The dedicated CI step checks `tools/stefan_rescue_smoke.gd` for discovery, family interaction, actual texture loading, physical floor transitions, cinematic selection, reward idempotence, saved state and next-chapter continuity. `tools/stefan_rescue_outcomes_smoke.gd` separately covers ignored, abandoned and delayed-care outcomes. The workflow archives both test logs.
