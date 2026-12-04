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

func move_pointer(x: float, button: Button) -> void:
	var mouse := InputEventMouseMotion.new()
	mouse.position = Vector2(x, button.get_global_rect().get_center().y)
	root.push_input(mouse, true)

func confirm() -> void:
	for down in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		key.pressed = down
		root.push_input(key, true)

func run() -> void:
	assert(change_scene_to_file(Chapter.TITLE_SCENE) == OK)
	await wait_for_scene(Chapter.TITLE_SCENE)
	var title: Control = current_scene
	assert(title.buttons.size() == 5 and title.buttons[1].disabled)
	title.move_selection(1)
	assert(title.selection == 2)
	move_pointer(title.size.x - 4.0, title.buttons[1])
	assert(title.selection == 2)
	move_pointer(title.size.x - 4.0, title.buttons[0])
	assert(title.selection == 0 and title.prep == null)
	confirm()
	assert(title.prep.visible)
	var prep: Control = title.prep
	assert(prep.turnaround_button.text.contains("Saafiya"))
	prep.open_turnaround()
	assert(prep.is_turnaround_open())
	var viewer: Control = prep.turnaround
	var painted_actor: Node = viewer.get("hero_actor")
	assert(painted_actor.get("hero") and painted_actor.call("has_hero_atlases"))
	assert(viewer.get("heading_index") == 0)
	assert(viewer.get("show_prototype"))
	assert((viewer.get("prototype_tile") as AtlasTexture).region == Rect2(0,0,128,128))
	viewer.call("rotate_heading", 1)
	assert(viewer.get("heading_index") == 1)
	assert((viewer.get("prototype_tile") as AtlasTexture).region == Rect2(128,0,128,128))
	viewer.call("toggle_sprite_source")
	assert(not viewer.get("show_prototype"))
	viewer.call("toggle_sprite_source")
	assert(viewer.get("show_prototype"))
	viewer.call("face_front")
	assert(viewer.get("heading_index") == 0)
	viewer.call("close_preview")
	assert(not prep.is_turnaround_open())
	assert(not prep.use_prerender_idle)
	prep.toggle_prerender_idle()
	assert(prep.use_prerender_idle)
	var start_scale: float = title.profile.arcade_precision_scale()
	var add: Button = prep.stat_buttons[Profile.MARKSMANSHIP]
	var undo: Button = prep.refund_buttons[Profile.MARKSMANSHIP]
	assert(undo.disabled and prep.stats == Profile.BASE and prep.points == 5)
	move_pointer(prep.panel.position.x + prep.panel.size.x * .32, add)
	assert(prep.detail_selection == add and prep.points == 5)
	confirm()
	assert(title.profile.arcade_precision_scale() < start_scale)
	assert(prep.stats[Profile.MARKSMANSHIP] == 31 and prep.points == 4 and not undo.disabled)
	move_pointer(undo.get_global_rect().get_center().x, undo)
	assert(prep.detail_selection == undo)
	confirm()
	confirm()
	assert(prep.stats == Profile.BASE and prep.points == 5 and undo.disabled)
	move_pointer(add.get_global_rect().get_center().x, add)
	confirm()
	move_pointer(4.0, prep.buttons[1])
	assert(prep.selection == 1 and prep.page == "attributes")
	confirm()
	assert(prep.page == "loadout")
	prep.toggle_sidearm()
	assert(prep.use_revolver)
	move_pointer(4.0, prep.buttons[0])
	confirm()
	await wait_for_scene("res://scenes/upper_ridge.tscn")
	assert(current_scene.scene_file_path.ends_with("upper_ridge.tscn"))
	var battle: Node = current_scene.encounter
	assert(battle.avatar.prerender_idle)
	assert(battle.avatar.can_show_prerender_idle())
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
	assert(battle.avatar.prerender_idle)
	assert(battle.slot == battle.REVOLVER and battle.inventory.reserve_count(battle.REVOLVER) == 14)
	Chapter.reset(self)
	print("Preparation smoke: title routing, Saafiya viewer, allocated stats, carried revolver, audio, reload, continue, and looter profiles.")
	quit()
