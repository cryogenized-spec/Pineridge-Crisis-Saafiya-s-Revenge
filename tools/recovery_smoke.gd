extends SceneTree

const Chapter := preload("res://scripts/chapter_state.gd")
const Overlay := preload("res://scripts/campaign_overlay.gd")
const Profile := preload("res://scripts/rpg_profile.gd")
const SECOND_SCREEN := "res://scenes/house_one.tscn"

func _initialize() -> void:
	call_deferred("run")

func wait_for_screen(path: String) -> void:
	for frame in range(10):
		await process_frame
		if is_instance_valid(current_scene) and current_scene.scene_file_path == path:
			return
	assert(false, "The requested screen did not open")

func press_key(code: Key) -> void:
	for down in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = down
		root.push_input(key, true)

func move_pointer(at: Vector2) -> void:
	var mouse := InputEventMouseMotion.new()
	mouse.position = at
	root.push_input(mouse, true)

func go_through_death(battle: Node, cry_first: bool) -> void:
	var menu: CanvasLayer = battle.campaign_overlay
	battle.player_invincible = 0.0
	assert(battle.hurt_player(Vector2.LEFT, battle.player_hp))
	assert(menu.mode == Overlay.Mode.COLLAPSING and battle.avatar.defeat_elapsed == 0.0)
	assert(menu.voice.stream == Overlay.CRY and not menu.defeat_screen.visible)
	if cry_first:
		menu.on_cry_finished()
		assert(menu.mode == Overlay.Mode.COLLAPSING and not paused)
	battle._physics_process(0.35)
	assert(menu.mode == Overlay.Mode.COLLAPSING and not menu.collapse_done)
	battle._physics_process(0.9)
	assert(menu.collapse_done)
	if not cry_first:
		assert(menu.mode == Overlay.Mode.COLLAPSING)
		menu.on_cry_finished()
	assert(menu.mode == Overlay.Mode.GROWL and paused and menu.voice.stream == Overlay.GROWL)
	assert(not menu.defeat_screen.visible)
	menu._process(Overlay.REVEAL_DELAY + 0.01)
	assert(menu.mode == Overlay.Mode.GAME_OVER and menu.defeat_screen.visible)

func run() -> void:
	assert(ProjectSettings.get_setting("display/window/size/mode") == Window.MODE_FULLSCREEN)
	assert(ProjectSettings.get_setting("display/window/stretch/aspect") == "expand")
	var setup := Profile.new()
	setup.allocate(Profile.MARKSMANSHIP)
	root.set_meta(Chapter.PREP_KEY, {"profile":setup.snapshot(), "revolver":true})
	assert(change_scene_to_file(Chapter.FIRST_SCREEN) == OK)
	await wait_for_screen(Chapter.FIRST_SCREEN)
	var battle: Node = current_scene.encounter
	battle.set_physics_process(false)
	var menu: CanvasLayer = battle.campaign_overlay
	battle.toggle_inventory()
	press_key(KEY_ESCAPE)
	assert(paused and menu.pause_screen.visible and battle.inventory_open())
	await process_frame
	var title_button: Button = menu.pause_buttons[1]
	var resume_button: Button = menu.pause_buttons[0]
	move_pointer(Vector2(4.0, title_button.get_global_rect().get_center().y))
	assert(paused and title_button.has_focus())
	press_key(KEY_ESCAPE)
	assert(not paused and not menu.pause_screen.visible and battle.inventory_open())
	battle.toggle_inventory()
	battle.sheet.toggle()
	press_key(KEY_ESCAPE)
	assert(paused and battle.sheet.open)
	move_pointer(Vector2(4.0, resume_button.get_global_rect().get_center().y))
	assert(resume_button.has_focus())
	press_key(KEY_ENTER)
	assert(not paused and battle.sheet.open)
	battle.sheet.toggle()

	battle.inventory.cash_rand = 125
	battle.rounds[battle.REVOLVER] = 2
	battle.profile.allocate(Profile.MARKSMANSHIP)
	Chapter.store(self, battle)
	assert(change_scene_to_file(SECOND_SCREEN) == OK)
	await wait_for_screen(SECOND_SCREEN)
	battle = current_scene.encounter
	battle.set_physics_process(false)
	battle.inventory.cash_rand = 260
	go_through_death(battle, true)
	press_key(KEY_ENTER)
	await wait_for_screen(SECOND_SCREEN)
	battle = current_scene.encounter
	battle.set_physics_process(false)
	assert(not paused and battle.player_hp == 3 and battle.inventory.cash_rand == 125)
	assert(battle.rounds[battle.REVOLVER] == 2 and battle.profile.stats[Profile.MARKSMANSHIP] == 32)

	go_through_death(battle, false)
	battle.campaign_overlay.redo_button.pressed.emit()
	await wait_for_screen(Chapter.FIRST_SCREEN)
	battle = current_scene.encounter
	battle.set_physics_process(false)
	assert(not paused and battle.player_hp == 3 and battle.inventory.cash_rand == 0)
	assert(battle.slot == battle.REVOLVER and battle.rounds[battle.REVOLVER] == battle.KIT[battle.REVOLVER].size)
	assert(battle.profile.stats[Profile.MARKSMANSHIP] == 31)
	battle.player_invincible = 0.0
	assert(battle.hurt_player(Vector2.LEFT, battle.player_hp, true))
	battle._physics_process(1.2)
	assert(battle.ornate_hud.knockout_screen.visible and not battle.campaign_overlay.defeat_screen.visible)
	assert(battle.campaign_overlay.mode == Overlay.Mode.PLAYING)
	Chapter.reset(self)
	print("Recovery smoke: Escape pause, collapse and sound sequence, screen retry, full stage reset, and distinct knockout.")
	quit()
