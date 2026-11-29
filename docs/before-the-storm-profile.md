# Before the Storm: character profile v2

Game-only balancing model. The current four-attribute 3–10 profile is migrated to ten 0–100 attributes, with five starting points and three per level. Existing four-stat consumers retain a compatibility view. One allocation point adds one stat unit.

The existing reticle and simulated projectile path consume the same spread callback. The new proficiency scalar adjusts only its baseline; existing movement, recoil, stance and status effects remain intact. No real-world firearm measurements or calibration are used.

The condition term combines the existing external status variable, persistent exertion, missing health, and a bag occupancy proxy. Exertion accumulates during in-game running and recovers otherwise; endurance modifies its rate. Car cargo is excluded. Bleeding is not implemented as a separate condition; no health loss is silently interpreted as bleeding. A future bleeding system may contribute through the existing external status variable. Actual item mass and individual new SKU weights are deferred until a validated inventory data model exists.

Existing chapter snapshots migrate the four old stats to their corresponding new stats. New snapshots store ten stats and preserve old unspent points. New game starts with five points. Existing practice and XP systems are preserved; use-based growth for all ten stats is not implemented yet.

The title opens Before the Storm through New Game. Allocate points in Attributes, choose the Beretta or engraved .357 in Loadout, then select Start Mission. Esc pauses the mission and F10 returns to the title. Title-menu Continue opens the current session's chapter from its entrance with the saved character state and equipment.

After a fatal hit, Saafiya's cry plays during the collapse. The growl starts once the collapse and cry finish, followed by the game-over screen. Game-over Continue restores the current screen's entry checkpoint. Redo Stage returns to Upper Pineridge and restores the stats and loadout chosen in preparation. The knockout screen continues to use R.

Marksmanship supplies 65% of the baseline accuracy adjustment. Dexterity supplies 15%, and Perception and Composure supply 10% each. Each point adjusts the baseline used by the reticle and the actual shot. The short-term condition term still reflects movement, exertion, recoil, and the character's current state.

The opening looter templates apply separate penalties for tracking a walking or running Saafiya. Lookouts, armed looters, taxi crew, and officers use the same stat weighting with different profiles. This keeps early pursuit and stationary accuracy adjustable independently of later encounter difficulty. The general design reference is to balance distinct mechanics separately. [Xbox Accessibility Guideline 108](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/108)

The reticle, district, and preparation smoke tests cover shared spread, health and exertion, allocation, the revolver's supplied cues and reload, movement penalties, and checkpoint restoration.
