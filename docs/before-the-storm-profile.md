# Before the Storm: character profile v2

Game-only balancing model. The current four-attribute 3–10 profile is migrated to ten 0–100 attributes, with five starting points and three per level. Existing four-stat consumers retain a compatibility view. One allocation point adds one stat unit. Existing item IDs and firearm-specific arcade constants remain unchanged.

The existing reticle and simulated projectile path consume the same spread callback. The new proficiency scalar adjusts only its baseline; existing movement, recoil, stance and status effects remain intact. No real-world firearm measurements or calibration are used.

The condition term combines the existing external status variable, persistent exertion, missing health, and a bag occupancy proxy. Exertion accumulates during in-game running and recovers otherwise; endurance modifies its rate. Car cargo is excluded. Bleeding is not implemented as a separate condition; no health loss is silently interpreted as bleeding. A future bleeding system may contribute through the existing external status variable. Actual item mass and individual new SKU weights are deferred until a validated inventory data model exists.

Existing chapter snapshots migrate the four old stats to their corresponding new stats. New snapshots store ten stats and preserve old unspent points. New game starts with five points. Existing practice and XP systems are preserved; use-based growth for all ten stats is not implemented yet.

The current TAB panel exposes the ten attributes; final preparation artwork and main-menu routing are intentionally not part of this code change. The reticle preview maintains its original controls. Tests: tools/reticle_smoke.gd and the existing district smoke exercise shared spread, health/exertion, allocation and persistence.
