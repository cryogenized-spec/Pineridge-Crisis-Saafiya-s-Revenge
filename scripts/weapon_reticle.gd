extends CanvasLayer
## Screen-space cursor. Gameplay supplies the spread and the active input state.
enum Mode { SYSTEM, TARGET, RELOADING, UNAVAILABLE }
const STYLE := {
	"pistol":{"gap":3.2, "max_gap":25.0, "arm_scale":0.82, "ring":false},
	"revolver":{"gap":4.5, "max_gap":24.0, "arm_scale":0.74, "ring":true},
	"shotgun":{"gap":5.5, "max_gap":27.0, "arm_scale":0.8, "ring":true},
	"rifle":{"gap":3.5, "max_gap":26.0, "arm_scale":0.87, "ring":false},
}
const CROSS := [
	preload("res://assets/ui/reticles/cross_north.png"),
	preload("res://assets/ui/reticles/cross_east.png"),
	preload("res://assets/ui/reticles/cross_south.png"),
	preload("res://assets/ui/reticles/cross_west.png"),
]
const TACTICAL := [
	preload("res://assets/ui/reticles/tactical_north.png"),
	preload("res://assets/ui/reticles/tactical_east.png"),
	preload("res://assets/ui/reticles/tactical_south.png"),
	preload("res://assets/ui/reticles/tactical_west.png"),
]
const RELOAD := preload("res://assets/ui/reticles/reload.png")
const BLOCKED := preload("res://assets/ui/reticles/unavailable.png")
const DIRECTIONS := [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
const IVORY := Color("#f8efdc")
const INK := Color("#191514")
# Logical display distance for mapping the shared arcade angle onto the cursor.
const SPREAD_SCALE := 155.0
const DISPLAY_RESPONSE := 24.0

var state: Callable
var read_spread: Callable
var read_family: Callable
var drawing: Node2D
var mode := Mode.SYSTEM
var family := "pistol"
var spread := 0.0
var owns_cursor := false
var outside := false

func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	drawing = Node2D.new()
	drawing.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	drawing.draw.connect(paint)
	add_child(drawing)
	drawing.hide()
	get_window().mouse_entered.connect(_enter_window)
	get_window().mouse_exited.connect(_leave_window)
	get_window().focus_exited.connect(_restore_system_cursor)

func _exit_tree() -> void:
	_restore_system_cursor()

func _enter_window() -> void:
	outside = false

func _leave_window() -> void:
	outside = true
	_restore_system_cursor()

func _restore_system_cursor() -> void:
	if owns_cursor:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		owns_cursor = false
	drawing.hide()

func _process(delta: float) -> void:
	var view := get_viewport()
	var pointer := view.get_mouse_position()
	mode = state.call() if state.is_valid() else Mode.SYSTEM
	var hovered := view.gui_get_hovered_control()
	if mode == Mode.SYSTEM or outside or not view.get_visible_rect().has_point(pointer) 			or not get_window().has_focus() or is_instance_valid(hovered):
		_restore_system_cursor()
		return
	# Avoid taking over capture or confinement imposed elsewhere.
	if not owns_cursor:
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			return
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		owns_cursor = true
	if mode == Mode.TARGET:
		family = read_family.call()
		spread = lerpf(spread, float(read_spread.call()), 1.0 - exp(-DISPLAY_RESPONSE * delta))
	drawing.position = pointer
	drawing.show()
	drawing.queue_redraw()

static func gap_for(kind: String, angle: float) -> float:
	var style: Dictionary = STYLE[kind]
	return clampf(float(style.gap) + SPREAD_SCALE * tan(angle), float(style.gap), float(style.max_gap))

func paint() -> void:
	match mode:
		Mode.RELOADING, Mode.UNAVAILABLE:
			var texture := RELOAD if mode == Mode.RELOADING else BLOCKED
			drawing.draw_texture_rect(texture, Rect2(-18, -18, 36, 36), false)
		Mode.TARGET:
			draw_arms()

func draw_arms() -> void:
	var style: Dictionary = STYLE[family]
	var gap := gap_for(family, spread)
	var arms := TACTICAL if family == "rifle" else CROSS
	var arm_scale := float(style.arm_scale)
	var radius := gap + 6.0
	if style.ring:
		draw_ring(radius)
	if family == "shotgun":
		for index in range(5):
			var point := Vector2.from_angle(index * TAU / 5.0 - PI * 0.5) * (3.0 + gap * 0.24)
			draw_bead(point, 0.86)
	elif family in ["revolver", "rifle"]:
		draw_bead(Vector2.ZERO, 0.95)
	for index in range(DIRECTIONS.size()):
		var arm: Texture2D = arms[index]
		var size := arm.get_size() * 0.5 * arm_scale
		var point: Vector2 = DIRECTIONS[index] * (gap + 8.5 * arm_scale)
		drawing.draw_texture_rect(arm, Rect2(point - size * 0.5, size), false)

func draw_ring(radius: float) -> void:
	var margin := asin(4.0 / radius)
	for index in range(4):
		var start := index * PI * 0.5 + margin
		var end := (index + 1) * PI * 0.5 - margin
		drawing.draw_arc(Vector2.ZERO, radius, start, end, 16, INK, 4.25, true)
		drawing.draw_arc(Vector2.ZERO, radius, start, end, 16, IVORY, 1.65, true)

func draw_bead(point: Vector2, radius: float) -> void:
	drawing.draw_circle(point, radius + 1.0, INK, true, -1.0, true)
	drawing.draw_circle(point, radius, IVORY, true, -1.0, true)
