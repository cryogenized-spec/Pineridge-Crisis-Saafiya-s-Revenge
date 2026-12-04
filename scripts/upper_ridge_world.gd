extends Node2D

const Art = preload("res://scripts/environment_art.gd")
const Traffic = preload("res://scripts/ambient_traffic.gd")
const Damage := preload("res://scripts/vehicle_damage.gd")
const FOLIAGE := preload("res://assets/environment/roadside/ridge_vegetation.png")
const FOLIAGE_CELL := 96
const RIDGE_TREE := preload("res://assets/environment/roadside/jacobs_tree.png")
const RIDGE_HOUSE := preload("res://assets/environment/architecture/jacobs_house.png")
var traffic: Traffic
# Upper Pineridge: a fictional residential approach in overhead projection.
# One world unit = one display pixel. Approximate scale is 24 px / metre.
const SIZE := Vector2(2320.0, 1024.0)
const ROAD_TOP := 382.0
const ROAD_BOTTOM := 652.0
const EXIT_POINT := Vector2(2180.0, 522.0)
const PLAYER_CAR := Rect2(213.0,457.0,108.0,43.0)
const DRIVER_DOOR := Vector2(275,515)
const TRUNK_POINT := Vector2(202.0,512.0)
const CAR_LENGTH := 108.0
const CAR_WIDTH := 43.0
const SOUTH_LOTS := [Vector2(340,740), Vector2(955,740), Vector2(1570,740)]
const SILVER_CAR := Rect2(1086,683,108,43)
const TOOL_BOX := Vector2(173,525)
const LOTS := [Vector2(168,93),Vector2(642,91),Vector2(1284,92),Vector2(1864,91)]
const TREE_POINT := Vector2(2064, 77)
const PARKED_ART := ["saafiya_car", "hatchback_russet", "sedan_silver", "utility_ivory"]
const PARKED_FACING := [1, 1, -1, 1]
var parked: Array[Rect2] = [
	PLAYER_CAR,
	Rect2(376,281,CAR_LENGTH,CAR_WIDTH),
	SILVER_CAR,
	Rect2(1498,284,CAR_LENGTH,CAR_WIDTH)
]
var fixed_obstacles: Array[Rect2] = []
var vehicle_marks := {}
var cabin_open := false
var access_points: Array[Dictionary] = []
var enclosures: Array[Rect2] = []
var carports: Array[Dictionary] = []

func set_cabin_open(value: bool) -> void:
	if value != cabin_open:
		cabin_open = value
		queue_redraw()

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for r in parked:
		fixed_obstacles.append(r)
	for i in range(LOTS.size()):
		add_lot_collision(LOTS[i], true, i > 0)
	for i in range(SOUTH_LOTS.size()):
		add_lot_collision(SOUTH_LOTS[i], false, false)
	for i in range(1, parked.size()):
		var vehicle := parked[i]
		var facing: int = PARKED_FACING[i]
		for side in [-1,1]:
			access_points.append({"kind":"car door", "at":vehicle.get_center() + Vector2(facing * 13, side * 25), "side":side,
				"car":i, "locked":true, "open":false, "reinforced":false})
		access_points.append({"kind":"trunk", "at":vehicle.get_center() + Vector2(-facing * 57, 0), "car":i, "locked":true, "open":false, "reinforced":false})
	fixed_obstacles.append(Rect2(TREE_POINT - Vector2(6, 5), Vector2(12, 10)))
	queue_redraw()

func blocked(p: Vector2, radius: float = 7.0) -> bool:
	if is_instance_valid(traffic) and traffic.blocked(p,radius):
		return true
	return fixed_blocked(p, radius)

func fixed_blocked(p: Vector2, radius: float = 7.0) -> bool:
	if not Rect2(Vector2.ZERO, SIZE).grow(-radius).has_point(p):
		return true
	for r in fixed_obstacles:
		if r.grow(radius).has_point(p):
			return true
	for panel in access_points:
		if panel.kind == "gate" and not panel.open and panel.rect.grow(radius).has_point(p):
			return true
	return false

func vehicle_blocked(area: Rect2) -> bool:
	if area.position.y < ROAD_TOP - 24.0 or area.end.y > ROAD_BOTTOM + 24.0:
		return true
	for obstacle in fixed_obstacles:
		if area.intersects(obstacle):
			return true
	for panel in access_points:
		if panel.kind == "gate" and not panel.open and area.intersects(panel.rect):
			return true
	return false

func closest_access(point: Vector2) -> Dictionary:
	var result: Dictionary = {}
	var best := 29.0
	for panel in access_points:
		var distance := point.distance_to(panel.at)
		if distance < best:
			best = distance
			result = panel
	return result

func add_lot_collision(lot: Vector2, north: bool, _legacy_open: bool) -> void:
	var fence := lot.y + (239.0 if north else 6.0)
	var rear := lot.y + (4.0 if north else 237.0)
	var gate_x := lot.x + (133 if lot == SOUTH_LOTS[1] else 58)
	var gate_width := 94.0
	fixed_obstacles.append(Rect2(lot + Vector2(38, 37 if north else 69), Vector2(238, 148)))
	fixed_obstacles.append(Rect2(lot.x, fence - 3, gate_x - lot.x, 7))
	fixed_obstacles.append(Rect2(gate_x + gate_width, fence - 3, lot.x + 323 - gate_x - gate_width, 7))
	fixed_obstacles.append(Rect2(lot.x, rear - 3, 323, 7))
	fixed_obstacles.append(Rect2(lot.x, lot.y + 4, 6, 235))
	fixed_obstacles.append(Rect2(lot.x + 320, lot.y + 4, 6, 235))
	var area := Rect2(gate_x, fence - 3.0, gate_width, 7)
	access_points.append({"kind":"gate", "at":area.get_center(), "rect":area, "lot":lot,
		"locked":true, "open":false, "jacobs":lot == LOTS[-1], "reinforced":lot == LOTS[2]})
	enclosures.append(Rect2(lot + Vector2(7, 8), Vector2(310, 226)))
	var parking := Rect2(lot.x + 207, lot.y + (186 if north else 16), 106, 46)
	if lot == LOTS[0]:
		parking = parked[1].grow(10)
	elif lot == LOTS[2]:
		parking = parked[3].grow(10)
	var roofs := [Color("#6c6065"), Color("#546867"), Color("#77634f")]
	carports.append({"area":parking,"tint":roofs[(enclosures.size() - 1) % roofs.size()],"alpha":.97})

func impact_vehicle(contact: Vector2, heading: Vector2, aim: Vector2) -> Vector2:
	if is_instance_valid(traffic):
		var moving := traffic.impact_vehicle(contact, heading, aim)
		if moving.is_finite():
			return moving
	var hit := Damage.hit_parked(contact, heading, aim, parked, PARKED_ART, PARKED_FACING, vehicle_marks)
	if hit.is_finite():
		queue_redraw()
	return hit

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,SIZE),Color("#34483f"))
	draw_rect(Rect2(0,0,SIZE.x,ROAD_TOP-26),Color("#52604e"))
	draw_rect(Rect2(0,ROAD_BOTTOM+25,SIZE.x,SIZE.y-ROAD_BOTTOM-25),Color("#4b5c4b"))
	for i in range(16):
		var x := float(i)*155.0
		# Diagonal retaining / contour bands suggest elevation without a
		# physically incorrect pseudo-3D vanishing point.
		draw_line(Vector2(x,16),Vector2(x+70,ROAD_TOP-47),Color(0.85,0.77,0.63,0.045),1.0)
		draw_line(Vector2(x+44,ROAD_BOTTOM+50),Vector2(x+140,SIZE.y),Color(0.87,0.79,0.68,0.04),1.0)
	draw_rect(Rect2(0,ROAD_TOP-24,SIZE.x,ROAD_BOTTOM-ROAD_TOP+48),Color("#9b9892"))
	draw_rect(Rect2(0,ROAD_TOP,SIZE.x,ROAD_BOTTOM-ROAD_TOP),Color("#46474e"))
	draw_texture_rect(Art.ASPHALT_GRAIN, Rect2(0, ROAD_TOP, SIZE.x, ROAD_BOTTOM - ROAD_TOP), true)
	draw_rect(Rect2(0,ROAD_TOP-19,SIZE.x,16),Color("#b2a9a0"))
	draw_rect(Rect2(0,ROAD_BOTTOM+3,SIZE.x,16),Color("#b2a9a0"))
	Art.curb(self, ROAD_TOP, int(SIZE.x))
	Art.curb(self, ROAD_BOTTOM, int(SIZE.x))
	for x in range(24,2280,105):
		draw_rect(Rect2(x,516,53,2),Color("#c7bb9e"))
	# North and south residential allotments; comparable architectural scale.
	for i in range(LOTS.size()):
		draw_lot(LOTS[i],i,true)
	for i in range(3):
		draw_lot(SOUTH_LOTS[i],i+1,false)
	for i in range(44):
		var x := 50.0+float(i)*52.0
		var verge := Vector2(x,350.0+float((i*7)%13))
		if verge_clear(verge):
			draw_verge(verge, i)
		var lower_verge := Vector2(x+15,702.0+float((i*5)%13))
		if verge_clear(lower_verge):
			draw_verge(lower_verge,i+11)
	var bay := SILVER_CAR.grow(7)
	draw_rect(bay, Color("#777a79"))
	draw_rect(bay, Color("#b5a78a"), false, 1.5)
	for spot in carports:
		draw_rect(spot.area, Color("#888275"))
	for i in range(parked.size()):
		Art.vehicle(self, parked[i], PARKED_ART[i], PARKED_FACING[i])
		Damage.draw(self, parked[i], PARKED_ART[i], PARKED_FACING[i], vehicle_marks.get(i, {}))
	for panel in access_points:
		if panel.has("car") and panel.open:
			draw_open_panel(panel)
	draw_texture_rect(Art.CRATE, Rect2(TOOL_BOX - Vector2(9, 9), Vector2(18,18)),false)
	if cabin_open:
		var door := PackedVector2Array([Vector2(260,495), Vector2(269,496), Vector2(284,517), Vector2(278,522)])
		draw_colored_polygon(door, Color("#282437"))
		door.append(door[0])
		draw_polyline(door, Color("#beaa95"), 1.4, true)
	draw_string(ThemeDB.fallback_font,TRUNK_POINT+Vector2(-18,-21),"SAAFIYA'S MUSTANG",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("#f1dfc3"))
	# Environmental signposting, not tactical markers.
	draw_sign(Vector2(192,390),"UPPER RIDGE")
	draw_sign(Vector2(1960,666),"MALL DISTRICT")
	draw_exit()
	for x in range(105,2200,340):
		if x < 1900:
			draw_tree(Vector2(float(x),48.0+float((x*3)%45)),x)
		draw_tree(Vector2(float(x)+92,960.0+float(x%31)),x+19)
	draw_rect(Rect2(1955, 278, 38, 24), Color("#a49784"))
	draw_rect(Rect2(2094, 108, 32, 20), Color("#a49784"))
	draw_texture_rect(RIDGE_TREE, Rect2(TREE_POINT - Vector2(66, 79), Vector2(132, 121)), false)

func draw_lot(at: Vector2, index: int, north: bool) -> void:
	var w := 327.0
	var depth := 245.0
	var shadow := Rect2(at+Vector2(9,11),Vector2(w,depth))
	draw_rect(shadow,Color(0.09,0.11,0.14,0.31))
	draw_rect(Rect2(at,Vector2(w,depth)),Color("#687760"))
	draw_rect(Rect2(at+Vector2(5,6),Vector2(w-10,depth-12)),Color("#7b8570"))
	var gate: Dictionary = {}
	for panel in access_points:
		if panel.kind == "gate" and panel.lot == at:
			gate = panel
			break
	var x: float = gate.rect.position.x
	var y: float = gate.at.y
	var low := y - (53.0 if north else 90.0)
	draw_rect(Rect2(x+5, low, 84, 108), Color("#92877b"))
	if north:
		draw_rect(Rect2(x+5, y, 84, ROAD_TOP - y - 4.0), Color("#92877b"))
	else:
		draw_rect(Rect2(x+5, ROAD_BOTTOM + 13.0, 84, y-ROAD_BOTTOM-13.0), Color("#92877b"))
	var spur_y := at.y + (193.0 if north else 17.0)
	draw_rect(Rect2(x+7, spur_y, at.x+274-x, 44), Color("#8d8377"))
	for step in range(1, 4):
		var seam_y := spur_y + step * 11.0
		draw_line(Vector2(x+9,seam_y),Vector2(at.x+272,seam_y),Color("#7e776d"),.8)
	var roof := Rect2(at+Vector2(38,37 if north else 69),Vector2(238,148))
	var facade: Texture2D = RIDGE_HOUSE if north and index == LOTS.size() - 1 else Art.HOUSES[index % Art.HOUSES.size()]
	Art.building(self, roof, facade)
	var garden_y := at.y+210 if north else at.y+10
	for j in range(4):
		if j in [1, 3]:
			continue
		var plant := Vector2(at.x+23.0+float(j)*81.0,garden_y)
		if absf(plant.x - (x + 47.0)) > 59.0:
			draw_garden_plant(plant, index*10+j+int(north))
	var boundary_y := at.y + depth - 6.0 if north else at.y + 6.0
	var back_y := at.y + (4.0 if north else 237.0)
	Art.fence_run(self, at.x, x, boundary_y)
	draw_texture_rect(Art.GATE_OPEN if gate.open else Art.GATE, Rect2(x, boundary_y - 14, 94, 30), false)
	Art.fence_run(self, x + 94, at.x + w - 5, boundary_y)
	Art.fence_run(self, at.x, at.x + w - 5, back_y)
	for edge in [at.x+3.0,at.x+w-4.0]:
		draw_line(Vector2(edge,at.y+7),Vector2(edge,at.y+237),Color("#726c65"),4)
		for p in range(7):
			draw_rect(Rect2(edge-2.5,at.y+9+p*36,5,6),Color("#b2a694"))
	draw_texture_rect(Art.BIN, Rect2(at.x + 4, at.y + 10, 22, 24), false)
	draw_texture_rect(Art.CRATE, Rect2(at.x + 296, at.y + 12, 22, 22), false)
	if index == 2:
		draw_texture_rect(Art.PARKING, Rect2(at + Vector2(275, 48), Vector2(48, 87)), false)

func draw_open_panel(panel: Dictionary) -> void:
	var bounds := parked[int(panel.car)]
	var x: float = panel.at.x
	var side: int = panel.get("side",-1)
	var pivot := Vector2(x,bounds.get_center().y + float(side)*20.0) if panel.kind == "car door" else Vector2(x, bounds.get_center().y)
	var shape := PackedVector2Array([
		pivot, pivot + Vector2(-9,side*17), pivot + Vector2(16,side*21), pivot + Vector2(20,side*3)
	]) if panel.kind == "car door" else PackedVector2Array([
		pivot + Vector2(1,-15), pivot + Vector2(-13,-12), pivot + Vector2(-13,12), pivot + Vector2(1,15)
	])
	draw_colored_polygon(shape,Color("#2b3740"))
	shape.append(shape[0])
	draw_polyline(shape,Color("#a7a39b"),1.4,true)

func verge_clear(point: Vector2) -> bool:
	for panel in access_points:
		if panel.kind == "gate" and absf(panel.at.y - point.y) < 78.0 and absf(panel.at.x - point.x) < 62.0:
			return false
	return true

func draw_tree(point: Vector2, seed: int) -> void:
	draw_plant(point, posmod(seed, 2), 57.0 + float(posmod(seed, 15)), seed)

func draw_verge(point: Vector2, seed: int) -> void:
	var species: int = [8, 10, 11, 8, 10, 9][posmod(seed * 7, 6)]
	draw_plant(point, species, 22.0 + float(posmod(seed * 11, 13)), seed)

func draw_garden_plant(point: Vector2, seed: int) -> void:
	draw_plant(point, 2 + posmod(seed * 5, 6), 32.0 + float(posmod(seed * 13, 13)), seed)

func draw_plant(point: Vector2, species: int, size: float, seed: int) -> void:
	var origin := point - Vector2(size * .5, size * (87.0 / 96.0))
	var source := Rect2((species % 4) * FOLIAGE_CELL, floori(species / 4.0) * FOLIAGE_CELL,
		FOLIAGE_CELL, FOLIAGE_CELL)
	draw_set_transform(point + Vector2(size * .10, 1.5), 0.0, Vector2(1.0, .32))
	draw_circle(Vector2.ZERO, size * .29, Color(0.05, 0.07, 0.08, .22), true, -1, true)
	draw_circle(Vector2.ZERO, size * .21, Color(0.05, 0.07, 0.08, .14), true, -1, true)
	draw_set_transform(Vector2.ZERO)
	var tint := .87 + float(posmod(seed * 7, 11)) * .013
	draw_texture_rect_region(FOLIAGE, Rect2(origin, Vector2.ONE * size), source, Color(tint, tint, tint), false, true)

func draw_sign(p: Vector2, words: String) -> void:
	draw_line(p+Vector2(0,4),p+Vector2(0,24),Color("#d1c7ac"),3)
	draw_rect(Rect2(p-Vector2(14,12),Vector2(113,24)),Color("#263f40"))
	draw_rect(Rect2(p-Vector2(12,10),Vector2(109,20)),Color("#44605a"),false,1.0)
	draw_string(ThemeDB.fallback_font,p+Vector2(-7,4),words,HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("#e8e6d4"))

func draw_exit() -> void:
	var p := EXIT_POINT
	draw_circle(p,30,Color(0.44,0.68,0.59,0.1))
	draw_arc(p,21,0,TAU,32,Color("#a8ddca"),2.2,true)
	draw_string(ThemeDB.fallback_font,p+Vector2(-28,-33),"TO MALL ROAD",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("#e7e1cb"))
	draw_line(p+Vector2(7,0),p+Vector2(-7,0),Color("#c1e3d0"),2)
	draw_line(p+Vector2(4,-6),p+Vector2(12,0),Color("#c1e3d0"),2)
	draw_line(p+Vector2(4,6),p+Vector2(12,0),Color("#c1e3d0"),2)
