extends RefCounted

signal changed
const NAMES := ["Strength", "Dexterity", "Charisma", "Grit"]
const CHECKS := ["Intimidate", "Command", "Diplomacy", "Bluff"]
const XP_PER_LEVEL := 60
var attributes: Array[int] = [3, 3, 3, 3]
var practice: Array[int] = [0, 0, 0, 0]
var points := 1
var level := 1
var xp := 0

func allocate(index: int) -> void:
	if index < 0 or index >= attributes.size() or points <= 0 or attributes[index] >= 10:
		return
	attributes[index] += 1
	points -= 1
	changed.emit()

func award(value: int) -> void:
	xp += maxi(0, value)
	while xp >= XP_PER_LEVEL:
		xp -= XP_PER_LEVEL
		level += 1
		points += 1
	changed.emit()

func record_check(index: int) -> void:
	practice[index] += 1
	award(12)

func score(index: int) -> int:
	var raw := [floori(float(attributes[0] + attributes[3]) * .5), attributes[3], attributes[2], attributes[2] - 1]
	return raw[index] + mini(3, floori(float(practice[index]) / 2.0))

func walk_scale() -> float:
	return 1.0 + .045 * float(attributes[1] - 3)

func melee_damage() -> int:
	return 2 + floori(float(attributes[0] - 3) / 3.0)

func throw_spread() -> float:
	return maxf(.03, .19 - .025 * float(attributes[1] - 3))

func snapshot() -> Dictionary:
	return {"attributes": attributes.duplicate(), "practice":practice.duplicate(), "points":points, "level":level, "xp":xp}

func restore(previous: Dictionary) -> void:
	for i in range(4):
		attributes[i] = clampi(int(previous.get("attributes", [3,3,3,3])[i]), 3, 10)
		practice[i] = maxi(0, int(previous.get("practice", [0,0,0,0])[i]))
	points = maxi(0, int(previous.get("points", 1)))
	level = maxi(1, int(previous.get("level", 1)))
	xp = clampi(int(previous.get("xp", 0)), 0, XP_PER_LEVEL - 1)
	changed.emit()
