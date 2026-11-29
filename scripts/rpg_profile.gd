extends RefCounted

signal changed
const NAMES := ["Strength", "Endurance", "Agility", "Perception", "Composure", "Marksmanship", "Dexterity", "Stealth", "Persuasion", "Intimidation"]
const BASE := [25, 32, 28, 30, 35, 30, 28, 22, 20, 18]
const CHECKS := ["Intimidate", "Command", "Diplomacy", "Bluff"]
const XP_PER_LEVEL := 60
const START_POINTS := 5
const LEVEL_POINTS := 3
const MAX_STAT := 100
const STRENGTH := 0
const ENDURANCE := 1
const AGILITY := 2
const PERCEPTION := 3
const COMPOSURE := 4
const MARKSMANSHIP := 5
const DEXTERITY := 6
const STEALTH := 7
const PERSUASION := 8
const INTIMIDATION := 9
var stats: Array[int] = [25, 32, 28, 30, 35, 30, 28, 22, 20, 18]
var practice: Array[int] = [0, 0, 0, 0]
var points := START_POINTS
var level := 1
var xp := 0

# Legacy four-stat consumers retain their original scale and ordering.
var attributes: Array[int]:
	get:
		return [legacy_score(STRENGTH), legacy_score(DEXTERITY), legacy_score(PERSUASION), legacy_score(COMPOSURE)]

func legacy_score(index: int) -> int:
	return clampi(3 + floori(float(stats[index] - BASE[index]) / 5.0), 3, 10)

func allocate(index: int) -> void:
	if index < 0 or index >= stats.size() or points <= 0 or stats[index] >= MAX_STAT:
		return
	stats[index] += 1
	points -= 1
	changed.emit()

func refund_preparation_point(index: int) -> void:
	if index < 0 or index >= stats.size() or stats[index] <= BASE[index]:
		return
	stats[index] -= 1
	points += 1
	changed.emit()

func award(value: int) -> void:
	xp += maxi(0, value)
	while xp >= XP_PER_LEVEL:
		xp -= XP_PER_LEVEL
		level += 1
		points += LEVEL_POINTS
	changed.emit()

func record_check(index: int) -> void:
	if index < 0 or index >= practice.size():
		return
	practice[index] += 1
	award(12)

func score(index: int) -> int:
	var old := attributes
	var raw := [floori(float(old[0] + old[3]) * .5), old[3], old[2], old[2] - 1]
	return raw[index] + mini(3, floori(float(practice[index]) / 2.0))

func walk_scale() -> float:
	return 1.0 + .009 * float(stats[DEXTERITY] - BASE[DEXTERITY]) + .004 * float(stats[AGILITY] - BASE[AGILITY])

func melee_damage() -> int:
	return 2 + floori(float(attributes[0] - 3) / 3.0)

func throw_spread() -> float:
	return maxf(.03, .19 - .005 * float(stats[DEXTERITY] - BASE[DEXTERITY]))

# Fictional game proficiency scalar; no physical firearm data or calibration.
func arcade_precision_scale() -> float:
	return precision_for(stats)

static func precision_for(values: Array) -> float:
	var progress := .65 * float(values[MARKSMANSHIP] - BASE[MARKSMANSHIP])
	progress += .15 * float(values[DEXTERITY] - BASE[DEXTERITY])
	progress += .10 * float(values[PERCEPTION] - BASE[PERCEPTION])
	progress += .10 * float(values[COMPOSURE] - BASE[COMPOSURE])
	return clampf(1.0 - .55 * progress / (24.0 + absf(progress)), .55, 1.55)

func snapshot() -> Dictionary:
	return {"version":2, "stats":stats.duplicate(), "attributes":attributes, "practice":practice.duplicate(), "points":points, "level":level, "xp":xp}

func restore(previous: Dictionary) -> void:
	stats.assign(BASE)
	if previous.has("stats"):
		var incoming: Array = previous.get("stats", [])
		for i in range(mini(stats.size(), incoming.size())):
			stats[i] = clampi(int(incoming[i]), 0, MAX_STAT)
	elif previous.has("attributes"):
		var legacy: Array = previous.get("attributes", [])
		var mapping := [STRENGTH, DEXTERITY, PERSUASION, COMPOSURE]
		for i in range(mini(mapping.size(), legacy.size())):
			var index: int = mapping[i]
			stats[index] = clampi(BASE[index] + 5 * (clampi(int(legacy[i]), 3, 10) - 3), 0, MAX_STAT)
	var old_practice: Array = previous.get("practice", [])
	for i in range(practice.size()):
		practice[i] = maxi(0, int(old_practice[i])) if i < old_practice.size() else 0
	points = maxi(0, int(previous.get("points", START_POINTS)))
	level = maxi(1, int(previous.get("level", 1)))
	xp = clampi(int(previous.get("xp", 0)), 0, XP_PER_LEVEL - 1)
	changed.emit()
