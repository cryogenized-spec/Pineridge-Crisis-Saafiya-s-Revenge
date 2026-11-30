extends Node2D

signal vehicle_clip(body: Actor, direction: Vector2)
signal patrol_hit(car: Dictionary)

const Art := preload("res://scripts/environment_art.gd")
const Damage := preload("res://scripts/vehicle_damage.gd")
const Actor := preload("res://scripts/actor.gd")
const DRIVER_GESTURE := preload("res://assets/characters/reactions/protest_09.png")
const HORN := preload("res://assets/audio/traffic_horn.wav")
const CAR_SIZE := Vector2(108, 43)
const LEVEL_WIDTH := 2320.0
const ALARM_RANGE := 500.0
const HONK_AFTER := 1.3
const EXIT_AFTER := HONK_AFTER + 6.0
const STALL_HITS := 5
const MODELS := ["sedan_silver", "hatchback_sage", "sedan_ochre", "utility_ivory"]
var avatar: Node2D
var top_lane := 451.0
var bottom_lane := 608.0
var cars: Array[Dictionary] = []
var elapsed := 0.0
var next_spawn := 4.0
var count := 0
var horn: AudioStreamPlayer2D
var road_users: Array[Actor] = []
var rolls: Array[Dictionary] = []
var chance := RandomNumberGenerator.new()
var enable_patrols := false
var enable_clips := false
var safe_landing: Callable

func configure(actor: Node2D, first_lane: float, second_lane: float) -> void:
	avatar = actor
	top_lane = first_lane
	bottom_lane = second_lane

func _ready() -> void:
	z_index = 1
	chance.seed = 7214
	horn = AudioStreamPlayer2D.new()
	horn.stream = HORN
	horn.max_distance = 620
	horn.volume_db = -12
	add_child(horn)

func react_to_gunfire(at: Vector2) -> void:
	for car in cars:
		var center: Vector2 = car.pos + CAR_SIZE * 0.5
		if not car.has("patrol") and center.distance_to(at) < ALARM_RANGE:
			car.hurrying = true
	if at.y > top_lane - ALARM_RANGE and at.y < bottom_lane + ALARM_RANGE:
		next_spawn = maxf(next_spawn, elapsed + 6.0)

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= next_spawn:
		next_spawn = elapsed + 15.0 + float(count % 3) * 2.0
		if cars.size() < 2:
			spawn_car()
	for i in range(cars.size() - 1, -1, -1):
		if step_car(cars[i], delta):
			cars.remove_at(i)
	advance_rolls(delta)
	queue_redraw()

func step_car(car: Dictionary, delta: float) -> bool:
	var cruise: float = car.speed
	var investigate: float = float(car.get("investigate",0.0))
	if investigate > 0.0:
		car.investigate = maxf(0.0, investigate - delta)
	var desired := cruise * (1.9 if car.hurrying else (.74 if investigate > 0.0 else 1.0))
	if car.has("response_stop"):
		var remaining := absf(float(car.response_stop) - float(car.pos.x))
		desired = minf(desired, maxf(20.0, sqrt(2.0 * 175.0 * remaining))) if remaining > 0.0 else 0.0
	car.pace = move_toward(float(car.pace), desired, 240.0 * delta)
	var current := Rect2(car.pos, CAR_SIZE)
	var next := Rect2(current.position + Vector2(float(car.direction) * car.pace * delta, 0), CAR_SIZE)
	if car.has("response_stop"):
		var limit: float = car.response_stop
		next.position.x = minf(next.position.x, limit) if car.direction > 0 else maxf(next.position.x, limit)
	var blocked_by_player := is_instance_valid(avatar) and current.merge(next).grow(14.0).has_point(avatar.position)
	var driver: Actor = car.driver
	if car.get("deploying", false):
		return false
	if int(car.damage.get("hits", 0)) >= STALL_HITS:
		if is_instance_valid(driver):
			update_driver(car, current, false, delta)
		return false
	var crossing: Array[Actor] = []
	if blocked_by_player and avatar is Actor and avatar.road_pose < 0.0 and avatar.defeat_elapsed < 0.0:
		crossing.append(avatar)
	for body in road_users:
		if is_instance_valid(body) and body.visible and body.down_phase < 0.0 and body.road_pose < 0.0 \
				and current.merge(next).grow(10).has_point(body.position):
			crossing.append(body)
	var needs_brake := false
	for other in cars:
		if is_same(other, car) or not (car.get("response", false) or other.get("response", false)):
			continue
		if next.grow(5.0).intersects(Rect2(other.pos, CAR_SIZE)):
			needs_brake = true
			break
	for body in crossing:
		if car.hurrying and enable_clips and car.pace >= cruise * 1.45:
			var offered: Dictionary = car.get("clip_seen", {})
			if not offered.has(body.get_instance_id()):
				offered[body.get_instance_id()] = chance.randf() < .68
				car.clip_seen = offered
			if offered[body.get_instance_id()]:
				begin_roll(body, car)
				continue
		needs_brake = true
	if blocked_by_player and needs_brake and not car.hurrying:
		var was: float = car.waiting
		car.waiting += delta
		if was < HONK_AFTER and car.waiting >= HONK_AFTER:
			horn.position = current.get_center()
			horn.play()
		if was < EXIT_AFTER and car.waiting >= EXIT_AFTER and not car.get("response", false):
			step_out(car, current)
	elif not blocked_by_player:
		car.waiting = 0.0
	if is_instance_valid(driver):
		update_driver(car, current, needs_brake and not car.hurrying, delta)
	elif not needs_brake:
		car.pos = next.position
	return car.pos.x < -170.0 or car.pos.x > LEVEL_WIDTH + 170.0

func door(rect: Rect2, direction: int) -> Vector2:
	return rect.get_center() + Vector2(direction * 11, direction * (rect.size.y * .5 + 4))

func step_out(car: Dictionary, rect: Rect2) -> void:
	var driver := Actor.new()
	driver.wardrobe_index = 9
	driver.action_atlas = DRIVER_GESTURE
	driver.z_index = 3
	driver.position = door(rect, car.direction)
	add_child(driver)
	car.driver = driver
	car.gesture = 0.0

func update_driver(car: Dictionary, rect: Rect2, waiting: bool, delta: float) -> void:
	var driver: Actor = car.driver
	var entry := door(rect, car.direction)
	var destination := entry + Vector2(4 * car.direction, 22 * car.direction) if waiting else entry
	var before := driver.position
	driver.position = before.move_toward(destination, delta * 76.0)
	var towards := (avatar.position - driver.position).angle() if waiting else (entry - before).angle()
	driver.animate(delta, driver.position - before, towards)
	driver.action_phase = -1.0
	if waiting and driver.position.is_equal_approx(destination):
		car.gesture += delta
		var loop := fmod(float(car.gesture), 2.4)
		if loop < 0.91:
			driver.action_phase = loop / 0.91
	elif not waiting and driver.position.is_equal_approx(entry):
		driver.queue_free()
		car.driver = null

func spawn_car() -> void:
	var heading := 1 if count % 2 == 0 else -1
	var y := top_lane if heading == 1 else bottom_lane
	var x := -126.0 if heading == 1 else LEVEL_WIDTH + 24.0
	var cruise := float(107 + (count % 4) * 11)
	cars.append(make_car(Vector2(x, y), heading, cruise,
		"security" if count % 5 == 4 else MODELS[count % MODELS.size()]))
	if enable_patrols and count % 5 in [2, 4]:
		cars[-1].patrol = "k9" if count % 5 == 4 else "bakkie"
		cars[-1].model = "security"
	count += 1

func make_car(point: Vector2, heading: int, cruise: float, model: String) -> Dictionary:
	return {"pos":point, "direction":heading, "speed":cruise, "pace":cruise, "model":model,
		"hurrying":false, "waiting":0.0, "gesture":0.0, "driver":null, "damage":{}}

func spawn_police_response(scene: Vector2) -> Dictionary:
	var heading := 1 if scene.x < LEVEL_WIDTH * 0.5 else -1
	# Use the road interior so the stopped cruiser clears pavement pedestrians.
	var entry := Vector2(-126.0, top_lane - 5.0) if heading > 0 else Vector2(LEVEL_WIDTH + 24.0, lerpf(top_lane, bottom_lane, 0.60))
	var entry_area := Rect2(entry, CAR_SIZE).grow(32.0)
	for car in cars:
		if entry_area.intersects(Rect2(car.pos, CAR_SIZE)):
			return {}
	var car := make_car(entry, heading, 124.0, "security")
	car.patrol = "bakkie"
	car.response = true
	car.response_stop = clampf(scene.x - CAR_SIZE.x * 0.5, 0.0, LEVEL_WIDTH - CAR_SIZE.x)
	cars.append(car)
	return car

func line_of_sight_origin(car: Dictionary, point: Vector2) -> Vector2:
	var center: Vector2 = car.pos + CAR_SIZE * 0.5
	var direction := center.direction_to(point)
	var half_size := CAR_SIZE * 0.5
	var distance := minf(half_size.x / maxf(absf(direction.x), 0.001),
		half_size.y / maxf(absf(direction.y), 0.001))
	return center + direction * (distance + 4.0)

func begin_roll(body: Actor, car: Dictionary) -> void:
	body.road_pose = 0.0
	var facing := Vector2(float(car.direction), 0)
	var origin_z := body.z_index
	body.z_index = 7
	rolls.append({"body":body,"car":car,"age":0.0,"side":body.position.y,"facing":facing, "origin_z":origin_z})
	vehicle_clip.emit(body, facing)

func advance_rolls(delta: float) -> void:
	for i in range(rolls.size() - 1, -1, -1):
		var roll := rolls[i]
		if not is_instance_valid(roll.body):
			rolls.remove_at(i)
			continue
		var body: Actor = roll.body
		roll.age += delta
		var phase := clampf(float(roll.age) / .53,0.0,1.0)
		var bounds := Rect2(roll.car.pos,CAR_SIZE)
		var direction: Vector2 = roll.facing
		if phase < 1.0:
			var lift := sin(phase * PI)
			var x := bounds.get_center().x + direction.x * lerpf(CAR_SIZE.x * .53, -CAR_SIZE.x * .57,phase)
			body.position = Vector2(x, lerpf(roll.side,bounds.get_center().y, lift * .6) - lift * 18.0)
			body.scale = Vector2.ONE * (1.0 + lift * .26)
			body.rotation = direction.x * phase * TAU * .86
		else:
			if body.z_index == 7:
				var landing := bounds.get_center() - direction * (CAR_SIZE.x * .5 + 18.0)
				if not safe_landing.is_valid() or not safe_landing.call(landing,6.0):
					body.position = landing
				body.z_index = 0
				body.scale = Vector2.ONE
				body.rotation = 0.0
			if roll.age >= 1.65:
				body.road_pose = -1.0
				body.z_index = 0 if body.defeat_elapsed >= 0.0 or body.down_phase >= 0.0 else int(roll.origin_z)
				body.queue_redraw()
				rolls.remove_at(i)
				continue
		body.road_pose = phase
		body.queue_redraw()

func blocked(p: Vector2, radius: float = 7.0) -> bool:
	for car in cars:
		if Rect2(Vector2(car.pos), CAR_SIZE).grow(radius).has_point(p):
			return true
	return false

func impact_vehicle(contact: Vector2, heading: Vector2, aim: Vector2) -> Vector2:
	for car in cars:
		var hit := Damage.impact(Rect2(car.pos, CAR_SIZE), car.model, car.direction,
			contact, heading, aim, car.damage)
		if hit.is_finite():
			if car.has("patrol") and not car.get("deploying", false):
				patrol_hit.emit(car)
			queue_redraw()
			return hit
	return Damage.MISS

func _draw() -> void:
	for car in cars:
		var bounds := Rect2(car.pos, CAR_SIZE)
		Art.vehicle(self, bounds, "police_" + str(car.patrol) if car.has("patrol") else car.model, car.direction)
		Damage.draw(self, bounds, car.model, car.direction, car.damage)
		if car.has("patrol"):
			var center := bounds.get_center()
			draw_rect(Rect2(center + Vector2(-15,-8), Vector2(30,16)),Color("#6f8c9f"))
			draw_line(center + Vector2(-9, -10), center + Vector2(9, -10), Color("#524e63"),4)
			draw_circle(center + Vector2(-7,-10),2.4,Color("#db6b84"))
			draw_circle(center + Vector2(7,-10),2.4,Color("#65c0ff"))
			if car.get("investigate",0.0) > 0.0:
				draw_string(ThemeDB.fallback_font,center + Vector2(-4,-27),"?",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("#ead6b5"))
			if car.patrol == "k9":
				draw_string(ThemeDB.fallback_font,center+Vector2(-6,3),"K9",HORIZONTAL_ALIGNMENT_LEFT,-1,8,Color("#1f2b38"))
			if car.get("deploying",false):
				for side in [-1,1]:
					var pivot := center + Vector2(float(car.direction)*7, side*21)
					draw_line(pivot,pivot+Vector2(-10,side*12),Color("#a4bac6"),5,true)
					if car.patrol == "k9" and car.get("rear_open",false):
						var rear := pivot - Vector2(car.direction*25,0)
						draw_line(rear,rear+Vector2(-11,side*12),Color("#7997aa"),5,true)
		if int(car.damage.get("hits", 0)) >= STALL_HITS:
			Damage.draw_vapor(self, bounds, car.direction, elapsed)
		var driver: Actor = car.driver
		if is_instance_valid(driver) and car.waiting >= EXIT_AFTER and not car.hurrying:
			draw_complaint(driver.position + Vector2(0, -27), floori(car.gesture / 2.4) % 3)
		elif not car.hurrying and car.waiting >= HONK_AFTER and car.waiting < HONK_AFTER + .75:
			var top := bounds.get_center() + Vector2(car.direction * 39, -24)
			draw_arc(top, 8, -.8, .8, 11, Color("#ead39d"), 1, true)
			draw_arc(top, 12, -.83, .83, 11, Color("#ead39d"), 1, true)

func draw_complaint(at: Vector2, icon: int) -> void:
	var border := Color("#643d49")
	var light := Color("#f1d9b4")
	draw_rect(Rect2(at - Vector2(16, 14), Vector2(32, 27)), light)
	draw_rect(Rect2(at - Vector2(16, 14), Vector2(32, 27)), border, false, 1.4)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-4, 12), at + Vector2(3, 12), at + Vector2(-2, 19)]), light)
	match icon:
		0:
			draw_circle(at - Vector2(0, 3), 7.5, border, true, -1, true)
			draw_rect(Rect2(at + Vector2(-4, 2), Vector2(8, 5)), border)
			for side in [-1, 1]:
				draw_circle(at + Vector2(side * 3, -3), 1.7, light, true, -1, true)
			draw_line(at + Vector2(-2, 4), at + Vector2(2, 4), light, 1, true)
		1:
			for offset in [Vector2(-5, 0), Vector2(0, -3), Vector2(5, 0), Vector2(0, 3)]:
				draw_circle(at + offset, 5, border, true, -1, true)
			for offset in [Vector2(-10, -7), Vector2(9, -6), Vector2(7, 6)]:
				draw_line(at + offset - Vector2(2, 0), at + offset + Vector2(2, 0), border, 1.4, true)
				draw_line(at + offset - Vector2(0, 2), at + offset + Vector2(0, 2), border, 1.4, true)
		2:
			draw_circle(at, 8.5, Color("#ac5a53"), true, -1, true)
			draw_line(at + Vector2(-5, -4), at + Vector2(-1, -2), light, 1.4, true)
			draw_line(at + Vector2(1, -2), at + Vector2(5, -4), light, 1.4, true)
			draw_arc(at + Vector2(0, 6), 4, PI*1.13, TAU*.94, 9, light, 1.1, true)
