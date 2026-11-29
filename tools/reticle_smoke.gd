extends SceneTree

const Accuracy := preload("res://scripts/weapon_accuracy.gd")
const Cursor := preload("res://scripts/weapon_reticle.gd")
const Upper := preload("res://scenes/upper_ridge.tscn")

func _initialize() -> void:
	call_deferred("run")

func check_spread() -> void:
	var families := {}
	for id in Accuracy.WEAPONS:
		var model := Accuracy.new()
		var family: String = Accuracy.WEAPONS[id].family
		families[family] = true
		var rest := model.spread(id, 3, false, 0.0)
		assert(model.spread(id, 4, false, 0.0) < rest)
		assert(model.spread(id, 3, true, 0.0) < rest)
		assert(model.spread(id, 3, false, .5) > rest)
		model.advance(.12, 1.0)
		var walk := model.spread(id, 3, false, 0.0)
		assert(walk > rest)
		model.advance(.12, 2.0)
		var run := model.spread(id, 3, false, 0.0)
		assert(run > walk and Cursor.gap_for(family, run) > Cursor.gap_for(family, walk))
		model.fired(id)
		var first := model.spread(id, 3, false, 0.0)
		model.fired(id)
		assert(first > run and model.spread(id, 3, false, 0.0) > first)
		var split := Accuracy.new()
		split.movement = model.movement
		split.recoil = model.recoil.duplicate()
		model.advance(.2, 0.0)
		split.advance(.1, 0.0)
		split.advance(.1, 0.0)
		var recovered := model.spread(id, 3, false, 0.0)
		assert(is_equal_approx(recovered, split.spread(id, 3, false, 0.0)))
		assert(recovered > rest and recovered < first)
	assert(families.size() == 4)
	for id in Accuracy.WEAPONS:
		assert(Cursor.STYLE.has(Accuracy.WEAPONS[id].family))

func run() -> void:
	check_spread()
	var scene := Upper.instantiate()
	root.add_child(scene)
	var battle: Node = scene.encounter
	battle.set_physics_process(false)
	assert(battle.cursor_mode() == Cursor.Mode.TARGET)
	battle.aim_fatigue = .7
	var angle: float = battle.player_spread()
	battle.aim_fatigue = 0.0
	assert(battle.player_spread() < angle)
	var healthy: float = battle.player_spread()
	battle.player_hp = 2
	assert(battle.player_spread() > healthy)
	battle.player_hp = 3
	battle.exertion = .5
	assert(battle.player_spread() > healthy)
	battle.exertion = 0.0
	battle.profile.allocate(battle.RPG.MARKSMANSHIP)
	assert(battle.player_spread() < healthy)
	scene.player.position = scene.jacobs.OWNER_AT
	var interact := InputEventKey.new()
	interact.keycode = KEY_E
	interact.pressed = true
	battle.rounds[0] = 3
	battle.refill()
	assert(battle.cursor_mode() == Cursor.Mode.RELOADING)
	assert(not battle.world_interaction_allowed())
	battle.fire_player()
	assert(battle.rounds[0] == 3 and battle.accuracy.recoil.is_empty())
	scene._unhandled_key_input(interact)
	assert(not scene.jacobs.dialogue.open)
	battle.toggle_inventory()
	assert(battle.cursor_mode() == Cursor.Mode.SYSTEM)
	battle.toggle_inventory()
	assert(battle.cursor_mode() == Cursor.Mode.RELOADING)
	battle.street_suspended = true
	battle._physics_process(battle.reload_clock + 0.01)
	assert(battle.cursor_mode() == Cursor.Mode.TARGET)
	assert(battle.rounds[0] == battle.KIT[0].size)
	scene._unhandled_key_input(interact)
	assert(scene.jacobs.dialogue.open and battle.cursor_mode() == Cursor.Mode.SYSTEM)
	scene.jacobs.dialogue.close()
	scene.player.road_pose = .25
	assert(battle.cursor_mode() == Cursor.Mode.UNAVAILABLE and not battle.world_interaction_allowed())
	scene.player.road_pose = -1.0
	battle.rounds[0] = 6
	battle.refill()
	assert(battle.cursor_mode() == Cursor.Mode.RELOADING)
	battle.toggle_holster()
	assert(battle.reload_clock == 0.0 and battle.cursor_mode() == Cursor.Mode.SYSTEM)
	battle.toggle_holster()
	assert(battle.cursor_mode() == Cursor.Mode.TARGET)
	var before: float = battle.player_spread()
	battle.fire_player(scene.player.position + Vector2.LEFT * 60.0)
	assert(battle.player_spread() > before)
	battle.unlocked[2] = true
	battle.rounds[2] = 11
	assert(battle.inventory.stow("rifle_mag") and battle.inventory.stow("torch"))
	assert(battle.inventory.equip_item("bag", battle.inventory.bag.find("torch"), "Offhand"))
	battle.equip(2)
	battle.refill()
	assert(battle.reticle_family() == "rifle" and battle.cursor_mode() == Cursor.Mode.RELOADING)
	battle.handle_mouse(MOUSE_BUTTON_MIDDLE, Vector2.ZERO)
	assert(battle.reload_clock == 0.0 and battle.rounds[2] == 11)
	assert(battle.cursor_mode() == Cursor.Mode.SYSTEM)
	scene.free()
	print("Reticle smoke: four families, common spread, smooth recovery, and gameplay cursor states.")
	quit()
