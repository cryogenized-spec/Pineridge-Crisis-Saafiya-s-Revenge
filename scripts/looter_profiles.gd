extends RefCounted
## Reusable arcade opponent templates. Roles still own their attacks and health.
const RPG := preload("res://scripts/rpg_profile.gd")
const TEMPLATES := {
	"scavenger":{"stats":[20,24,26,20,18,10,17,19,16,12], "spread":2.15, "moving":1.05},
	"brawler":{"stats":[37,30,31,20,21,10,18,15,12,25], "spread":2.3, "moving":1.0},
	"lookout":{"stats":[23,25,28,25,19,20,24,24,14,17], "spread":1.65, "moving":1.05},
	"armed_looter":{"stats":[24,24,26,20,16,14,19,18,11,20], "spread":1.9, "moving":1.25},
	"taxi_crew":{"stats":[38,37,30,30,33,38,28,18,11,33], "spread":1.4, "moving":0.8},
	"police":{"stats":[32,39,31,42,44,43,34,21,25,31], "spread":1.15, "moving":0.6},
}
const WALK_PENALTY := 3.8
const RUN_PENALTY := 8.0

static func choose(kind: String, look: int) -> String:
	match kind:
		"pistol": return "lookout" if look % 2 == 1 else "armed_looter"
		"rifle", "machete": return "taxi_crew"
		"knife", "cudgel", "crowbar", "grinder": return "brawler"
	return "scavenger"

static func shot_spread(template: String, movement: float, follow_up: int) -> float:
	var entry: Dictionary = TEMPLATES[template]
	var move := clampf(movement, 0.0, 2.0)
	var penalty := WALK_PENALTY * minf(move, 1.0) + (RUN_PENALTY - WALK_PENALTY) * maxf(0.0, move - 1.0)
	var steadiness: int = entry.stats[RPG.COMPOSURE]
	var burst := minf(2.0, follow_up * lerpf(.48, .16, steadiness / 100.0))
	return deg_to_rad(entry.spread * RPG.precision_for(entry.stats) + entry.moving * penalty + burst)
