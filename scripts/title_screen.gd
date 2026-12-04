extends Control

const ART := preload("res://assets/ui/title_screen/saafiya_neon_aftermath.png")
const ROSE := preload("res://assets/ui/title_screen/black_rose.png")
const PREP_SCENE := preload("res://scenes/before_the_storm.tscn")
const EXTRAS := preload("res://scenes/sprite_kit_review.tscn")
const ChapterState := preload("res://scripts/chapter_state.gd")
const RPG := preload("res://scripts/rpg_profile.gd")
const MenuRows := preload("res://scripts/menu_rows.gd")
const LABELS := ["New Game", "Continue", "Options", "Extras", "Exit"]
const ROWS := [.535, .608, .675, .740, .802]

var art_area := Rect2()
var buttons: Array[Button] = []
var selection := 0
var profile := RPG.new()
var prep: Control
var options: ColorRect
var extras: CanvasLayer
var leaving := false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for index in range(LABELS.size()):
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = LABELS[index]
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		b.disabled = index == 1 and continue_scene().is_empty()
		b.pressed.connect(activate.bind(index))
		add_child(b)
		buttons.append(b)
	resized.connect(relayout)
	relayout()

func relayout() -> void:
	art_area = Rect2(Vector2.ZERO, size)
	for index in range(buttons.size()):
		var row := row_rect(index)
		buttons[index].position = row.position
		buttons[index].size = row.size
	queue_redraw()

func row_rect(index: int) -> Rect2:
	return Rect2(art_area.position + Vector2(.193, ROWS[index] - .026) * art_area.size,
		Vector2(.19, .052) * art_area.size)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#100b15"))
	draw_texture_rect(ART, art_area, false)
	var row := row_rect(selection)
	var rose_size := Vector2.ONE * art_area.size.x * .064
	rose_size.y *= float(ROSE.get_height()) / ROSE.get_width()
	draw_texture_rect(ROSE, Rect2(Vector2(row.position.x - rose_size.x - 3, row.get_center().y - rose_size.y * .5),
		rose_size), false)

func continue_scene() -> String:
	var scene: String = get_tree().root.get_meta(ChapterState.CONTINUE_SCENE_KEY, "")
	if not get_tree().root.has_meta(ChapterState.SAVE_KEY) or not ResourceLoader.exists(scene):
		return ""
	return scene

func select(index: int) -> void:
	if index < 0 or index >= buttons.size() or buttons[index].disabled:
		return
	selection = index
	queue_redraw()

func move_selection(direction: int) -> void:
	var next := posmod(selection + direction, LABELS.size())
	while buttons[next].disabled:
		next = posmod(next + direction, LABELS.size())
	select(next)

func activate(index: int) -> void:
	if leaving or buttons[index].disabled:
		return
	select(index)
	match index:
		0: show_preparation()
		1:
			var scene := continue_scene()
			if not scene.is_empty():
				leaving = get_tree().change_scene_to_file(scene) == OK
		2: show_options()
		3:
			extras = EXTRAS.instantiate()
			extras.close_requested.connect(close_extras)
			add_child(extras)
		4:
			if OS.has_feature("web"):
				show_options(true)
			else:
				get_tree().quit()

func show_preparation() -> void:
	profile = RPG.new()
	profile.changed.connect(refresh_preparation)
	prep = PREP_SCENE.instantiate()
	add_child(prep)
	prep.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prep.start_requested.connect(start_mission)
	prep.settings_requested.connect(show_options)
	prep.exit_requested.connect(close_preparation)
	prep.allocate_requested.connect(profile.allocate)
	prep.refund_requested.connect(profile.refund_preparation_point)
	prep.set_journal_entry(0, "Follow the road through Upper Pineridge toward the mall district.")
	refresh_preparation()

func refresh_preparation() -> void:
	if is_instance_valid(prep):
		prep.set_character(profile.stats, profile.points, [
			"—", "South Africa", "Civilian", "Left", "%02d" % profile.level,
			"%d / %d" % [profile.xp, RPG.XP_PER_LEVEL], "Unknown"
		])

func close_preparation() -> void:
	prep.queue_free()
	prep = null

func close_extras() -> void:
	extras.queue_free()
	extras = null

func start_mission() -> void:
	if leaving:
		return
	ChapterState.reset(get_tree())
	get_tree().root.set_meta(ChapterState.PREP_KEY, {"profile":profile.snapshot(), "revolver":prep.use_revolver, "prerender_idle":prep.use_prerender_idle})
	leaving = get_tree().change_scene_to_file(ChapterState.FIRST_SCREEN) == OK

func show_options(exit_message := false) -> void:
	if is_instance_valid(options):
		return
	if is_instance_valid(prep):
		prep.set_process_input(false)
		prep.set_process_unhandled_key_input(false)
	options = ColorRect.new()
	options.color = Color(0.055, .032, .065, .95)
	add_child(options)
	options.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	options.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 300
	column.add_theme_constant_override("separation", 12)
	center.add_child(column)
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 24)
	label.text = "Close this tab to exit" if exit_message else "Options"
	column.add_child(label)
	if not exit_message:
		var master := AudioServer.get_bus_index("Master")
		var volume := HSlider.new()
		volume.min_value = -36
		volume.max_value = 0
		volume.step = 1
		volume.value = AudioServer.get_bus_volume_db(master)
		volume.value_changed.connect(func(value: float) -> void: AudioServer.set_bus_volume_db(master, value))
		var sound := Label.new()
		sound.text = "Master volume"
		column.add_child(sound)
		column.add_child(volume)
		var help := Label.new()
		help.text = "F10 returns to the title during a mission."
		column.add_child(help)
	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(close_options)
	column.add_child(back)
	back.grab_focus()

func close_options() -> void:
	options.queue_free()
	options = null
	if is_instance_valid(prep):
		prep.set_process_input(true)
		prep.set_process_unhandled_key_input(true)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if not (is_instance_valid(prep) or is_instance_valid(options) or is_instance_valid(extras)):
			select(MenuRows.button_at(event.position.y, buttons))
		return
	if not (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		return
	if is_instance_valid(prep) and prep.is_turnaround_open():
		# The character viewer handles Escape without closing preparation.
		return
	if is_instance_valid(options):
		close_options()
	elif is_instance_valid(prep):
		close_preparation()
	else:
		return
	get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if is_instance_valid(prep) or is_instance_valid(options) or is_instance_valid(extras):
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_UP: move_selection(-1)
		KEY_DOWN: move_selection(1)
		KEY_ENTER, KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			activate(selection)
			return
		_: return
	get_viewport().set_input_as_handled()
