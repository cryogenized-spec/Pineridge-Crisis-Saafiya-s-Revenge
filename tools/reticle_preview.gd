extends Control
## Run the adjacent scene from the Godot editor or with --path.
const Accuracy := preload("res://scripts/weapon_accuracy.gd")
const Cursor := preload("res://scripts/weapon_reticle.gd")

var accuracy := Accuracy.new()
var weapons := ["beretta_84fs", "sw_revolver_engraved", "pump_shotgun", "norinco_akm"]
var weapon := "beretta_84fs"
var motion := 0
var mode := Cursor.Mode.TARGET
var reload_left := 0.0
var dexterity: HSlider
var fatigue: HSlider
var crouch: CheckButton
var reading: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	panel.position = Vector2(20, 20)
	panel.custom_minimum_size = Vector2(320, 0)
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	panel.add_child(column)
	var title := Label.new()
	title.text = "Weapon reticle preview"
	title.add_theme_font_size_override("font_size", 22)
	column.add_child(title)
	var help := Label.new()
	help.text = "Move the pointer outside this panel to preview."
	column.add_child(help)
	var selection := OptionButton.new()
	for label in ["Pistol", "Revolver", "Shotgun", "Kalashnikov"]:
		selection.add_item(label)
	selection.item_selected.connect(func(index: int) -> void: weapon = weapons[index])
	column.add_child(selection)
	var gait := OptionButton.new()
	for label in ["Standing", "Walking", "Running"]:
		gait.add_item(label)
	gait.item_selected.connect(func(index: int) -> void: motion = index)
	column.add_child(gait)
	dexterity = add_slider(column, "Dexterity", 3.0, 10.0, 1.0)
	fatigue = add_slider(column, "Fatigue", 0.0, 1.0, 0.05)
	crouch = CheckButton.new()
	crouch.text = "Crouched"
	column.add_child(crouch)
	var states := HBoxContainer.new()
	column.add_child(states)
	add_button(states, "Shot", simulate_shot)
	add_button(states, "Reload", simulate_reload)
	add_button(states, "Unavailable", toggle_blocked)
	reading = Label.new()
	column.add_child(reading)
	var cursor := Cursor.new()
	cursor.read_spread = current_spread
	cursor.read_family = func() -> String: return Accuracy.WEAPONS[weapon].family
	cursor.state = func() -> int: return mode
	add_child(cursor)

func add_slider(parent: Control, title: String, low: float, high: float, step: float) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	var label := Label.new()
	label.text = "%s  %s" % [title, low]
	slider.value_changed.connect(func(value: float) -> void: label.text = "%s  %s" % [title, value])
	parent.add_child(label)
	parent.add_child(slider)
	return slider

func add_button(parent: Control, title: String, action: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.pressed.connect(action)
	parent.add_child(button)

func current_spread() -> float:
	return accuracy.spread(weapon, int(dexterity.value), crouch.button_pressed, fatigue.value)

func simulate_shot() -> void:
	mode = Cursor.Mode.TARGET
	reload_left = 0.0
	accuracy.fired(weapon)

func simulate_reload() -> void:
	mode = Cursor.Mode.RELOADING
	reload_left = 2.3

func toggle_blocked() -> void:
	reload_left = 0.0
	mode = Cursor.Mode.TARGET if mode == Cursor.Mode.UNAVAILABLE else Cursor.Mode.UNAVAILABLE

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if mode == Cursor.Mode.TARGET:
			simulate_shot()

func _process(delta: float) -> void:
	accuracy.advance(delta, motion)
	if reload_left > 0.0:
		reload_left = maxf(0.0, reload_left - delta)
		if reload_left == 0.0:
			mode = Cursor.Mode.TARGET
	reading.text = "Current spread   %.2f°" % rad_to_deg(current_spread())
