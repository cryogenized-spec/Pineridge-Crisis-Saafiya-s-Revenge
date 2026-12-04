extends Control
## Before the Storm character viewer. Reuses the playable Actor and active painted atlases.
## This is the actual overhead 2D sprite, not a simulated 3D model or a portrait.
signal closed

const Actor = preload("res://scripts/actor.gd")
const BLENDER_3D := preload("res://art_prototypes/saafiya/blender_eight_way/saafiya-turn-eight.png")
const DIRECTIONS := [
	"Front  ·  South", "Southwest", "Left  ·  West", "Northwest",
	"Back  ·  North", "Northeast", "Right  ·  East", "Southeast"
]

var heading_index := 0
var hero_actor: Actor
var prototype_sprite: TextureRect
var prototype_tile := AtlasTexture.new()
var source_button: Button
var show_prototype := true
var heading_label: Label
var instructions: Label
var source_label: Label
var title_label: Label
var left_button: Button
var right_button: Button
var front_button: Button
var close_button: Button
var drag_area: Control
var dragging := false
var drag_distance := 0.0
var card := Rect2()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	hero_actor = Actor.new()
	hero_actor.hero = true
	add_child(hero_actor)
	# Starting in the front-facing (south) bearing, with Saafiya's campaign Beretta pose.
	hero_actor.set_gear_pose(0, 0, PI / 2.0)
	prototype_sprite = TextureRect.new()
	prototype_tile.atlas = BLENDER_3D
	prototype_sprite.texture = prototype_tile
	prototype_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	prototype_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	prototype_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	prototype_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(prototype_sprite)
	hero_actor.visible = not show_prototype

	drag_area = Control.new()
	drag_area.mouse_filter = Control.MOUSE_FILTER_STOP
	drag_area.gui_input.connect(on_drag_area_input)
	add_child(drag_area)

	title_label = make_label("SAAFIYA  /  CHARACTER VIEW", 26, Color("#e7c5d1"))
	heading_label = make_label("", 20, Color("#f2e0d4"))
	instructions = make_label("←  /  → rotate     ·     scroll wheel or drag     ·     Esc close", 14, Color("#bba8c3"))
	source_label = make_label("", 13, Color("#a08caa"))

	left_button = make_button("◀  Turn left", rotate_heading.bind(-1))
	right_button = make_button("Turn right  ▶", rotate_heading.bind(1))
	front_button = make_button("Face front", face_front)
	source_button = make_button("Show painted sprite", toggle_sprite_source)
	close_button = make_button("Close  ×", close_preview)

	resized.connect(relayout)
	relayout()
	update_heading()

func make_label(copy: String, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = copy
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	add_child(label)
	return label

func make_button(copy: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = copy
	button.focus_mode = Control.FOCUS_NONE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#312139")
	style.border_color = Color("#84618a")
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	button.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#53315d")
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_color_override("font_color", Color("#ecd8e7"))
	button.pressed.connect(action)
	add_child(button)
	return button

func relayout() -> void:
	var padding := minf(36.0, size.x * .045)
	card = Rect2(Vector2(size.x * .13, size.y * .075),
		Vector2(size.x * .74, size.y * .85))
	var scale_factor := minf(size.x / 1280.0, size.y / 720.0)
	hero_actor.position = Vector2(card.get_center().x, card.position.y + card.size.y * .49)
	hero_actor.scale = Vector2.ONE * clampf(7.0 * scale_factor, 2.3, 10.0)
	var px := Actor.DISPLAY_SIZE * clampf(7.0 * scale_factor, 2.3, 10.0)
	prototype_sprite.position = hero_actor.position - Vector2.ONE * px * .5
	prototype_sprite.size = Vector2.ONE * px
	drag_area.position = Vector2(card.position.x + padding, card.position.y + card.size.y * .16)
	drag_area.size = Vector2(card.size.x - padding * 2, card.size.y * .59)
	title_label.position = Vector2(card.position.x, card.position.y + 18.0 * scale_factor)
	title_label.size = Vector2(card.size.x, 48.0 * scale_factor)
	heading_label.position = Vector2(card.position.x, card.position.y + card.size.y * .745)
	heading_label.size = Vector2(card.size.x, 37.0 * scale_factor)
	instructions.position = Vector2(card.position.x, card.position.y + card.size.y * .925)
	instructions.size = Vector2(card.size.x, 28.0 * scale_factor)
	source_label.position = Vector2(card.position.x, card.position.y + card.size.y * .13)
	source_label.size = Vector2(card.size.x, 27.0 * scale_factor)
	var row_y := card.position.y + card.size.y * .833
	var gap := 10.0 * scale_factor
	var bw := minf(170.0 * scale_factor, card.size.x * .25)
	var bh := 38.0 * scale_factor
	var center_x := card.get_center().x
	left_button.position = Vector2(center_x - bw * 1.5 - gap, row_y)
	right_button.position = Vector2(center_x + bw * .5 + gap, row_y)
	front_button.position = Vector2(center_x - bw * .5, row_y)
	for button in [left_button, right_button, front_button]:
		button.size = Vector2(bw, bh)
	source_button.position = Vector2(card.get_center().x - 130.0 * scale_factor, card.position.y + card.size.y * .20)
	source_button.size = Vector2(260.0 * scale_factor, 36.0 * scale_factor)
	close_button.position = Vector2(card.end.x - 132.0 * scale_factor, card.position.y + 16.0 * scale_factor)
	close_button.size = Vector2(110.0 * scale_factor, 34.0 * scale_factor)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.019, 0.052, .96))
	draw_rect(card, Color("#19121e"))
	draw_rect(card, Color("#88617e"), false, 2.0)
	var inner := card.grow(-12.0)
	draw_rect(inner, Color("#281a30"), false, 1.0)
	var origin := Vector2(card.get_center().x, card.position.y + card.size.y * .49)
	draw_circle(origin, minf(card.size.x * .27, card.size.y * .31), Color("#24162b"))
	draw_arc(origin, minf(card.size.x * .27, card.size.y * .31),
		0.0, TAU, 80, Color("#513351"), 1.0, true)

func update_heading() -> void:
	var facing := PI / 2.0 + float(heading_index) * TAU / 8.0
	hero_actor.set_gear_pose(0, 0, facing)
	prototype_tile.region = Rect2((heading_index % 4) * 128, (heading_index / 4) * 128, 128, 128)
	heading_label.text = "%s     (%d / 8)" % [DIRECTIONS[heading_index], heading_index + 1]
	source_label.text = "Blender 3D static prototype · artwork not final" if show_prototype else "Current painted in-game sprite · overhead 2D view"

func toggle_sprite_source() -> void:
	show_prototype = not show_prototype
	prototype_sprite.visible = show_prototype
	hero_actor.visible = not show_prototype
	source_button.text = "Show painted sprite" if show_prototype else "Show Blender 3D prototype"
	update_heading()

func rotate_heading(steps: int) -> void:
	heading_index = posmod(heading_index + steps, DIRECTIONS.size())
	update_heading()

func face_front() -> void:
	heading_index = 0
	update_heading()

func on_drag_area_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		drag_distance = 0.0
		drag_area.accept_event()
	elif event is InputEventMouseMotion and dragging:
		drag_distance += event.relative.x
		while absf(drag_distance) >= 45.0:
			var step := 1 if drag_distance > 0.0 else -1
			rotate_heading(step)
			drag_distance -= 45.0 * float(step)
		drag_area.accept_event()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				close_preview()
			KEY_LEFT, KEY_A:
				rotate_heading(-1)
			KEY_RIGHT, KEY_D:
				rotate_heading(1)
			KEY_HOME:
				face_front()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			rotate_heading(-1)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			rotate_heading(1)
			get_viewport().set_input_as_handled()

func close_preview() -> void:
	# queue_free() waits until frame end; release input immediately so preparation
	# can handle a follow-up keypress or click in the very same frame.
	set_process_input(false)
	set_process_unhandled_key_input(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	closed.emit()
	queue_free()
