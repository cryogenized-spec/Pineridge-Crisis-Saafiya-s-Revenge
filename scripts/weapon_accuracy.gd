extends RefCounted
## Fictional arcade dispersion. Aim, movement and visible gaps share these values.
const WEAPONS := {
	"beretta_84fs":{"family":"pistol", "base":1.05, "walk":1.2, "run":3.2, "bloom":1.45, "limit":5.0, "recovery":4.0},
	"cz75_p07":{"family":"pistol", "base":0.9, "walk":1.1, "run":3.0, "bloom":1.25, "limit":4.7, "recovery":4.4},
	"canik_tp9":{"family":"pistol", "base":0.95, "walk":1.1, "run":3.1, "bloom":1.35, "limit":4.9, "recovery":4.2},
	"sw_revolver_engraved":{"family":"revolver", "base":0.8, "walk":1.3, "run":3.6, "bloom":2.05, "limit":6.5, "recovery":3.4},
	"pump_shotgun":{"family":"shotgun", "base":2.75, "walk":0.95, "run":2.6, "bloom":2.4, "limit":6.0, "recovery":3.0},
	"norinco_akm":{"family":"rifle", "base":0.85, "walk":1.6, "run":4.1, "bloom":1.3, "limit":7.0, "recovery":2.65},
}
const CROUCH_SCALE := 0.67
const DEXTERITY_GAIN := 0.085
const MAX_FATIGUE_PENALTY := 2.0
const MOVEMENT_RESPONSE := 12.0
const MIN_ANGLE := 0.2
const MAX_ANGLE := 22.0

var movement := 0.0
var recoil := {}

func advance(delta: float, motion: float) -> void:
	movement = lerpf(movement, clampf(motion, 0.0, 2.0), 1.0 - exp(-MOVEMENT_RESPONSE * delta))
	for id in recoil.keys():
		var remaining: float = recoil[id] * exp(-float(WEAPONS[id].recovery) * delta)
		if remaining < 0.006:
			recoil.erase(id)
		else:
			recoil[id] = remaining

func spread(id: String, dexterity: int, crouched: bool, fatigue: float, extra_radians: float = 0.0, proficiency_scale: float = 1.0) -> float:
	var tuning: Dictionary = WEAPONS[id]
	var baseline := float(tuning.base) * maxf(0.4, 1.0 - DEXTERITY_GAIN * (dexterity - 3))
	baseline *= clampf(proficiency_scale, .55, 1.55)
	if crouched:
		baseline *= CROUCH_SCALE
	var movement_penalty := float(tuning.walk) * minf(1.0, movement)
	movement_penalty += (float(tuning.run) - float(tuning.walk)) * maxf(0.0, movement - 1.0)
	var penalty := movement_penalty + clampf(fatigue, 0.0, 1.0) * MAX_FATIGUE_PENALTY + float(recoil.get(id, 0.0))
	return deg_to_rad(clampf(baseline + penalty + rad_to_deg(extra_radians), MIN_ANGLE, MAX_ANGLE))

func fired(id: String) -> void:
	var tuning: Dictionary = WEAPONS[id]
	recoil[id] = minf(float(tuning.limit), float(recoil.get(id, 0.0)) + float(tuning.bloom))
