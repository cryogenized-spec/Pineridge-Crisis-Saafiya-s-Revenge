extends CanvasLayer

signal escaped
signal overwhelmed

var balance := preload("res://balance/jacobs_house.tres")
var panel: Panel
var meter: ProgressBar
var detail: Label
var holders := 0
var progress := 0.0
var time_left := 0.0

func _ready() -> void:
	layer = 18
	panel = Panel.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -203
	panel.offset_right = 203
	panel.offset_top = 102
	panel.offset_bottom = 195
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", style(Color("#201b27"), Color("#c49276")))
	detail = Label.new()
	detail.position = Vector2(16, 12)
	detail.size = Vector2(374, 29)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.add_theme_font_size_override("font_size", 15)
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(detail)
	meter = ProgressBar.new()
	meter.position = Vector2(24, 53)
	meter.size = Vector2(358, 18)
	meter.max_value = 1.0
	meter.step = 0.0
	meter.show_percentage = false
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.add_theme_stylebox_override("background", style(Color("#121019"), Color("#6b5862")))
	meter.add_theme_stylebox_override("fill", style(Color("#e5aa89"), Color("#f6cfab")))
	panel.add_child(meter)
	panel.hide()

func style(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	return box

func start() -> void:
	holders = 1
	progress = balance.starting_progress
	time_left = balance.single_seconds
	panel.show()
	refresh()

func reinforce() -> void:
	holders = 2
	time_left = minf(time_left, balance.double_seconds)
	refresh()

func active() -> bool:
	return holders > 0

func cancel() -> void:
	holders = 0
	panel.hide()

func press() -> void:
	if not active():
		return
	progress = minf(1.0, progress + (balance.single_gain if holders == 1 else balance.double_gain))
	refresh()
	if progress >= 1.0:
		cancel()
		escaped.emit()

func advance(delta: float) -> void:
	if not active():
		return
	progress = maxf(0.0, progress - delta * (balance.single_decay if holders == 1 else balance.double_decay))
	time_left -= delta
	refresh()
	if time_left <= 0.0:
		cancel()
		overwhelmed.emit()

func refresh() -> void:
	detail.text = "HELD BY %d  ·  TAP LEFT CLICK TO BREAK FREE" % holders
	meter.value = progress
