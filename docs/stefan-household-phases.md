# Behind Locked Gates — phased delivery plan

Status: approved MagicPath zoning, walkable domestic blockout, civilian interaction flow, independent care outcomes, full-screen provisional meal presentation and initial downstream narrative consumer. This document is the chronological mission specification and implementation checklist. It does not claim the later phases are implemented.

## Phase 0 — establish baseline (complete for prior commit)
- Existing property SOUTH_LOTS[2], carport, yard dog state, locked-front discovery, rear distress bubble, dialogue navigation, family outcomes, optional meal recovery, and root-metadata outcome record.
- Godot validation and Linux export passed for commit b1c736d5d919abc2c9069a5093207f384beb7896 (run 46810266909), including final-PNG override hooks, provisional family art, meal presentation and actual next-chapter continuity. The separate alternative-outcomes smoke test was added subsequently.
- Approved MagicPath project 477913178622267392 defines the room inventory, not precise room geometry.
- Existing interfaces: house_action_wheel.gd (blue contextual hint, four action sectors); character_feedback.gd (question/exclamation indicators, captions); house_dialogue.gd (portrait dialogue); house_struggle.gd (arcade input meter); jacobs_house.gd (existing house transition, collision and generic NPC systems); chapter_state.gd (chapter data).

## Phase 1 — street discovery and contact
Player sequence: approach property, notice deceased dog and debris, investigate locked gate, hear distressed voice, discover rear interaction, speak with blonde daughter. Accept, decline, or revisit the conversation. Ivan is a separate mobile son, not the injured brother.
- Reuse the blue contextual hint and existing target arc; no second interaction UI. Preserve normal street controls and Jacobs.
- Current implementation has the speech bubble, shared marker/hint, provisional authored civilian sprite and portrait with existing alert feedback, separate daughter trust, revisit behavior, and permission-dependent opening of the existing front gate.
- Remaining: final daughter sprite and animation, final authored portrait (provisional SVG and final PNG override path are wired), and localized voice recording. Rear conversation grants permission to use the existing front gate; no new rear gate geometry was added. Physical house entry is now wired to the Phase 2 blockout. Trust, access and mission-clock state are included in the household outcome snapshot restored through the existing title-return flow.
- Verify: ordinary passers-by are unaffected; marker appears only when available, disappears when leaving range or opening a modal, and does not interfere with Jacobs. Leaving and returning does not reset trust or duplicate events.

## Phase 2 — walkable domestic environment and event clock
Player sequence: family grants entry, explore a modest two-storey home and transition between floors.
- Implemented an exploration-only blockout (`scripts/stefan_interior.gd`) with the approved room groups, provisional vector furnishings, outer bounds and furniture collision, existing shared player/camera, ground-floor entry/exit and stairs between both floors. Provisional collidable wall partitions and a scripted room prop have been added. Final OVA backgrounds and bespoke character artwork are still pending.
- Physical floor navigation now replaces the dialogue-only floor switches. Access permission and physical interior state are separate. Family interactions now require approaching the appropriate in-world civilian; placeholder art remains.
- Clock foundation implemented in `scripts/mission_event_clock.gd`: named, one-shot, cancellable events, snapshot/restore API and a single advance source. The rescue uses existing provisional status deadlines. Simulation advances elsewhere in the active chapter after discovery; modal dialogue, inventory and action wheel pause it, as does real pause. Floor selection no longer injects extra time. The walkable room-zoning blockout and a first scripted visual/collision state binding are implemented; detailed interior art remains outstanding.
- Timed event consequences update the actual simulated object state and presentation, not just a line of dialogue. Door state, visual appearance and collision agree; completed or canceled events do not fire later. Provide deterministic test hooks.
- Current 180s and 240s values are prototype placeholders, not approved balance. No visible countdown; use narrative and audiovisual feedback.
- Verify: transitions preserve player inventory/health, do not duplicate entities, and remain valid after returning to the street. Door/object state changes are visible and consistent across floors.

## Phase 3 — upper-floor family emergency
Player sequence: encounter unfolding disturbance, find Frida and the injured brother, use existing interaction mechanics to pursue a resolution. The family emergency can advance without the player.
- Integrate generic arcade NPC states and the existing action-wheel/feedback APIs, rather than building a separate combat system. Frida's room event, the brother's medical condition, and remaining household threats are independent fictional state variables.
- The provisional illustrated civilian cast appears on the appropriate floors, with contextual dialogue, independent aid outcomes and temporary state feedback. No additional antagonist simulation is implemented in this pass.
- A pending scripted door event may be canceled if the associated NPC event is resolved; if it expires, update the door's art and collision and transition the affected story state. Avoid equating expiry with an automatic death; provide a subsequent story state. The initial scripted room prop now changes its visible state and collision when its associated event expires, or opens through resident dialogue. The main automated rescue flow has passed. A separate smoke test now exercises delayed care and partial completion, including the active clock while the player is away.
- Use existing medkit/resource rules where applicable; the brother's timely assistance changes his outcome. Late help, interrupted intervention, withdrawal and partial rescue must have distinct outcomes.
- Verify: interrupted and expired events, off-floor advancement, late assistance, no duplicate transitions, accessible input and no forced single resolution.

## Phase 4 — Bones and Ivan
Player sequence: learn about the missing pink-shirted antagonist; resolve his storyline through existing arcade encounter systems or discover that he has escaped; reconnect with Ivan.
- Current narrative implementation: Ivan can report Bones or leave his fate unaccounted for. These are distinct from family survival; the unaccounted choice no longer incorrectly asserts an escape. The standalone antagonist encounter, dedicated character art and later reappearance are not implemented.
- Reuse existing struggle meter and presentation. A proposed timed-input alternative is optional and requires separate balancing and accessibility review; no real-world technique simulation.
- Ivan's dialogue and trust depend on what actually happened and on the family's condition. Distinguish his individual response from the general community outcome.
- Verify: all outcome branches, no duplicate boss or rewards, future chapter receives the correct abstract state.

## Phase 5 — Stefan and family aftermath
Player sequence: find Stefan, account for family members, conclude rescue, accept or decline the shared lunch.
- Stefan is an older former police veteran and CPF participant; precise service history remains provisional. Mother absent; two daughters and two sons. Ivan mobile, other brother injured.
- Record individual family fates and relationship changes; outcomes follow simulated events, not a single success Boolean. Do not require the ideal outcome to finish the mission.
- Ideal outcome unlocks A Moment in the Sun: original crescent-pendant family illustration, fade, ambient audio, one-time health and exertion recovery. No passive health regeneration.
- Existing reward is three hearts, exertion zero, 20 XP, 30 minutes narrative cost; numbers are provisional. The original PNG still needs transfer; a provisional 16:9 domestic illustration now drives the same full-screen cinematic when it is absent.
- Completed-household revisits and deferred lunch acceptance are implemented. Declining records the choice without awarding recovery; Stefan can offer it again on a later visit. All five family roles now have distinct provisional SVG world sprites and portraits, with final PNG overrides. Smoke coverage exercises actual texture loading, decline, re-offer, full-screen presentation, acceptance, repeat visit and non-duplication. This flow passed CI and export.
- Verify: accept/decline, partial outcome, cutscene fallback, modal controls, one-time reward, interrupted scene and restart.

## Phase 6 — campaign integration and regression
- Household outcome snapshots now travel with the existing chapter state; title-return saves and screen-entry rollback use the same outcome store. A completed meal cannot be awarded again on restoration. The next residential chapter now consumes the recorded household resolution in an ambient neighbourhood-news subtitle. Four resolution classes are supported: family safe, partial, abandoned and ignored. The wider faction simulation remains unimplemented.
- Carry household results, Ivan trust, CPF confidence and Bones' outcome through existing campaign persistence. Connect to abstract faction/community difficulty and later mall narrative, not a temporary wanted-star reset.
- Ignoring the mission and abandoning after discovery are different outcomes, with distinct narrative notes and provisional morale values. The wider story remains coherent without a perfect rescue.
- Validate fresh run, continue/retry, chapter transition, other optional mission, outcome serialization and downstream effects.
- Each phase is a separate reviewable change set, with smoke tests and Godot CI. AutoCook is deferred at the user's request; no changes to that system in this pass. Mark implemented only after code exists; mark verified only after passing evidence. Do not merge over concurrent changes or claim art integration without actual file bytes.

## Open balancing decisions
- When the incident starts: discovery currently starts the clock; consider whether a chapter-level clock is needed for unseen events.
- Ordinary dialogue, inventory and the action wheel currently pause the rescue clock to match existing modal conventions. This is a provisional implementation choice, open to balancing review.
- Exact time budgets, intermediate consequences, medical costs, art dimensions and cutscene duration.
- Phase order follows player experience; foundational clock and physical environment are built before dependent narrative events.
