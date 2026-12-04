extends Control
## Isolated art review only. These static Blender frames are not campaign-ready.
## Genuine eight-angle 128px renders in [South, SW, W, NW, North, NE, E, SE].
const SHEET := preload("res://art_prototypes/saafiya/blender_eight_way/saafiya-turn-eight.png")
const LABELS := [
	"South / FRONT", "Southwest / FRONT QUARTER",
	"West / LEFT PROFILE", "Northwest / REAR QUARTER",
	"North / BACK", "Northeast / REAR QUARTER",
	"East / RIGHT PROFILE", "Southeast / FRONT QUARTER"
]
const CELL := 128
var bearing_index := 0
var preview: TextureRect
var tile := AtlasTexture.new()
var caption: Label

func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color("#1c1425")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	
	var heading := Label.new()
	heading.text = "SAAFIYA / 3D-RENDERED SPRITE PROTOTYPE"
	heading.position = Vector2(90, 24)
	heading.size = Vector2(1080, 60)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 28)
	add_child(heading)
	
	var warning := Label.new()
	warning.text = "Visual quality NOT approved. Static eight-angle QA — does not alter gameplay."
	warning.position = Vector2(90, 94)
	warning.size = Vector2(1080, 35)
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning.add_theme_font_size_override("font_size", 15)
	add_child(warning)
	
	preview = TextureRect.new()
	preview.position = Vector2(400, 132)
	preview.size = Vector2(480, 420)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(preview)
	
	caption = Label.new()
	caption.position = Vector2(300, 563)
	caption.size = Vector2(680, 36)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 19)
	add_child(caption)
	
	add_button("◀ Previous", Vector2(360, 617), turn.bind(-1))
	add_button("Next ▶", Vector2(760, 617), turn.bind(1))
	add_button("Return to title", Vector2(543, 660), return_to_title)
	select_bearing(0)

func add_button(text_value: String, at: Vector2, action: Callable) -> void:
	var button := Button.new()
	button.text = text_value
	button.position = at
	button.size = Vector2(180, 36)
	button.pressed.connect(action)
	add_child(button)

func select_bearing(number: int) -> void:
	bearing_index = posmod(number, LABELS.size())
	tile.atlas = SHEET
	tile.region = Rect2(Vector2((bearing_index % 4) * CELL, (bearing_index / 4) * CELL), Vector2.ONE * CELL)
	preview.texture = tile
	caption.text = "%s   (%d of 8)" % [LABELS[bearing_index], bearing_index + 1]

func turn(direction: int) -> void:
	select_bearing(bearing_index + direction)

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_LEFT:
			turn(-1)
		KEY_RIGHT:
			turn(1)
		KEY_ESCAPE:
			return_to_title()
		_:
			return
	get_viewport().set_input_as_handled()

func return_to_title() -> void:
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
