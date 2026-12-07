extends RefCounted
## Motion Lab v0.8 parity: game-art state only, not a physical weapon model.
const AIM_LIMIT := deg_to_rad(150.0)
var target := false
var ready := 0.0
var reload_remaining := 0.0
var flash := 0.0
var shot_count := 0
var focus_held := false
var focus_touch := false
var focus_blend := 0.0
var focus_gap := 22.0
var style := 0
var torso := 0.0
var rear_side := 1.0

func focused() -> bool:
	return target and (focus_held or focus_touch)

func clear_focus() -> void:
	focus_held = false
	focus_touch = false

func equip() -> bool:
	if reload_remaining > 0.0:
		return false
	target = not target
	if not target:
		clear_focus()
	return true

func reload() -> bool:
	if ready <= 0.94 or not target or reload_remaining > 0.0:
		return false
	reload_remaining = 1.05
	return true

func fire() -> bool:
	if ready < 0.97 or not target or reload_remaining > 0.0:
		return false
	flash = 0.16
	shot_count += 1
	return true

func advance(dt: float, relative_pointer: float = 0.0, pointer_active: bool = false) -> void:
	focus_blend = lerpf(focus_blend, 1.0 if focused() else 0.0, 1.0-exp(-dt*12.0))
	focus_gap = lerpf(focus_gap, 9.0 if focused() else 22.0, 1.0-exp(-dt*9.0))
	ready += clampf(float(target)-ready,-dt*2.6,dt*2.6)
	reload_remaining = maxf(0.0,reload_remaining-dt)
	flash = maxf(0.0,flash-dt)
	var desired := 0.0
	if pointer_active and focused():
		var rel := wrapf(relative_pointer,-PI,PI)
		if absf(rel)<PI-0.055:
			rear_side = 1.0 if rel>=0.0 else -1.0
		else:
			rel = rear_side*absf(rel)
		desired = clampf(rel,-AIM_LIMIT,AIM_LIMIT)
	var step := (desired-torso)*(1.0-exp(-dt*8.0))
	torso = clampf(torso+clampf(step,-dt*4.2,dt*4.2),-AIM_LIMIT,AIM_LIMIT)

func state_name() -> String:
	if reload_remaining > 0.0:
		return "RELOAD"
	if ready > 0.97:
		return "FOCUS" if focused() else "CARRY"
	if ready < 0.03:
		return "STOWED"
	return "DRAW" if target else "STOW"
