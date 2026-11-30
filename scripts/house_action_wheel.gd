extends CanvasLayer

const LABELS := ["Intimidate", "Command", "Diplomacy", "Bluff"]
const DIRECTIONS := [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
const BLUE := Color("#8cd7f0")
const PAPER := Color("#eef4f3")

class Face extends Control:
	func _draw() -> void:
		get_parent().paint(self)

var face: Face
var open := false
var available := false
var hint_text := "HOLD SPACE  ·  ACTION"
var scores: Array[Dictionary] = []

func _ready() -> void:
	layer = 16
	face = Face.new()
	add_child(face)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.hide()
	set_process(false)

func show_hint(value: bool, label: String = "HOLD SPACE  ·  ACTION") -> void:
	if value != available or hint_text != label:
		available = value
		hint_text = label
		face.visible = available or open
		face.queue_redraw()

func present(values: Array[Dictionary]) -> void:
	scores = values
	open = true
	face.show()
	face.queue_redraw()
	set_process(true)

func dismiss() -> void:
	open = false
	face.visible = available
	face.queue_redraw()
	set_process(false)

func selected_sector(point: Vector2) -> int:
	var offset := point - face.size * .5
	if offset.is_zero_approx():
		return -1
	if absf(offset.x) > absf(offset.y):
		return 1 if offset.x > 0.0 else 3
	return 2 if offset.y > 0.0 else 0

func _process(_delta: float) -> void:
	face.queue_redraw()

func paint(canvas: Control) -> void:
	var center := canvas.size * .5
	if not open:
		var hint := Rect2(center.x - 75, canvas.size.y - 133, 150, 30)
		canvas.draw_rect(hint, Color("#102532ed"))
		canvas.draw_rect(hint, BLUE, false, 1.0)
		write_centered(hint.get_center() + Vector2(0, 4), hint_text, 11, BLUE)
		return
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color("#10131a84"))
	var hovered := selected_sector(canvas.get_local_mouse_position())
	for i in range(LABELS.size()):
		var angle: float = DIRECTIONS[i].angle()
		var wedge := PackedVector2Array()
		for step in range(25):
			wedge.append(center + Vector2.from_angle(angle - PI * .25 + PI * .5 * step / 24.0) * 177)
		for step in range(24, -1, -1):
			wedge.append(center + Vector2.from_angle(angle - PI * .25 + PI * .5 * step / 24.0) * 46)
		var chosen := hovered == i
		var enabled: bool = scores[i].enabled
		canvas.draw_colored_polygon(wedge, Color("#204558") if chosen and enabled else Color("#1b2532"))
		wedge.append(wedge[0])
		canvas.draw_polyline(wedge, BLUE if chosen and enabled else Color("#516b79"), 1.4, true)
		var title_at: Vector2 = center + DIRECTIONS[i] * 110
		write_centered(title_at, LABELS[i], 17, PAPER if enabled else Color("#96a3af"))
		write_centered(title_at + Vector2(0, 20), scores[i].detail, 11, BLUE if enabled else Color("#96a3af"))
	canvas.draw_circle(center, 42, Color("#121923"), true, -1, true)
	write_centered(center + Vector2(0, 4), "ACTION", 12, BLUE)
	write_centered(center + Vector2(0, 218), "CLICK TO CHOOSE    ·    RELEASE SPACE TO CANCEL", 12, PAPER)

func write_centered(point: Vector2, words: String, size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	face.draw_string(font, point - Vector2(width * .5, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
