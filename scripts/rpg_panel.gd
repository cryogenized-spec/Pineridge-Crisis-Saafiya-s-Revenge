extends CanvasLayer

const Profile := preload("res://scripts/rpg_profile.gd")
const MenuRows := preload("res://scripts/menu_rows.gd")
const DETAILS := ["Physical capacity", "Fatigue resistance", "Movement", "Awareness", "Resolve", "Arcade proficiency", "Coordination", "Concealment", "Dialogue", "Presence"]
var profile: Profile
var open := false
var background: ColorRect
var summary: Label
var rows: Array[Label] = []
var buttons: Array[Button] = []
var menu_buttons: Array[Button] = []

func _ready() -> void:
	layer = 22
	background = ColorRect.new()
	background.color = Color("#140f18dc")
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	background.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -285
	panel.offset_right = 285
	panel.offset_top = -310
	panel.offset_bottom = 310
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#231c28")
	frame.border_color = Color("#a47d64")
	frame.set_border_width_all(1)
	frame.set_corner_radius_all(6)
	frame.content_margin_left = 28
	frame.content_margin_right = 28
	frame.content_margin_top = 22
	frame.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel",frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",6)
	panel.add_child(column)
	var title := Label.new()
	title.text = "SAAFIYA  /  CHARACTER"
	title.add_theme_font_size_override("font_size",25)
	column.add_child(title)
	summary = Label.new()
	column.add_child(summary)
	for i in range(Profile.NAMES.size()):
		var row := HBoxContainer.new()
		column.add_child(row)
		var name_chip := Label.new()
		name_chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_chip.add_theme_font_size_override("font_size",16)
		row.add_child(name_chip)
		rows.append(name_chip)
		var add_point := Button.new()
		add_point.text = "+ 1"
		add_point.custom_minimum_size = Vector2(67,32)
		add_point.pressed.connect(profile.allocate.bind(i))
		row.add_child(add_point)
		buttons.append(add_point)
	menu_buttons.assign(buttons)
	var close := Button.new()
	close.text = "Tab  ·  Back"
	close.pressed.connect(toggle)
	column.add_child(close)
	menu_buttons.append(close)
	profile.changed.connect(refresh)
	background.hide()
	refresh()

func toggle() -> void:
	open = not open
	background.visible = open
	refresh()

func _input(event: InputEvent) -> void:
	if open and event is InputEventMouseMotion:
		var index := MenuRows.button_at(event.position.y, menu_buttons)
		if index >= 0:
			menu_buttons[index].grab_focus()
		return
	if not open or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode in [KEY_TAB, KEY_Q]:
		toggle()
		get_viewport().set_input_as_handled()
	elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
		profile.allocate(event.keycode - KEY_1)
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_0:
		profile.allocate(9)
		get_viewport().set_input_as_handled()

func refresh() -> void:
	var point_label := "point" if profile.points == 1 else "points"
	summary.text = "Level %d    •    %d / %d XP    •    %d stat %s" % [profile.level,profile.xp,Profile.XP_PER_LEVEL,profile.points,point_label]
	for i in range(rows.size()):
		rows[i].text = "%s  %d    ·    %s" % [Profile.NAMES[i],profile.stats[i],DETAILS[i]]
		buttons[i].disabled = profile.points <= 0 or profile.stats[i] >= Profile.MAX_STAT
