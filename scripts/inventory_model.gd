extends RefCounted

signal reserves_changed

const BAG_SIZE := Vector2i(6, 4)
const BOOT_SIZE := Vector2i(6, 8)
const BASE_CAPACITY := 8
const BACKPACK_CAPACITY := 18
const BOOT_CAPACITY := 40
const ITEM_NAMES := {
	"phone":"Mobile phone", "keys":"Car keys", "backpack":"Canvas backpack",
	"water":"Water bottle", "torch":"Battery torch", "jacket":"Spare jacket",
	"beretta":"Beretta 84FS", "pistol":"CZ 75 P-07", "rifle":"AKM",
	"revolver":"Engraved .357 Revolver", "revolver_ammo":".357 Magnum rounds",
	"knife":"Knife", "stiletto":"Laminate-handle Bowie", "cigarettes":"Cigarettes", "pillow_sack":"Pillowcase of valuables", "cudgel":"Cudgel", "brick":"Half-brick", "crowbar":"Crowbar", "grinder":"20V angle grinder", "tool_battery":"20V battery pack", "slingshot":"Slingshot",
	"runner":"Glass bottle", "glasses":"Sunglasses", "choker":"Choker",
	"lace":"Black lace top", "coat":"Black jacket", "skirt":"Pleated skirt",
	"chain":"Waist chain", "boots":"Black boots",
	"beretta_mag":"Beretta spare magazine", "pistol_mag":"P-07 spare magazine",
	"rifle_mag":"AKM spare magazine"
}
const ITEM_SIZES := {
	"phone":Vector2i(1, 2), "backpack":Vector2i(2, 2), "water":Vector2i(1, 2),
	"torch":Vector2i(1, 2), "jacket":Vector2i(2, 2), "coat":Vector2i(2, 2),
	"lace":Vector2i(2, 2), "skirt":Vector2i(2, 2), "boots":Vector2i(2, 2),
	"revolver":Vector2i(2, 1), "beretta":Vector2i(2, 1), "pistol":Vector2i(2, 1), "rifle":Vector2i(4, 2),
	"knife":Vector2i(1, 2), "stiletto":Vector2i(1, 2), "pillow_sack":Vector2i(2, 2), "cudgel":Vector2i(1, 3), "crowbar":Vector2i(1,3), "grinder":Vector2i(3,2), "brick":Vector2i(2, 1),
	"slingshot":Vector2i(1, 2), "runner":Vector2i(1, 2)
}
const EQUIP_ITEMS := {
	"Head":["glasses"], "Neck":["choker"], "Torso":["lace"], "Arms":["jacket", "coat"],
	"Belt":["chain"], "Legs":["skirt"], "Boots":["boots"], "Back":["backpack"],
	"Sidearm":["beretta", "revolver"], "Backup":["pistol"], "Primary":["rifle"], "Offhand":["knife", "stiletto", "torch", "crowbar"]
}
const INITIAL_GEAR := {
	"Head":"glasses", "Neck":"choker", "Torso":"lace", "Arms":"coat", "Belt":"chain",
	"Legs":"skirt", "Boots":"boots", "Sidearm":"beretta"
}
const WEAPONS := ["beretta", "pistol", "rifle", "revolver"]
const WEAPON_EQUIPMENT := ["Sidearm", "Backup", "Primary", "Sidearm"]
const REVOLVER_SLOT := 3
const REVOLVER_SIZE := 5
const REVOLVER_STACK := 15
const REVOLVER_AMMO := "revolver_ammo"
const MAGAZINES := ["beretta_mag", "pistol_mag", "rifle_mag"]
const MAG_CAPACITY := [13, 12, 24]
const INVALID := Vector2i(-1, -1)

var cash_rand := 0
var bag: Array[String] = []
var boot: Array[String] = []
var bag_cells: Array[Vector2i] = []
var boot_cells: Array[Vector2i] = []
var bag_mag_rounds: Array[int] = []
var boot_mag_rounds: Array[int] = []
var loose_rounds := MAG_CAPACITY.duplicate()
var backpack_equipped := false
var equipment: Dictionary = {}
var boot_cash_rand := 0
var quick_slots: Array[int] = [0, -1, -1, -1]
var ridge_house_key := false
var tool_charge := 3
var cabin: Array[String] = ["stiletto", "cigarettes"]

func _init() -> void:
	for slot in EQUIP_ITEMS:
		equipment[slot] = str(ITEM_NAMES.get(INITIAL_GEAR.get(slot, ""), ""))
	for item in ["phone", "keys", "beretta_mag", "beretta_mag", "beretta_mag"]:
		stow(item)
	for item in ["backpack", "water", "torch", "jacket"]:
		insert("boot", item)

func tool_weight_scale() -> float:
	var weight := 0
	for item in bag:
		match item:
			"crowbar": weight += 2
			"grinder": weight += 5
			"tool_battery": weight += 1
	if item_for_slot("Offhand") == "crowbar":
		weight += 2
	return maxf(.82, 1.0 - weight * .009)

# Occupancy proxy, not actual mass. Vehicle cargo is intentionally excluded.
func carried_burden() -> float:
	return clampf((float(bag.size()) / float(capacity()) - .65) / .35, 0.0, 1.0)

func capacity() -> int:
	return BACKPACK_CAPACITY if backpack_equipped else BASE_CAPACITY

func magazine_rounds_at(location: String) -> Array[int]:
	return boot_mag_rounds if location == "boot" else bag_mag_rounds

func is_counted_ammo(item: String) -> bool:
	return item in MAGAZINES or item == REVOLVER_AMMO

func prepare_revolver() -> void:
	for index in range(bag.size() - 1, -1, -1):
		if bag[index] == MAGAZINES[0]:
			remove("bag", index)
	stow(REVOLVER_AMMO)
	equipment["Sidearm"] = ITEM_NAMES.revolver
	quick_slots[0] = REVOLVER_SLOT

func reserve_count(weapon: int) -> int:
	var count := 0
	if weapon == REVOLVER_SLOT:
		for i in range(bag.size()):
			if bag[i] == REVOLVER_AMMO:
				count += bag_mag_rounds[i]
		return count
	for i in range(bag.size()):
		if bag[i] == MAGAZINES[weapon] and bag_mag_rounds[i] > 0:
			count += 1
	return count

func can_reload(weapon: int, current: int) -> bool:
	if weapon == REVOLVER_SLOT:
		return current < REVOLVER_SIZE and reserve_count(weapon) > 0
	return best_magazine(weapon, current) >= 0

func load_weapon(weapon: int, current: int) -> int:
	if weapon != REVOLVER_SLOT:
		return swap_magazine(weapon, current)
	var loaded := current
	for index in range(bag.size() - 1, -1, -1):
		if bag[index] != REVOLVER_AMMO:
			continue
		var count := mini(REVOLVER_SIZE - loaded, bag_mag_rounds[index])
		loaded += count
		bag_mag_rounds[index] -= count
		if bag_mag_rounds[index] == 0:
			remove("bag", index)
		if loaded >= REVOLVER_SIZE:
			break
	if loaded == current:
		return -1
	reserves_changed.emit()
	return loaded

func best_magazine(weapon: int, current: int) -> int:
	var best := -1
	var most := current
	for i in range(bag.size()):
		if bag[i] == MAGAZINES[weapon] and bag_mag_rounds[i] > most:
			best = i
			most = bag_mag_rounds[i]
	return best

func swap_magazine(weapon: int, current: int) -> int:
	var index := best_magazine(weapon, current)
	if index < 0:
		return -1
	var loaded := bag_mag_rounds[index]
	bag_mag_rounds[index] = clampi(current, 0, MAG_CAPACITY[weapon])
	reserves_changed.emit()
	return loaded

func pack_magazine(location: String, index: int) -> int:
	var items := items_at(location)
	if index < 0 or index >= items.size():
		return 0
	var weapon := MAGAZINES.find(items[index])
	if weapon < 0:
		return 0
	var contents := magazine_rounds_at(location)
	var added := mini(int(loose_rounds[weapon]), int(MAG_CAPACITY[weapon]) - contents[index])
	if added > 0:
		contents[index] += added
		loose_rounds[weapon] -= added
		if location == "bag":
			reserves_changed.emit()
	return added

func import_legacy_reserves(reserves: Array, unlocked: Array) -> void:
	for weapon in range(mini(reserves.size(), MAGAZINES.size())):
		if not unlocked[weapon]:
			continue
		for index in range(maxi(0, int(reserves[weapon]))):
			if not stow(MAGAZINES[weapon]) and not insert("boot", MAGAZINES[weapon]):
				break

func items_at(location: String) -> Array[String]:
	return boot if location == "boot" else bag

func cells_at(location: String) -> Array[Vector2i]:
	return boot_cells if location == "boot" else bag_cells

static func footprint(item: String) -> Vector2i:
	return ITEM_SIZES.get(item, Vector2i.ONE)

func item_for_slot(slot: String) -> String:
	if slot == "Back":
		return "backpack" if backpack_equipped else ""
	var label: String = equipment.get(slot, "")
	for item in EQUIP_ITEMS.get(slot, []):
		if ITEM_NAMES[item] == label:
			return item
	return ""

func can_place(location: String, item: String, cell: Vector2i, ignore: int = -1) -> bool:
	var dimensions := BOOT_SIZE if location == "boot" else BAG_SIZE
	var area := Rect2i(cell, footprint(item))
	if not Rect2i(Vector2i.ZERO, dimensions).encloses(area):
		return false
	var items := items_at(location)
	var cells := cells_at(location)
	if ignore < 0 and items.size() >= (BOOT_CAPACITY if location == "boot" else capacity()):
		return false
	for i in range(items.size()):
		if i != ignore and area.intersects(Rect2i(cells[i], footprint(items[i]))):
			return false
	return true

func first_open(location: String, item: String) -> Vector2i:
	var dimensions := BOOT_SIZE if location == "boot" else BAG_SIZE
	for y in range(dimensions.y):
		for x in range(dimensions.x):
			var cell := Vector2i(x, y)
			if can_place(location, item, cell):
				return cell
	return INVALID

func insert(location: String, item: String, cell: Vector2i = INVALID, mag_rounds: int = -1) -> bool:
	if not ITEM_NAMES.has(item):
		return false
	if cell == INVALID:
		cell = first_open(location, item)
	if cell == INVALID or not can_place(location, item, cell):
		return false
	items_at(location).append(item)
	cells_at(location).append(cell)
	var weapon := MAGAZINES.find(item)
	var contents := -1
	if item == REVOLVER_AMMO:
		contents = REVOLVER_STACK if mag_rounds < 0 else clampi(mag_rounds, 0, REVOLVER_STACK)
	elif weapon >= 0:
		contents = int(MAG_CAPACITY[weapon]) if mag_rounds < 0 else clampi(mag_rounds, 0, MAG_CAPACITY[weapon])
	magazine_rounds_at(location).append(contents)
	if location == "bag" and is_counted_ammo(item):
		reserves_changed.emit()
	return true

func remove(location: String, index: int) -> void:
	var affects_reserve := location == "bag" and is_counted_ammo(items_at(location)[index])
	items_at(location).remove_at(index)
	cells_at(location).remove_at(index)
	magazine_rounds_at(location).remove_at(index)
	if affects_reserve:
		reserves_changed.emit()

func move_item(from: String, index: int, to: String, cell: Vector2i) -> bool:
	var items := items_at(from)
	if index < 0 or index >= items.size():
		return false
	var item := items[index]
	if from == to:
		if not can_place(to, item, cell, index):
			return false
		cells_at(to)[index] = cell
	else:
		if not insert(to, item, cell, magazine_rounds_at(from)[index]):
			return false
		remove(from, index)
	return true

func equip_item(location: String, index: int, slot: String) -> bool:
	var items := items_at(location)
	if index < 0 or index >= items.size():
		return false
	var item := items[index]
	if not item in EQUIP_ITEMS.get(slot, []) or item in WEAPONS:
		return false
	var previous := item_for_slot(slot)
	var original := cells_at(location)[index]
	if not previous.is_empty():
		if previous == item or not can_place(location, previous, original, index):
			return false
		items[index] = previous
	else:
		remove(location, index)
	equipment[slot] = ITEM_NAMES[item]
	if slot == "Back":
		backpack_equipped = true
	return true

func unequip_item(slot: String, location: String, cell: Vector2i = INVALID) -> bool:
	var item := item_for_slot(slot)
	if item.is_empty() or item in WEAPONS:
		return false
	if slot == "Back" and bag.size() + int(location == "bag") > BASE_CAPACITY:
		return false
	if not insert(location, item, cell):
		return false
	equipment[slot] = ""
	if slot == "Back":
		backpack_equipped = false
	return true

func assign_quick(index: int, weapon: int) -> void:
	if index < 0 or index >= quick_slots.size() or weapon < 0 or weapon >= WEAPONS.size():
		return
	var former := quick_slots.find(weapon)
	if former >= 0:
		quick_slots[former] = quick_slots[index]
	quick_slots[index] = weapon

func unlock_quick(weapon: int) -> void:
	if not quick_slots.has(weapon):
		assign_quick(quick_slots.find(-1), weapon)

func add_cash(value: int) -> void:
	cash_rand += maxi(0, value)

func stow(item: String) -> bool:
	return insert("bag", item)

func take_from_boot(index: int) -> bool:
	return index >= 0 and index < boot.size() and move_item("boot", index, "bag", first_open("bag", boot[index]))

func equip_backpack() -> bool:
	return equip_item("bag", bag.find("backpack"), "Back")

func deposit_cash(amount: int) -> bool:
	if amount <= 0 or cash_rand < amount:
		return false
	cash_rand -= amount
	boot_cash_rand += amount
	return true

func withdraw_cash(amount: int) -> bool:
	if amount <= 0 or boot_cash_rand < amount:
		return false
	boot_cash_rand -= amount
	cash_rand += amount
	return true

func snapshot() -> Dictionary:
	return {
		"cash_rand":cash_rand, "bag":bag.duplicate(), "bag_cells":bag_cells.duplicate(),
		"boot":boot.duplicate(), "boot_cells":boot_cells.duplicate(),
		"backpack_equipped":backpack_equipped, "quick_slots":quick_slots.duplicate(),
		"equipment":equipment.duplicate(), "boot_cash_rand":boot_cash_rand,
		"bag_mag_rounds":bag_mag_rounds.duplicate(), "boot_mag_rounds":boot_mag_rounds.duplicate(),
		"loose_rounds":loose_rounds.duplicate(), "magazines_in_grid":true, "ridge_house_key":ridge_house_key, "cabin":cabin.duplicate(), "tool_charge":tool_charge
	}

func restore(data: Dictionary) -> void:
	cash_rand = maxi(0, int(data.get("cash_rand", 0)))
	boot_cash_rand = maxi(0, int(data.get("boot_cash_rand", 0)))
	backpack_equipped = bool(data.get("backpack_equipped", false))
	ridge_house_key = bool(data.get("ridge_house_key", false))
	tool_charge = clampi(int(data.get("tool_charge", 3)),0,3)
	cabin.assign(data.get("cabin", ["stiletto", "cigarettes"]))
	var saved_loose: Array = data.get("loose_rounds", MAG_CAPACITY)
	for i in range(loose_rounds.size()):
		loose_rounds[i] = maxi(0, int(saved_loose[i])) if i < saved_loose.size() else 0
	for location in ["bag", "boot"]:
		var fallback: Array = items_at(location).duplicate()
		if location == "bag" and not data.get("magazines_in_grid", false):
			fallback = ["phone", "keys"]
		var previous: Array = data.get(location, fallback)
		var positions: Array = data.get(location + "_cells", [])
		items_at(location).clear()
		cells_at(location).clear()
		var contents: Array = data.get(location + "_mag_rounds", [])
		magazine_rounds_at(location).clear()
		for i in range(previous.size()):
			var cell: Vector2i = positions[i] if i < positions.size() else INVALID
			var item := str(previous[i])
			var mag_rounds := int(contents[i]) if i < contents.size() else -1
			if not insert(location, item, cell, mag_rounds):
				insert(location, item, INVALID, mag_rounds)
	var next_equipment: Dictionary = data.get("equipment", {})
	for slot in EQUIP_ITEMS:
		if next_equipment.has(slot):
			var label := str(next_equipment[slot])
			equipment[slot] = ITEM_NAMES.stiletto if label == "Gothic stiletto" else label
	if not next_equipment.has("Offhand") and next_equipment.get("Knife", "") == ITEM_NAMES.knife:
		equipment["Offhand"] = ITEM_NAMES.knife
	var saved_quick: Array = data.get("quick_slots", [])
	for i in range(mini(quick_slots.size(), saved_quick.size())):
		quick_slots[i] = clampi(int(saved_quick[i]), -1, WEAPONS.size() - 1)
	reserves_changed.emit()
