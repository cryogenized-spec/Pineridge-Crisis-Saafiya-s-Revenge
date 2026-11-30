# Behind Locked Gates — phased delivery plan

Status: approved MagicPath room zoning, existing first-pass dialogue prototype. This document is the chronological mission specification and implementation checklist. It does not claim the later phases are implemented.

## Phase 0 — establish baseline (complete for prior commit)
- Existing property SOUTH_LOTS[2], carport, yard dog state, locked-front discovery, rear distress bubble, dialogue navigation, family outcomes, optional meal recovery, and root-metadata outcome record.
- Godot validation passed for commit 385f6f622a0587173916d6a8580dafec521c16db (run 46319428058). Changes after that commit require fresh validation.
- Approved MagicPath project 477913178622267392 defines the room inventory, not precise room geometry.
- Existing interfaces: house_action_wheel.gd (blue contextual hint, four action sectors); character_feedback.gd (question/exclamation indicators, captions); house_dialogue.gd (portrait dialogue); house_struggle.gd (arcade input meter); jacobs_house.gd (existing house transition, collision and generic NPC systems); chapter_state.gd (chapter data).

## Phase 1 — street discovery and contact
Player sequence: approach property, notice deceased dog and debris, investigate locked gate, hear distressed voice, discover rear interaction, speak with blonde daughter. Accept, decline, or revisit the conversation. Ivan is a separate mobile son, not the injured brother.
- Reuse the blue contextual hint and existing target arc; no second interaction UI. Preserve normal street controls and Jacobs.
- Current prototype has the speech bubble and dialogue; shared marker/hint refactor is committed, pending CI.
- Remaining: actual visible daughter sprite, animation, portrait, permission-dependent gate/door state, rear voice localized to the fictional scene, dialogue choices and persistence.
- Verify: ordinary passers-by are unaffected; marker appears only when available, disappears when leaving range or opening a modal, and does not interfere with Jacobs. Leaving and returning does not reset trust or duplicate events.

## Phase 2 — walkable domestic environment and event clock
Player sequence: family grants entry, explore a modest two-storey home and transition between floors.
- Implement approved domestic room groups, existing house transition convention, furniture art, ordinary navigation, collision and exits. Keep architectural geometry independent of antagonist behavior.
- Replace dialogue-only floor selection with physical navigation. Distinguish property access from interior floor state.
- Add one authoritative simulation clock with named events and per-event state. World simulation continues while the player is elsewhere in the active chapter; real pause/loading stops simulation. Use existing modal conventions and explicitly test dialogue behavior. Never advance the clock twice via a floor transition.
- Timed event consequences update the actual simulated object state and presentation, not just a line of dialogue. Door state, visual appearance and collision agree; completed or canceled events do not fire later. Provide deterministic test hooks.
- Current 180s and 240s values are prototype placeholders, not approved balance. No visible countdown; use narrative and audiovisual feedback.
- Verify: transitions preserve player inventory/health, do not duplicate entities, and remain valid after returning to the street. Door/object state changes are visible and consistent across floors.

## Phase 3 — upper-floor family emergency
Player sequence: encounter unfolding disturbance, find Frida and the injured brother, use existing interaction mechanics to pursue a resolution. The family emergency can advance without the player.
- Integrate generic arcade NPC states and the existing action-wheel/feedback APIs, rather than building a separate combat system. Frida's room event, the brother's medical condition, and remaining household threats are independent fictional state variables.
- A pending scripted door event may be canceled if the associated NPC event is resolved; if it expires, update the door's art and collision and transition the affected story state. Avoid equating expiry with an automatic death; provide an explicitly tested subsequent story state.
- Use existing medkit/resource rules where applicable; the brother's timely assistance changes his outcome. Late help, interrupted intervention, withdrawal and partial rescue must have distinct outcomes.
- Verify: interrupted and expired events, off-floor advancement, late assistance, no duplicate transitions, accessible input and no forced single resolution.

## Phase 4 — Bones and Ivan
Player sequence: learn about the missing pink-shirted antagonist; resolve his storyline through existing arcade encounter systems or discover that he has escaped; reconnect with Ivan.
- Bones is a persistent named NPC, not a respawned duplicate. Keep his recognizable appearance, dialogue and laugh. Track resolved/unresolved/escaped outcomes separately from family survival.
- Reuse existing struggle meter and presentation. A proposed timed-input alternative is optional and requires separate balancing and accessibility review; no real-world technique simulation.
- Ivan's dialogue and trust depend on what actually happened and on the family's condition. Distinguish his individual response from the general community outcome.
- Verify: all outcome branches, no duplicate boss or rewards, future chapter receives the correct abstract state.

## Phase 5 — Stefan and family aftermath
Player sequence: find Stefan, account for family members, conclude rescue, accept or decline the shared lunch.
- Stefan is an older former police veteran and CPF participant; precise service history remains provisional. Mother absent; two daughters and two sons. Ivan mobile, other brother injured.
- Record individual family fates and relationship changes; outcomes follow simulated events, not a single success Boolean. Do not require the ideal outcome to finish the mission.
- Ideal outcome unlocks A Moment in the Sun: original crescent-pendant family illustration, fade, ambient audio, one-time health and exertion recovery. No passive health regeneration.
- Existing reward is three hearts, exertion zero, 20 XP, 30 minutes narrative cost; numbers are provisional. Current original PNG still needs transfer.
- Verify: accept/decline, partial outcome, cutscene fallback, modal controls, one-time reward, interrupted scene and restart.

## Phase 6 — campaign integration and regression
- Carry household results, Ivan trust, CPF confidence and Bones' outcome through existing campaign persistence. Connect to abstract faction/community difficulty and later mall narrative, not a temporary wanted-star reset.
- Ignoring the mission and abandoning after discovery are different outcomes. The wider story remains coherent without a perfect rescue.
- Validate fresh run, continue/retry, chapter transition, other optional mission, outcome serialization and downstream effects.
- Each phase is a separate reviewable change set, with smoke tests and Godot CI. Mark implemented only after code exists; mark verified only after passing evidence. Do not merge over concurrent changes or claim art integration without actual file bytes.

## Open balancing decisions
- When the incident starts: discovery currently starts the clock; consider whether a chapter-level clock is needed for unseen events.
- Whether ordinary dialogue pauses or advances the simulation; use a consistent rule and clear feedback.
- Exact time budgets, intermediate consequences, medical costs, art dimensions and cutscene duration.
- Phase order follows player experience; foundational clock and physical environment are built before dependent narrative events.
