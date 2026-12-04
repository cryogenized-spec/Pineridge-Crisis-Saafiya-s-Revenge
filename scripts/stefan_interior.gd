extends Node2D
## Non-combat domestic exploration blockout using the approved room zoning.
## Presentation and ordinary navigation only. Replace with final art independently.
const Feedback := preload("res://scripts/character_feedback.gd")
const VIEW := Rect2(3650, 26, 720, 440)
const FLOOR := Rect2(24, 24, 672, 392)
const ENTRY := Vector2(100, 372)
const LANDING := Vector2(600, 370)
const PAPER := Color("#efe4d3")
const WALL := Color("#64584e")
const TIMBER := Color("#997858")
const GROUND_ROOMS := [
	[Rect2(35, 35, 320, 170), "Living room", Color("#c4ad94")],
	[Rect2(365, 35, 320, 170), "Dining room", Color("#c9b496")],
	[Rect2(35, 215, 190, 190), "Entrance hall", Color("#b1a28f")],
	[Rect2(235, 215, 230, 190), "Kitchen", Color("#b6baa9")],
	[Rect2(475, 215, 210, 190), "Bathroom / circulation", Color("#b1bfc1")]
]
const UPPER_ROOMS := [
	[Rect2(35, 35, 320, 170), "Main bedroom", Color("#c5ae9e")],
	[Rect2(365, 35, 320, 170), "Daughters' rooms", Color("#c4acb6")],
	[Rect2(35, 215, 320, 190), "Sons' rooms", Color("#b5b3a3")],
	[Rect2(365, 215, 180, 190), "Family bathroom", Color("#b0c0c0")],
	[Rect2(555, 215, 130, 190), "Landing", Color("#b4a28e")]
]
const GROUND_FURNITURE := [
	[Rect2(58, 77, 123, 37), "sofa"], [Rect2(200, 119, 61, 36), "table"],
	[Rect2(450, 98, 141, 55), "table"], [Rect2(259, 243, 150, 34), "counter"],
	[Rect2(496, 242, 87, 40), "bath"]
]
const UPPER_FURNITURE := [
	[Rect2(78, 75, 110, 70), "bed"], [Rect2(409, 75, 79, 100), "bed"],
	[Rect2(560, 75, 79, 100), "bed"], [Rect2(70, 245, 80, 105), "bed"],
	[Rect2(234, 245, 80, 105), "bed"], [Rect2(385, 245, 115, 40), "bath"]
]
# Stylized domestic partitions: openings remain generous for arcade navigation.
const GROUND_PARTITIONS := [
	Rect2(35, 205, 150, 8), Rect2(245, 205, 155, 8), Rect2(460, 205, 225, 8),
	Rect2(355, 35, 8, 72), Rect2(355, 165, 8, 40),
	Rect2(225, 215, 8, 77), Rect2(225, 352, 8, 53),
	Rect2(465, 215, 8, 76), Rect2(465, 352, 8, 53)
]
const UPPER_PARTITIONS := [
	Rect2(35, 205, 175, 8), Rect2(270, 205, 230, 8), Rect2(560, 205, 125, 8),
	Rect2(355, 35, 8, 72), Rect2(355, 165, 8, 40),
	Rect2(355, 215, 8, 77), Rect2(355, 352, 8, 53),
	Rect2(545, 215, 8, 75), Rect2(545, 352, 8, 53)
]
# One generic, scripted room prop; no separate combat or destruction simulation.
const ROOM_DOOR := Rect2(501, 205, 59, 8)
var room_door_state := "closed"
var floor_number := 0

func partitions() -> Array:
	return UPPER_PARTITIONS if floor_number == 2 else GROUND_PARTITIONS

func set_room_door_state(value: String) -> void:
	if value not in ["closed", "open", "changed"]:
		return
	room_door_state = value
	queue_redraw()

func near_room_door(point: Vector2) -> bool:
	return floor_number == 2 and point.distance_to(VIEW.position + ROOM_DOOR.get_center()) < 29.0

func show_floor(number: int) -> void:
	floor_number = clampi(number, 0, 2)
	visible = floor_number > 0
	queue_redraw()

func furnishings() -> Array:
	return UPPER_FURNITURE if floor_number == 2 else GROUND_FURNITURE

func blocked(point: Vector2, radius: float = 7.0) -> bool:
	var local := point - VIEW.position
	if not FLOOR.grow(-radius).has_point(local):
		return true
	for item in furnishings():
		var footprint: Rect2 = item[0]
		if footprint.grow(radius).has_point(local):
			return true
	for wall in partitions():
		var partition: Rect2 = wall
		if partition.grow(radius).has_point(local):
			return true
	if floor_number == 2 and room_door_state == "closed" and ROOM_DOOR.grow(radius).has_point(local):
		return true
	return false

func near_entry(point: Vector2) -> bool:
	return floor_number == 1 and point.distance_to(VIEW.position + ENTRY) < 29.0

func near_landing(point: Vector2) -> bool:
	return floor_number > 0 and point.distance_to(VIEW.position + LANDING) < 29.0

func _draw() -> void:
	if floor_number == 0:
		return
	draw_set_transform(VIEW.position)
	draw_rect(Rect2(Vector2.ZERO, VIEW.size), Color("#29262b"))
	draw_rect(FLOOR, TIMBER)
	var rooms: Array = UPPER_ROOMS if floor_number == 2 else GROUND_ROOMS
	for room in rooms:
		var area: Rect2 = room[0]
		draw_rect(area, room[2])
		draw_rect(area, WALL, false, 1.5)
		draw_string(ThemeDB.fallback_font, area.position + Vector2(12, 19), room[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#403a35"))
	for item in furnishings():
		var rect: Rect2 = item[0]
		draw_rect(Rect2(rect.position + Vector2(3, 4), rect.size), Color("#75614e80"))
		draw_rect(rect, Color("#e3d9c9") if item[1] == "bath" else TIMBER)
		draw_rect(rect, WALL, false, 2.0)
		if item[1] == "bed" or item[1] == "sofa":
			draw_rect(rect.grow(-5), Color("#908393"))
			draw_rect(Rect2(rect.position + Vector2(7, 7), Vector2(rect.size.x - 14, 13)), PAPER)
	for wall in partitions():
		draw_rect(wall, WALL)
		draw_rect(wall, PAPER, false, 1.0)
	if floor_number == 2:
		draw_room_door()
	draw_rect(FLOOR, WALL, false, 5.0)
	if floor_number == 1:
		draw_marker(ENTRY, "EXIT")
	draw_marker(LANDING, "UPSTAIRS" if floor_number == 1 else "DOWNSTAIRS")
	draw_set_transform(Vector2.ZERO)

func draw_room_door() -> void:
	if room_door_state == "closed":
		draw_rect(ROOM_DOOR, TIMBER)
		draw_rect(ROOM_DOOR, WALL, false, 1.5)
		draw_circle(ROOM_DOOR.get_center(), 2.0, PAPER)
		draw_marker(ROOM_DOOR.get_center(), "E · CHECK")
	elif room_door_state == "changed":
		draw_rect(ROOM_DOOR, Color("#a49079"), false, 1.5)
		draw_rect(Rect2(ROOM_DOOR.position, Vector2(8, 22)), TIMBER)
	else:
		draw_rect(Rect2(ROOM_DOOR.position, Vector2(8, 31)), TIMBER)
		draw_rect(Rect2(ROOM_DOOR.position, Vector2(8, 31)), WALL, false, 1.0)

func draw_marker(at: Vector2, words: String) -> void:
	Feedback.draw_action_marker(self, at)
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_rect(Rect2(at + Vector2(-width * .5 - 5, 16), Vector2(width + 10, 17)), Color("#29262b"))
	draw_string(font, at + Vector2(-width * .5, 28), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, PAPER)
