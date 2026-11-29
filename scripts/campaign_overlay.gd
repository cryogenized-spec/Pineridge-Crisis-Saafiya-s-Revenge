extends CanvasLayer

signal continue_requested
signal redo_requested
signal title_requested
signal resumed

enum Mode { PLAYING, PAUSED, COLLAPSING, GROWL, GAME_OVER }
const Display := preload("res://scripts/campaign_display.gd")
const MenuRows := preload("res://scripts/menu_rows.gd")
const DEFEAT_ART := preload("res://assets/ui/game_over/saafiya_has_died.png")
const CRY := preload("res://assets/audio/death_cry.ogg")
const GROWL := preload("res://assets/audio/death_growl.ogg")
const REVEAL_DELAY := 0.30
const INK := Color("#1f111c")
const CREAM := Color("#f4dcbf")
const TRIM := Color("#83504e")

var can_pause: Callable
var mode := Mode.PLAYING
var collapse_done := false
var cry_done := false
var reveal_left := 0.0
var display: Display
var voice: AudioStreamPlayer
var pause_screen: Control
var defeat_screen: Control
var pause_buttons: Array[Button] = []
var continue_button: Button
var redo_button: Button

func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	voice = AudioStreamPlayer.new()
	voice.finished.connect(on_cry_finished)
	add_child(voice)
	create_pause_screen()
	create_defeat_screen()
	display = get_node_or_null("/root/CampaignDisplay") as Display
	if display != null:
		display.fullscreen_exited.connect(pause)

func pause() -> void:
	if mode != Mode.PLAYING or get_tree().paused or not can_pause.call():
		return
	mode = Mode.PAUSED
	get_tree().paused = true
	pause_screen.show()
	pause_buttons[0].grab_focus()

func resume() -> void:
	if mode != Mode.PAUSED:
		return
	pause_screen.hide()
	mode = Mode.PLAYING
	get_tree().paused = false
	resumed.emit()

func start_death() -> void:
	if mode != Mode.PLAYING:
		return
	mode = Mode.COLLAPSING
	voice.stream = CRY
	voice.volume_db = -7.0
	voice.play()

func on_cry_finished() -> void:
	if mode != Mode.COLLAPSING:
		return
	cry_done = true
	begin_growl_if_ready()

func on_collapse_finished() -> void:
	if mode != Mode.COLLAPSING:
		return
	collapse_done = true
	begin_growl_if_ready()

func begin_growl_if_ready() -> void:
	if mode != Mode.COLLAPSING or not collapse_done or not cry_done:
		return
	mode = Mode.GROWL
	voice.stream = GROWL
	voice.volume_db = -11.0
	voice.play()
	reveal_left = REVEAL_DELAY
	get_tree().paused = true

func _process(delta: float) -> void:
	if mode != Mode.GROWL:
		return
	reveal_left -= delta
	if reveal_left > 0.0:
		return
	mode = Mode.GAME_OVER
	defeat_screen.modulate.a = 0.0
	defeat_screen.show()
	defeat_screen.create_tween().tween_property(defeat_screen, "modulate:a", 1.0, 0.32)
	continue_button.grab_focus()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and mode == Mode.PAUSED:
		var index := MenuRows.button_at(event.position.y, pause_buttons)
		if index >= 0:
			pause_buttons[index].grab_focus()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_ESCAPE:
		if mode == Mode.PAUSED and (display == null or not display.just_exited_fullscreen()):
			resume()
		elif mode == Mode.PLAYING:
			pause()
		if mode != Mode.PLAYING or not get_tree().paused:
			get_viewport().set_input_as_handled()
	elif mode == Mode.GAME_OVER and event.keycode in [KEY_LEFT, KEY_RIGHT]:
		var target := redo_button if continue_button.has_focus() else continue_button
		target.grab_focus()
		get_viewport().set_input_as_handled()

func create_root(shade: Color) -> ColorRect:
	var panel := ColorRect.new()
	panel.color = shade
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.hide()
	return panel

func create_pause_screen() -> void:
	pause_screen = create_root(Color(0.05, 0.025, 0.055, .84))
	var center := CenterContainer.new()
	pause_screen.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 265
	column.add_theme_constant_override("separation", 12)
	center.add_child(column)
	var title := Label.new()
	title.text = "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", CREAM)
	title.add_theme_font_size_override("font_size", 34)
	column.add_child(title)
	pause_buttons.append(add_button(column, "Resume", resume))
	pause_buttons.append(add_button(column, "Title Menu", func() -> void: title_requested.emit()))

func create_defeat_screen() -> void:
	defeat_screen = create_root(Color("#100b12"))
	var picture := TextureRect.new()
	picture.texture = DEFEAT_ART
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	defeat_screen.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	defeat_screen.add_child(row)
	row.anchor_left = 0
	row.anchor_right = 1
	row.anchor_top = .84
	row.anchor_bottom = .95
	continue_button = add_button(row, "Continue", func() -> void: continue_requested.emit())
	continue_button.tooltip_text = "Restart this screen from its entrance"
	redo_button = add_button(row, "Redo Stage", func() -> void: redo_requested.emit())
	redo_button.tooltip_text = "Return to the first screen with your original loadout"

func add_button(parent: Container, label: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(168, 46)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_font_size_override("font_size", 19)
	var panel := StyleBoxFlat.new()
	panel.bg_color = INK
	panel.border_color = TRIM
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(4)
	button.add_theme_stylebox_override("normal", panel)
	var focus := panel.duplicate() as StyleBoxFlat
	focus.bg_color = Color("#41222b")
	focus.border_color = Color("#c88065")
	for state in ["focus", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, focus)
	parent.add_child(button)
	button.mouse_entered.connect(button.grab_focus)
	button.pressed.connect(action)
	return button
