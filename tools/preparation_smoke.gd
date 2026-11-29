extends SceneTree

const Profile := preload("res://scripts/rpg_profile.gd")
const Templates := preload("res://scripts/looter_profiles.gd")
const Chapter := preload("res://scripts/chapter_state.gd")

func _initialize() -> void:
	call_deferred("run")

func wait_for_scene(path: String) -> void:
	for frame in range(10):
		await process_frame
		if is_instance_valid(current_scene) and current_scene.scene_file_path == path:
			return
	assert(false, "The requested scene did not open")

func run() -> void:
	assert(change_scene_to_file(Chapter.TITLE_SCENE) == OK)
	await wait_for_scene(Chapter.TITLE_SCENE)
	var title: Control = current_scene
	assert(title.buttons.size() == 5 and title.buttons[1].disabled)
	title.move_selection(1)
	assert(title.selection == 2)
	title.activate(0)
	assert(title.prep.visible)
	var start_scale: float = title.profile.arcade_precision_scale()
	title.prep.request_allocation(Profile.MARKSMANSHIP)
	assert(title.profile.arcade_precision_scale() < start_scale)
	assert(title.prep.stats[Profile.MARKSMANSHIP] == 31 and title.prep.points == 4)
	title.prep.activate(1)
	title.prep.toggle_sidearm()
	assert(title.prep.use_revolver)
	title.prep.activate(0)
	await wait_for_scene("res://scenes/upper_ridge.tscn")
	assert(current_scene.scene_file_path.ends_with("upper_ridge.tscn"))
	var battle: Node = current_scene.encounter
	battle.set_physics_process(false)
	battle.street_suspended = true
	assert(battle.profile.stats[Profile.MARKSMANSHIP] == 31)
	assert(battle.slot == battle.REVOLVER and battle.held_visual.entry().action == "revolver")
	assert(battle.inventory.quick_slots[0] == battle.REVOLVER)
	assert(battle.inventory.item_for_slot("Sidearm") == "revolver")
	assert(battle.inventory.reserve_count(battle.REVOLVER) == 15)
	assert(battle.reticle_family() == "revolver")
	var original: int = battle.rounds[battle.REVOLVER]
	var decals: int = battle.stage_decals.records.size()
	var shot_channel: int = battle.audio.cursor
	battle.fire_player(battle.avatar.position + Vector2.LEFT * 50.0)
	assert(battle.rounds[battle.REVOLVER] == original - 1)
	assert(battle.stage_decals.records.size() == decals)
	var shot: AudioStream = battle.audio.stream_for("revolver_shot")
	assert(shot != null and battle.audio.players[shot_channel].stream == shot)
	var reload_channel: int = battle.audio.cursor
	battle.refill()
	var reload: AudioStream = battle.audio.stream_for("revolver_reload")
	assert(reload != null and is_equal_approx(reload.get_length(), battle.reload_clock))
	assert(battle.audio.players[reload_channel].stream == reload)
	battle._physics_process(battle.reload_clock + .01)
	assert(battle.rounds[battle.REVOLVER] == original)
	assert(battle.inventory.reserve_count(battle.REVOLVER) == 14)

	assert(Templates.choose("knife", 0) == "brawler")
	assert(Templates.choose("pistol", 9) != Templates.choose("pistol", 10))
	for key in Templates.TEMPLATES:
		assert(Templates.TEMPLATES[key].stats.size() == Profile.NAMES.size())
		var rest := Templates.shot_spread(key, 0.0, 0)
		var walk := Templates.shot_spread(key, 1.0, 0)
		var run := Templates.shot_spread(key, 2.0, 0)
		assert(rest < walk and walk < run)
		assert(Templates.shot_spread(key, 0.0, 1) > rest)
	assert(Templates.shot_spread("lookout", 2.0, 0) > Templates.shot_spread("taxi_crew", 2.0, 0))

	var menu := InputEventKey.new()
	menu.keycode = KEY_F10
	menu.pressed = true
	battle._unhandled_key_input(menu)
	await wait_for_scene(Chapter.TITLE_SCENE)
	assert(not current_scene.buttons[1].disabled)
	current_scene.activate(1)
	await wait_for_scene("res://scenes/upper_ridge.tscn")
	battle = current_scene.encounter
	assert(battle.slot == battle.REVOLVER and battle.inventory.reserve_count(battle.REVOLVER) == 14)
	Chapter.reset(self)
	print("Preparation smoke: title routing, allocated stats, carried revolver, audio, reload, continue, and looter profiles.")
	quit()
