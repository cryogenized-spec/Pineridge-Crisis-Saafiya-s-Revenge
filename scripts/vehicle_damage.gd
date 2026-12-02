extends RefCounted
## Cosmetic damage follows the registered artwork. The arcade collision stays with the world.
const Art := preload("res://scripts/environment_art.gd")
const Catalogue := preload("res://scripts/vehicle_damage_art.gd")
const PUNCTURES := preload("res://assets/environment/vehicle_damage/panel_punctures.png")
const HAZE := preload("res://assets/fx/weapon_art/smoke.png")
const SHATTER_HITS := 3
const MAX_MARKS := 18
const BODY_LIMIT := 8
const MOTOR_LIMIT := 4
const CONTROL_LIMIT := 3
const MISS := Vector2.INF
static var silhouettes: Dictionary = {}

static func panel(model: String, direction: int) -> Dictionary:
	return Catalogue.PANELS[model][0 if direction > 0 else 1]

static func has_surface(texture: Texture2D, uv: Vector2) -> bool:
	if not Rect2(Vector2.ZERO, Vector2.ONE).has_point(uv):
		return false
	var key := texture.resource_path
	if not silhouettes.has(key):
		var decoded := texture.get_image()
		if decoded.is_compressed():
			decoded.decompress()
		silhouettes[key] = decoded
	var image: Image = silhouettes[key]
	var point := Vector2i(uv * Vector2(image.get_size()))
	return image.get_pixelv(point).a > .78

static func record_component(damage: Dictionary, uv: Vector2, direction: int, pane: int) -> void:
	if pane >= 0:
		return
	var left_side := uv.y < .50
	var fore := uv.x if direction > 0 else 1.0 - uv.x
	if (fore < .16 or fore > .84) and absf(uv.y - .5) > .14:
		var lamps: Dictionary = damage.get("lights", {})
		lamps[component_index(uv, direction)] = uv
		damage.lights = lamps
	elif (fore < .36 or fore > .66) and absf(uv.y - .5) > .27:
		var tyres: Dictionary = damage.get("wheels", {})
		var key := component_index(uv, direction)
		if not tyres.has(key):
			damage.steer_bias = int(damage.get("steer_bias", 0)) + (-1 if left_side else 1)
		tyres[key] = uv
		damage.wheels = tyres
	else:
		damage.body = int(damage.get("body", 0)) + 1
		if fore > .70:
			damage.motor = int(damage.get("motor", 0)) + 1

static func component_index(uv: Vector2, direction: int) -> int:
	return int(uv.y > .5) + 2 * int((uv.x > .5) == (direction > 0))

static func flip_orientation(damage: Dictionary) -> void:
	# The registered west-facing panels reverse X and keep their screen-side Y.
	for mark in damage.get("marks", []):
		mark.uv.x = 1.0 - float(mark.uv.x)
	for group in ["lights", "wheels"]:
		for key in damage.get(group, {}):
			var uv: Vector2 = damage[group][key]
			damage[group][key] = Vector2(1.0 - uv.x, uv.y)

static func disabled(damage: Dictionary) -> bool:
	return int(damage.get("motor", 0)) >= MOTOR_LIMIT or int(damage.get("body", 0)) >= BODY_LIMIT \
		or damage.get("wheels", {}).size() >= CONTROL_LIMIT

static func impaired_speed(damage: Dictionary) -> float:
	return maxf(0.46, 1.0 - damage.get("wheels", {}).size() * 0.19 - int(damage.get("motor", 0)) * .08)

static func impact(footprint: Rect2, model: String, direction: int, contact: Vector2,
		heading: Vector2, aim: Vector2, damage: Dictionary) -> Vector2:
	if not footprint.grow(8).has_point(contact):
		return MISS
	var bounds := Art.vehicle_bounds(footprint)
	var texture := Art.vehicle_texture(model, direction)
	var hit := MISS
	if aim.is_finite() and has_surface(texture, (aim - bounds.position) / bounds.size):
		hit = aim
	else:
		for offset in range(-6, 30, 2):
			var sample := contact + heading * offset
			if has_surface(texture, (sample - bounds.position) / bounds.size):
				hit = sample
				break
	if not hit.is_finite():
		return MISS
	var uv := (hit - bounds.position) / bounds.size
	var glass_art := panel(model, direction)
	var pane := -1
	var windows: Array = [glass_art.glass] + glass_art.sides
	for i in range(windows.size()):
		if Geometry2D.is_point_in_polygon(uv, PackedVector2Array(windows[i])):
			pane = i
			break
	damage.hits = int(damage.get("hits", 0)) + 1
	var hits: Dictionary = damage.get("pane_hits", {})
	if pane >= 0:
		hits[pane] = int(hits.get(pane, 0)) + 1
	damage.pane_hits = hits
	damage.glass_hits = hits.get(0, 0)
	record_component(damage, uv, direction, pane)
	var marks: Array = damage.get("marks", [])
	if marks.size() >= MAX_MARKS:
		marks.pop_front()
	marks.append({"uv":uv, "glass":pane >= 0, "pane":pane, "style":int(damage.hits) % 3})
	damage.marks = marks
	return hit

static func hit_parked(contact: Vector2, heading: Vector2, aim: Vector2, footprints: Array,
		models: Array, directions: Array, damage: Dictionary) -> Vector2:
	for i in range(footprints.size()):
		var record: Dictionary = damage.get(i, {})
		var hit := impact(footprints[i], models[i], directions[i], contact, heading, aim, record)
		if hit.is_finite():
			damage[i] = record
			return hit
	return MISS

static func draw(canvas: CanvasItem, footprint: Rect2, model: String, direction: int,
		damage: Dictionary) -> void:
	if damage.is_empty():
		return
	var bounds := Art.vehicle_bounds(footprint)
	var glass_art := panel(model, direction)
	var pane_hits: Dictionary = damage.get("pane_hits", {})
	var windows: Array = [glass_art.glass] + glass_art.sides
	var outlines: Array[PackedVector2Array] = []
	for i in range(windows.size()):
		var outline := PackedVector2Array()
		for point in windows[i]:
			outline.append(bounds.position + Vector2(point) * bounds.size)
		outlines.append(outline)
		if int(pane_hits.get(i, 0)) >= SHATTER_HITS:
			if i == 0:
				canvas.draw_texture_rect(glass_art.shattered, bounds, false)
			else:
				canvas.draw_texture_rect_region(glass_art.side_art, bounds, Rect2(288 * (i - 1), 0, 288, 136))
	var diameter := clampf(footprint.size.x * .057, 3.3, 6.5)
	for mark in damage.get("marks", []):
		var point: Vector2 = bounds.position + Vector2(mark.uv) * bounds.size
		if mark.glass:
			var window: int = mark.pane
			if int(pane_hits.get(window, 0)) < SHATTER_HITS:
				glass_chip(canvas, point, outlines[window], diameter * .83, int(mark.style))
		else:
			var source := Rect2(float(mark.style) * 48, 0, 48, 48)
			canvas.draw_texture_rect_region(PUNCTURES,
				Rect2(point - Vector2.ONE * diameter * .5, Vector2.ONE * diameter), source)

	for uv in damage.get("lights", {}).values():
		var lamp: Vector2 = bounds.position + Vector2(uv) * bounds.size
		canvas.draw_circle(lamp, diameter * .49, Color("#1d2531"), true, -1, true)
		canvas.draw_arc(lamp, diameter * .38, .2, 2.9, 5, Color("#aacece"), 1.0, true)
	for uv in damage.get("wheels", {}).values():
		var wheel: Vector2 = bounds.position + Vector2(uv) * bounds.size
		canvas.draw_rect(Rect2(wheel - Vector2(diameter * .52, 1.4), Vector2(diameter * 1.04, 2.8)), Color("#232330"))
		canvas.draw_line(wheel + Vector2(-2, 1), wheel + Vector2(2, 2), Color("#807985"), .8, true)

static func glass_chip(canvas: CanvasItem, point: Vector2, glass: PackedVector2Array,
		size: float, style: int) -> void:
	canvas.draw_circle(point, maxf(.9, size * .19), Color("#1c2833"), true, -1, true)
	canvas.draw_arc(point, maxf(1.1, size * .23), .8, 5.7, 9, Color("#cccfc4"), .66, true)
	for spoke in range(6):
		var direction := Vector2.from_angle(float(spoke) * TAU / 6.0 + style * .48)
		var length := size * (.47 + float((spoke + style) % 3) * .11)
		var tip := point + direction * length
		if not Geometry2D.is_point_in_polygon(tip, glass):
			tip = point + direction * length * .40
		if Geometry2D.is_point_in_polygon(tip, glass):
			canvas.draw_line(point, tip, Color("#d0dcdc"), .67, true)

static func draw_vapor(canvas: CanvasItem, footprint: Rect2, direction: int, clock: float) -> void:
	var bounds := Art.vehicle_bounds(footprint)
	var hood := bounds.position + bounds.size * Vector2(.77 if direction > 0 else .23, .52)
	for i in range(3):
		var rise := fposmod(clock * .48 + float(i) / 3.0, 1.0)
		var at := hood + Vector2(2.1 * sin(clock + i) + rise * 6, -rise * 13)
		var size := Vector2.ONE * (7.0 + rise * 13.0)
		var tint := Color(.65, .68, .70, sin(rise * PI) * .48)
		canvas.draw_texture_rect(HAZE, Rect2(at - size * .5, size), false, tint)
