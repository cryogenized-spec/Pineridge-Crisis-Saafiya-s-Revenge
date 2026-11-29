extends Node2D
## An optional story visit whose floors share the chapter's player and inventory.
signal moved_floor(destination: Vector2)

const Actor := preload("res://scripts/actor.gd")
const Encounter := preload("res://scripts/encounter.gd")
const GroundDecals := preload("res://scripts/ground_decals.gd")
const Feedback := preload("res://scripts/character_feedback.gd")
const Struggle := preload("res://scripts/house_struggle.gd")
const WeaponVisual := preload("res://scripts/weapon_visual.gd")
const CHAIR_ART := preload("res://assets/props/rendered/jacobs_chair.png")
const Props := preload("res://scripts/prop_library.gd")
const Wheel := preload("res://scripts/house_action_wheel.gd")
const Dialogue := preload("res://scripts/house_dialogue.gd")
const OWNER_PORTRAIT := preload("res://assets/ui/jacobs_house/jacobs.png")
const LOOTER_PORTRAIT := preload("res://assets/ui/jacobs_house/looter.png")
const KNOCK := preload("res://assets/audio/jacobs_door_knock.wav")
const LOWER_ART := preload("res://assets/environment/interiors/jacobs_ground.png")
const UPPER_ART := preload("res://assets/environment/interiors/jacobs_upper.png")
const KNOCK_ATLAS := preload("res://assets/characters/reactions/knock_07.png")
const DAZED := preload("res://scripts/house_dazed.gdshader")
const STAGGER_FORWARD := preload("res://assets/characters/sprite_kit/saafiya_stagger_forward.png")
const STAGGER_BACKWARD := preload("res://assets/characters/sprite_kit/saafiya_stagger_backward.png")
const VIEW := Rect2(2590, 26, 900, 506)
const BUILDING := Rect2(92, 116, 716, 310)
const PATIO := Rect2(308, 40, 280, 103)
const FRONT := Vector2(1972, 286)
const BACK := Vector2(2110, 116)
const OWNER_AT := Vector2(2137, 84)
const ENTRY := Vector2(448, 394)
const PATIO_EXIT := Vector2(448, 91)
const STAIR := Vector2(746, 367)
const LOOTER_AT := Vector2(607, 312)
const LOCKED_DOOR := Vector2(607, 286)
const CLUB_AT := Vector2(510, 251)
const PANTRY := Rect2(103, 125, 300, 89)
const PANTRY_GATE := Rect2(301, 215, 64, 12)
const PANTRY_DOOR := Vector2(333, 224)
const PANTRY_ANCHOR := Vector2(333, 244)
const CHAIR_AT := Vector2(685, 328)
const DAZE_DURATION := 1.55
const BALANCE := preload("res://balance/jacobs_house.tres")
const LOOTERS := [
	[1, Vector2(575, 318), 0, "kitchen", 3],
	[1, Vector2(725, 294), 6, "stairs", 4],
	[1, CLUB_AT + Vector2(0, -14), 4, "club", 5],
	[1, Vector2(355, 348), 2, "lounge", 4],
	[2, LOOTER_AT, 7, "knocker", 3],
	[2, Vector2(266, 192), 9, "bedroom", 4],
	[2, Vector2(378, 203), 2, "wardrobe", 3],
	[2, Vector2(344, 251), 6, "corner", 5],
]
const PARLOR := [Rect2(122,242,56,124), Rect2(233,273,102,53), Rect2(196,367,106,32), Rect2(114,132,270,16)]
const KITCHEN := [Rect2(530, 138, 233, 44), Rect2(691, 183, 72, 57), Rect2(546, 226, 103, 57)]
const BEDROOM := [Rect2(142, 149, 114, 76), Rect2(353, 143, 54, 102), Rect2(143, 242, 74, 26)]
const DOWN_WALLS := [
	Rect2(92, 110, 331, 14), Rect2(475, 110, 333, 14),
	Rect2(413, 140, 12, 137), Rect2(470, 270, 12, 104),
	Rect2(92,215,209,12), Rect2(365,215,49,12), Rect2(404,121,12,100)
]
const UP_WALLS := [
	Rect2(92, 279, 181, 14), Rect2(327, 279, 481, 14),
	Rect2(446, 117, 14, 170)
]
const GOLD := Color("#edc88f")
const PAPER := Color("#e9d7b9")

enum Condition { ACTIVE, COMPLIANT, RESTRAINED, SUBDUED, UNCONSCIOUS, DEAD }

var floor_number := 0
var battle: Encounter
var wheel: Wheel
var struggle: Struggle
var grapplers: Array[Dictionary] = []
var grab_guard := 0.0
var escape_shot: Dictionary = {}
var finishing_shot: Dictionary = {}
var pantry_locked := false
var pantry_grip := false
var door_span := .18
var downstairs_noise := 0
var upstairs_alert := false
var chair_thrown := false
var flying_chair: Dictionary = {}
var chair_follow := -1.0
var looters: Array[Dictionary] = []
var floor_decals: Array[GroundDecals] = [null]
var floor_paths: Array[AStarGrid2D] = [null]
var wheel_target: Dictionary = {}
var highlighted: Dictionary = {}
var spoken: Feedback
var family_voice: Feedback
var dazed_view: ColorRect
var stagger_time := 0.0
var stagger_direction := Vector2.RIGHT
var back_unlocked := false
var club_taken := false
var family_safe := false
var owner_spoken := false
var shots_inside := 0
var hero: Actor
var dialogue: Dialogue
var resident: Actor
var knock_audio: AudioStreamPlayer2D
var elapsed := 0.0
var quest_notice := ""
var notice_left := 0.0

func configure(player: Actor, encounter: Encounter) -> void:
	hero = player
	battle = encounter

func _ready() -> void:
	resident = Actor.new()
	resident.wardrobe_index = 2
	resident.position = OWNER_AT
	resident.z_index = 2
	add_child(resident)
	for floor_id in [1, 2]:
		var decals := GroundDecals.new()
		decals.configure([], "jacobs_%d" % floor_id)
		decals.z_index = 1
		decals.hide()
		add_child(decals)
		floor_decals.append(decals)
		floor_paths.append(make_paths(floor_id))
	for description in LOOTERS:
		add_looter(description)
	struggle = Struggle.new()
	add_child(struggle)
	struggle.escaped.connect(win_struggle)
	struggle.overwhelmed.connect(lose_struggle)
	wheel = Wheel.new()
	add_child(wheel)
	spoken = Feedback.new()
	spoken.z_index = 8
	add_child(spoken)
	family_voice = Feedback.new()
	family_voice.position = VIEW.position + LOCKED_DOOR
	family_voice.z_index = 7
	add_child(family_voice)
	var overlay := CanvasLayer.new()
	overlay.layer = 2
	add_child(overlay)
	dazed_view = ColorRect.new()
	dazed_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dazed_view)
	dazed_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var material := ShaderMaterial.new()
	material.shader = DAZED
	dazed_view.material = material
	dazed_view.hide()
	dialogue = Dialogue.new()
	add_child(dialogue)
	knock_audio = AudioStreamPlayer2D.new()
	knock_audio.position = VIEW.position + LOCKED_DOOR
	knock_audio.stream = KNOCK
	knock_audio.volume_db = -13
	knock_audio.max_distance = 440.0
	add_child(knock_audio)

func indoors() -> bool:
	return floor_number > 0

func destination() -> Vector2:
	return VIEW.get_center()

func interact() -> bool:
	if pantry_grip:
		pantry_grip = false
		return true
	var point := hero.position
	if floor_number == 0:
		if point.distance_to(OWNER_AT) <= 38.0:
			talk_to_owner()
			return true
		if point.distance_to(FRONT) <= 28.0 or point.distance_to(BACK) <= 27.0:
			var front := point.distance_to(FRONT) <= 28.0
			if (front and battle.inventory.ridge_house_key) or (not front and back_unlocked):
				change_floor(1, ENTRY if front else PATIO_EXIT)
			elif not front:
				notify("The back door is bolted from inside.")
			else:
				notify("The house is locked. Someone is behind it.")
			return true
		return false
	var local := point - VIEW.position
	if floor_number == 1:
		if local.distance_to(PANTRY_DOOR) <= 32.0 and local.y >= PANTRY_DOOR.y - 5.0:
			operate_pantry()
		elif local.distance_to(ENTRY) <= 27.0:
			change_floor(0, FRONT)
		elif local.distance_to(PATIO_EXIT) <= 26.0:
			if back_unlocked:
				change_floor(0, BACK)
			else:
				back_unlocked = true
				notify("Back door unbolted.")
		elif local.distance_to(STAIR) <= 30.0:
			change_floor(2, STAIR)
		else:
			return false
	elif local.distance_to(STAIR) <= 30.0:
		change_floor(1, STAIR)
	elif local.distance_to(LOCKED_DOOR) <= 35.0 and house_clear():
		check_family()
	elif not looters[4].down and looters[4].state == "pleading" \
			and point.distance_to(looters[4].body.position) <= 46.0:
		talk_to_looter()
	elif local.distance_to(LOCKED_DOOR) <= 44.0:
		notify("Jacobs’s family is inside. Secure both floors first.")
	else:
		return false
	return true

func change_floor(next_floor: int, point: Vector2) -> void:
	pantry_grip = false
	if next_floor != 2:
		flying_chair = {}
	floor_number = next_floor
	battle.active_house_floor = next_floor
	elapsed = 0.0
	quest_notice = ""
	if struggle.active():
		struggle.cancel()
		release_grapple()
	wheel.dismiss()
	wheel.show_hint(false)
	highlighted = {}
	spoken.hide()
	family_voice.visible = next_floor == 2
	knock_audio.stop()
	for floor_id in [1, 2]:
		floor_decals[floor_id].visible = floor_id == next_floor
	for looter in looters:
		show_looter(looter)
	moved_floor.emit(point + VIEW.position if indoors() else point)
	if next_floor == 2 and downstairs_noise >= BALANCE.upstairs_alert_shots and not upstairs_alert:
		alert_upstairs()
	if next_floor == 1:
		for index in [0, 1]:
			var looter := looters[index]
			if looter.state == "idle" and not looter.down:
				alert(looter)
				plead(looter, "Don’t shoot us, please!" if index == 0 else "Ngiyacela, ungasidubuli!")
	queue_redraw()

func talk_to_owner() -> void:
	owner_spoken = true
	if family_safe:
		dialogue.show_dialogue("Mr. Jacobs", OWNER_PORTRAIT, [
			{"hero":true, "text":"Your family is safe. They’re still together upstairs."},
			{"text":"Thank God. I’ll stay with them until the police get here. Thank you."}
		])
	elif battle.inventory.ridge_house_key:
		dialogue.show_dialogue("Mr. Jacobs", OWNER_PORTRAIT, [
			{"text":"You have the key. My wife and children are in the room upstairs. I’ll wait here for the police."}
		])
	else:
		dialogue.show_dialogue("Mr. Jacobs", OWNER_PORTRAIT, [
			{"hero":true, "text":"What are you doing out here? It’s dangerous."},
			{"text":"I’m Jacobs. Looters forced their way into my house. I hid until the passage cleared, slipped out and locked the front door behind me."},
			{"text":"My wife and children are still inside. They barricaded the room upstairs. The back door is bolted. I’ve called the police, but I don’t know when they’ll get here.",
			"replies":[
				{"label":"I’ll check on your family.", "action": owner_reply.bind(0)},
				{"label":"How do I find their room?", "action": owner_reply.bind(1)},
				{"label":"What did the police say?", "action": owner_reply.bind(2)}
			]}
		])

func owner_reply(reply: int) -> void:
	var replies := [
		"Thank you. Tell them I sent you. Please, take the key.",
		"Take the stairs by the kitchen. It’s the shut door off the landing. Tell them I sent you and they’ll answer.",
		"They said they’d send someone. They couldn’t tell me when. If you go in, this will open the front door."
	]
	dialogue.show_dialogue("Mr. Jacobs", OWNER_PORTRAIT, [{"text":replies[reply]}], "Take the house key", accept_request)

func accept_request() -> void:
	battle.inventory.ridge_house_key = true
	notify("House key added. Check on the family upstairs.")

func talk_to_looter() -> void:
	dialogue.show_dialogue("Looter", LOOTER_PORTRAIT, [
		{"text":"I thought this was a way out. I didn’t know there was anyone in there."},
		{"hero":true, "text":"There’s a family behind that door. Step back and wait for the police."}
	], "Ask him to wait", settle_looter.bind(looters[4]))

func check_family() -> void:
	if family_safe:
		notify("The family is safe in the upstairs room.")
		return
	family_safe = true
	family_voice.show_caption("We’re all here. Tell him we’re safe.", 4.0)
	notify("Family safe. Return to Mr. Jacobs behind the tree.")

func notify(message: String) -> void:
	quest_notice = message
	notice_left = 3.8
	queue_redraw()

func blocked(world_point: Vector2, radius: float = 7.0) -> bool:
	return floor_blocked(world_point - VIEW.position, floor_number, radius)

func floor_blocked(point: Vector2, floor_id: int, radius: float) -> bool:
	if floor_id == 1 and pantry_locked and PANTRY_GATE.grow(radius).has_point(point):
		return true
	if not BUILDING.grow(-radius).has_point(point) and not (floor_id == 1 and PATIO.grow(-radius).has_point(point)):
		return true
	var solids := PARLOR + KITCHEN + DOWN_WALLS if floor_id == 1 else BEDROOM + UP_WALLS
	for area in solids:
		if area.grow(radius).has_point(point):
			return true
	return false

func objective() -> String:
	if pantry_grip:
		return "Hold the door and walk right to pull it shut  ·  E release"
	if not quest_notice.is_empty():
		return quest_notice
	if indoors() and not find_subdued(get_global_mouse_position()).is_empty():
		return "Right click  ·  Finish the subdued looter" if can_finish_subdued() else "Looter subdued"
	var point := hero.position
	var local := point - VIEW.position
	if floor_number == 1:
		if local.distance_to(PANTRY_DOOR) <= 32.0 and local.y >= PANTRY_DOOR.y - 5.0:
			return "E  ·  Unlock the pantry" if pantry_locked else "E  ·  Grip the pantry door"
		if local.distance_to(ENTRY) <= 27:
			return "E  ·  Front door to Upper Pineridge"
		if local.distance_to(PATIO_EXIT) <= 26:
			return "E  ·  Step out to the lawn" if back_unlocked else "E  ·  Unbolt the back door"
		if local.distance_to(STAIR) <= 30:
			return "E  ·  Go upstairs"
	elif floor_number == 2:
		if local.distance_to(STAIR) <= 30:
			return "E  ·  Go downstairs"
		if local.distance_to(LOCKED_DOOR) <= 35 and house_clear():
			return "E  ·  Check on the family"
		if not looters[4].down and looters[4].state == "pleading" \
				and point.distance_to(looters[4].body.position) <= 46:
			return "E  ·  Speak to the upstairs looter"
	if indoors():
		return "Family safe  ·  Return to Mr. Jacobs" if family_safe else "Secure the house and check on the family upstairs."
	if point.distance_to(OWNER_AT) <= 44:
		return "E  ·  Speak to Mr. Jacobs" if owner_spoken else "E  ·  Speak to the man behind the tree"
	if point.distance_to(FRONT) <= 34 or point.distance_to(BACK) <= 34:
		return "E  ·  Check the door"
	if point.y < 383 and point.x > 1850 and not battle.inventory.ridge_house_key:
		return "Someone is sheltering behind the Jacobs house."
	return ""

func _process(delta: float) -> void:
	notice_left = maxf(0.0, notice_left - delta)
	if notice_left <= 0.0:
		quest_notice = ""
	advance_unwatched_off_floor(delta)
	for looter in looters:
		if looter.condition == Condition.SUBDUED:
			advance_blood_loss(looter, delta)
	if not indoors():
		var distance := hero.position.distance_to(OWNER_AT)
		if distance < 48.0 or (distance < 200.0 and battle.stage_trace(OWNER_AT, hero.position) == hero.position):
			resident.animate(delta, Vector2.ZERO, (hero.position - OWNER_AT).angle())
		return
	if not pantry_grip:
		door_span = move_toward(door_span, 1.0 if pantry_locked else .18, delta * 4.0)
	grab_guard = maxf(0.0, grab_guard - delta)
	struggle.advance(delta)
	var ready := not struggle.active() and battle.player_hp > 0 and not dialogue.open and not battle.inventory_open() and stagger_time <= 0.0
	highlighted = (wheel_target if wheel.open else action_target()) if ready else {}
	wheel.show_hint(not highlighted.is_empty())
	spoken.position = hero.position + Vector2(0, -9)
	spoken.advance(delta)
	family_voice.advance(delta)
	if dialogue.open or wheel.open or battle.inventory_open():
		return
	step_chair(delta)
	for looter in looters:
		if looter.house_floor == floor_number and not looter.escaped:
			step_looter(looter, delta)
	queue_redraw()

func _draw() -> void:
	if floor_number == 0:
		if not battle.inventory.ridge_house_key:
			world_marker(OWNER_AT + Vector2(0, -24), "MR. JACOBS" if owner_spoken else "SHELTERING MAN")
		return
	draw_set_transform(VIEW.position)
	draw_rect(Rect2(Vector2.ZERO, VIEW.size), Color("#24222b"))
	draw_rect(Rect2(14, 14, VIEW.size.x - 28, VIEW.size.y - 28), Color("#3d323c"), false, 1)
	if floor_number == 1:
		draw_lower()
	else:
		draw_upper()
	draw_set_transform(Vector2.ZERO)
	if not highlighted.is_empty() and valid(highlighted):
		var at: Vector2 = highlighted.body.position + Vector2(0, 13)
		draw_arc(at, 11.0, .15, PI - .15, 18, Color("#8cd7f0"), 1.5, true)
	if stagger_time > 0.0:
		draw_stagger_stars()
	if not flying_chair.is_empty():
		var flight: float = flying_chair.age / BALANCE.chair_flight_seconds
		var point: Vector2 = flying_chair.start.lerp(flying_chair.end, flight)
		point.y -= sin(flight * PI) * 30.0
		draw_set_transform(point, flight * 3.9)
		draw_texture_rect(CHAIR_ART, Rect2(-16, -16, 32, 32), false)
		draw_set_transform(Vector2.ZERO)

func draw_stagger_stars() -> void:
	for i in range(4):
		var angle := stagger_time * -9.0 + i * TAU / 4.0
		var at := hero.position + Vector2(cos(angle) * 14.0, -23.0 + sin(angle) * 5.0)
		var star := PackedVector2Array()
		for point in range(8):
			var radius := 3.4 if point % 2 == 0 else 1.2
			star.append(at + Vector2.from_angle(point * TAU / 8.0) * radius)
		draw_colored_polygon(star, Color(1.0, .85, .48, minf(1.0, stagger_time * 4.0)))

func draw_lower() -> void:
	draw_texture_rect(LOWER_ART, Rect2(Vector2.ZERO, VIEW.size), false)
	room_label(Vector2(184, 160), "PANTRY")
	room_label(Vector2(212, 259), "LOUNGE")
	draw_pantry_door()
	room_label(Vector2(557, 205), "KITCHEN")
	world_marker(PATIO_EXIT, "BACK DOOR" if back_unlocked else "BACK DOOR · BOLTED")
	if not club_taken and not looters[2].down:
		draw_set_transform(VIEW.position + CLUB_AT, -.36)
		draw_texture_rect(Props.texture("club_icon"), Rect2(-6, -14, 12, 28), false)
		draw_set_transform(VIEW.position)
	world_marker(ENTRY, "FRONT DOOR")
	world_marker(STAIR, "UPSTAIRS")

func draw_upper() -> void:
	draw_texture_rect(UPPER_ART, Rect2(Vector2.ZERO, VIEW.size), false)
	var clock := clampf(elapsed - .16, 0.0, 1.0)
	if looters[4].state == "idle" and not looters[4].down and (absf(clock - .24) < .055 or absf(clock - .46) < .055):
		draw_line(Vector2(593, 267), Vector2(586, 258), GOLD, 1.8, true)
		draw_line(Vector2(618, 267), Vector2(626, 259), GOLD, 1.8, true)
	if upstairs_alert and not chair_thrown:
		draw_texture_rect(CHAIR_ART, Rect2(CHAIR_AT + Vector2(-13, -13), Vector2(26, 26)), false)
	room_label(Vector2(270, 153), "OPEN ROOM")
	room_label(Vector2(563, 199), "BARRICADED ROOM")
	world_marker(STAIR, "DOWNSTAIRS")

func room_label(point: Vector2, words: String) -> void:
	draw_string(ThemeDB.fallback_font, point, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, PAPER)

func world_marker(point: Vector2, words: String) -> void:
	var width := ThemeDB.fallback_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_circle(point, 3.2, GOLD, true, -1, true)
	draw_rect(Rect2(point + Vector2(-width*.5-5, -23), Vector2(width+10, 17)), Color("#26202b"))
	draw_string(ThemeDB.fallback_font, point + Vector2(-width*.5, -10), words,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GOLD)

func add_looter(description: Array) -> void:
	var floor_id: int = description[0]
	var actor := Actor.new()
	actor.wardrobe_index = description[2]
	actor.position = VIEW.position + Vector2(description[1])
	actor.z_index = 2
	actor.hide()
	add_child(actor)
	var feedback := Feedback.new()
	feedback.position = actor.position
	feedback.z_index = 7
	feedback.hide()
	add_child(feedback)
	var prop := Sprite2D.new()
	if description[3] == "club":
		prop.texture = Props.texture("club_icon")
	elif description[3] == "bedroom":
		prop.texture = Props.texture("blade_icon")
	elif description[3] == "wardrobe":
		prop.texture = preload("res://assets/ui/inventory/pillow_sack.png")
	prop.scale = Vector2.ONE * 0.105
	prop.z_index = 1
	prop.hide()
	actor.add_child(prop)
	var prefix := "res://assets/characters/reactions/house_"
	looters.append({
		"body": actor, "feedback": feedback, "attachment": prop, "house_floor": floor_id,
		"decals": floor_decals[floor_id], "kind": "pillow_sack" if description[3] == "wardrobe" else "unarmed", "hp": 2, "down": false,
		"escaped": false, "fall_variant": looters.size(), "male_voice": true, "stolen": -1,
		"hidden": description[3] == "wardrobe", "nerve": 0.0, "unwatched": 0.0,
		"secured_at": Vector2.ZERO, "condition": Condition.ACTIVE, "on_collapse": classify_collapse,
		"role": description[3], "resolve": description[4], "state": "idle",
		"noticed": false, "yield_clock": 0.0, "withdraw": 0.0, "cooldown": 0.0,
		"swing": -1.0, "landed": false, "heard_warning": false, "pressure": 0.0,
		"hands": load(prefix + "yield_%02d.png" % actor.wardrobe_index),
		"strike": Encounter.MELEE_SWINGS[4] if description[3] == "club" else load(prefix + "shove_%02d.png" % actor.wardrobe_index),
	})

func show_looter(looter: Dictionary) -> void:
	var present: bool = looter.house_floor == floor_number and not looter.escaped and not looter.hidden
	looter.body.visible = present
	looter.feedback.visible = present

func make_paths(floor_id: int) -> AStarGrid2D:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, 65, 37)
	grid.cell_size = Vector2.ONE * 14.0
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in range(grid.region.size.y):
		for x in range(grid.region.size.x):
			var cell := Vector2i(x, y)
			grid.set_point_solid(cell, floor_blocked(grid.get_point_position(cell), floor_id, 7.0))
	return grid

func trace(from: Vector2, to: Vector2) -> Vector2:
	var samples := maxi(1, ceili(from.distance_to(to) / 4.0))
	var previous := from
	for i in range(1, samples + 1):
		var point := from.lerp(to, float(i) / samples)
		if blocked(point, 2.0):
			return previous
		previous = point
	return to

func route_cell(grid: AStarGrid2D, point: Vector2) -> Vector2i:
	var cell := Vector2i((point / grid.cell_size).round())
	if grid.is_in_boundsv(cell) and not grid.is_point_solid(cell):
		return cell
	var nearest := INF
	var best := Vector2i(-1, -1)
	for y in range(-2, 3):
		for x in range(-2, 3):
			var candidate := cell + Vector2i(x, y)
			if grid.is_in_boundsv(candidate) and not grid.is_point_solid(candidate):
				var distance := point.distance_squared_to(grid.get_point_position(candidate))
				if distance < nearest:
					nearest = distance
					best = candidate
	return best

func walk_toward(actor: Actor, destination_point: Vector2, speed: float, delta: float) -> Vector2:
	var goal := destination_point
	if trace(actor.position, goal) != goal:
		var grid := floor_paths[floor_number]
		var from := route_cell(grid, actor.position - VIEW.position)
		var to := route_cell(grid, goal - VIEW.position)
		if not grid.is_in_boundsv(from) or not grid.is_in_boundsv(to):
			return Vector2.ZERO
		var path := grid.get_point_path(from, to)
		if path.size() < 2:
			return Vector2.ZERO
		goal = VIEW.position + path[1]
	var start := actor.position
	var step := start.move_toward(goal, speed * delta)
	if not blocked(Vector2(step.x, start.y), 6.0):
		actor.position.x = step.x
	if not blocked(Vector2(actor.position.x, step.y), 6.0):
		actor.position.y = step.y
	return actor.position - start

func alert(looter: Dictionary) -> void:
	if not looter.noticed:
		looter.noticed = true
		looter.feedback.show_alert("!")

func plead(looter: Dictionary, words: String) -> void:
	set_behaviour(looter, "pleading", Condition.COMPLIANT)
	looter.yield_clock = 0.0
	looter.withdraw = .92
	looter.swing = -1.0
	looter.attachment.hide()
	looter.feedback.show_caption(words, 4.0)

func valid(looter: Dictionary) -> bool:
	return looter.house_floor == floor_number and not looter.down and not looter.escaped and not looter.hidden and looter.state != "confined"

func step_looter(looter: Dictionary, delta: float) -> void:
	var body: Actor = looter.body
	var feedback: Feedback = looter.feedback
	feedback.advance(delta)
	if looter.down:
		battle.advance_collapse(looter, delta)
		return
	if battle.player_hp <= 0 or looter.state == "confined":
		return
	if looter.hidden:
		if floor_number != 2 or hero.position.x - VIEW.position.x > 439.0 or hero.position.y - VIEW.position.y >= 265.0:
			return
		looter.hidden = false
		body.position = VIEW.position + Vector2(338, 188)
		show_looter(looter)
		alert(looter)
		plead(looter, "All right! I’ve got the stuff here.")
		looter.attachment.show()
	if battle.step_blade_stagger(looter, delta, blocked):
		return
	var offset := hero.position - body.position
	var distance := offset.length()
	var seen := distance < BALANCE.awareness_range and trace(body.position, hero.position) == hero.position
	var training_on := seen and weapon_ready() and Vector2.from_angle(hero.facing).dot(-offset.normalized()) > .84
	if training_on:
		change_pressure(looter, BALANCE.aimed_pressure_per_second * delta)
	elif not seen:
		change_pressure(looter, -BALANCE.unwatched_decay_per_second * delta)
	var step := Vector2.ZERO
	var heading := offset.angle()
	body.action_phase = -1.0
	if looter.state == "grabbing":
		body.action_atlas = looter.strike
		body.action_phase = .53
		body.animate(delta, Vector2.ZERO, heading)
		return
	if looter.state == "armed":
		step_armed(looter, delta, seen)
		body.animate(delta, Vector2.ZERO, heading)
		return
	if looter.state == "reeling":
		looter.cooldown -= delta
		if looter.cooldown <= 0.0:
			set_behaviour(looter, "rushing", Condition.ACTIVE)
		else:
			step = walk_toward(body, body.position - offset.normalized() * 25.0, 32.0, delta)
			body.animate(delta, step, heading)
			feedback.position = body.position
			return
	if looter.state == "idle":
		match looter.role:
			"knocker":
				step_knocker(looter, delta, seen and distance < BALANCE.knocker_notice_distance)
				if looter.state == "idle":
					heading = Vector2.UP.angle()
			"club":
				if training_on and not looter.heard_warning:
					looter.heard_warning = true
					feedback.show_caption("Don’t shoot! Guys?", 3.1)
				elif seen and distance < 110.0 and not training_on and (shots_inside > 0 or looters[0].noticed) \
						and Vector2.from_angle(hero.facing).dot(-offset.normalized()) < -.18:
					set_behaviour(looter, "rushing", Condition.ACTIVE)
			"lounge", "bedroom", "corner":
				if seen and distance < 118.0:
					if upstairs_alert and looter.role != "lounge":
						set_behaviour(looter, "rushing", Condition.ACTIVE)
						if looter.role == "bedroom":
							looter.kind = "knife"
							looter.attachment.show()
					else:
						alert(looter)
						plead(looter, "Okay! I’ll stay here.")
			"chair":
				if seen and distance < BALANCE.chair_trigger_distance and flying_chair.is_empty() and not chair_thrown:
					chair_thrown = true
					flying_chair = {"start": body.position, "end": hero.position, "age": 0.0}
					set_behaviour(looter, "rushing", Condition.ACTIVE)
	if looter.state in ["pleading", "waiting"]:
		if looter.state == "pleading" and looter.role in ["kitchen", "stairs"]:
			var club := looters[2]
			var distracted := seen and distance < 140.0 and Vector2.from_angle(hero.facing).dot(-offset.normalized()) < -.25
			if club.heard_warning and club.state == "idle" and not club.down and distracted:
				looter.pressure += delta
				if looter.pressure > 1.15:
					set_behaviour(looter, "rushing", Condition.ACTIVE)
					return
			else:
				looter.pressure = 0.0
		looter.yield_clock = minf(1.0, float(looter.yield_clock) + 2.4 * delta)
		if looter.state == "pleading" and looter.withdraw > 0.0:
			looter.withdraw -= delta
			step = walk_toward(body, body.position - offset.normalized() * 35.0, 20.0, delta)
		body.action_atlas = looter.hands
		body.action_phase = float(looter.yield_clock) * (6.0 / 11.0)
		if looter.yield_clock >= 1.0 and not step.is_zero_approx():
			body.action_phase = (7.0 + fposmod(body.gait_phase * 4.0, 1.0) * 4.0) / 11.0
	elif looter.state == "rushing":
		step = rush(looter, delta, distance, offset)
	elif looter.state in ["escorted", "pantry_wait", "fleeing"]:
		step = step_custody(looter, delta, seen, distance)
		heading = step.angle() if not step.is_zero_approx() else body.facing
		if looter.state in ["escorted", "pantry_wait"]:
			body.action_atlas = looter.hands
			body.action_phase = (7.0 + fposmod(body.gait_phase * 4.0, 1.0) * 4.0) / 11.0 if not step.is_zero_approx() else 6.0 / 11.0
	body.animate(delta, step, heading, false, looter.state == "rushing")
	feedback.position = body.position
	if looter.attachment is Sprite2D and looter.attachment.visible:
		battle.position_held_prop(body, looter.attachment, looter.swing >= 0.0, 0.38 - float(looter.swing))

func step_knocker(looter: Dictionary, delta: float, seen: bool) -> void:
	if seen and hero.position.y - VIEW.position.y >= 298:
		knock_audio.stop()
		alert(looter)
		plead(looter, "Okay, okay. I’m done!")
		return
	var before := elapsed
	elapsed = fmod(elapsed + delta, 2.5)
	if before < .20 and elapsed >= .20:
		knock_audio.play()
	looter.body.action_atlas = KNOCK_ATLAS
	looter.body.action_phase = clampf(elapsed - .16, 0.0, 1.0)

func rush(looter: Dictionary, delta: float, distance: float, offset: Vector2) -> Vector2:
	var body: Actor = looter.body
	var club: bool = looter.role == "club"
	if club and not club_taken:
		var prop_at := VIEW.position + CLUB_AT
		if body.position.distance_to(prop_at) > 13.0:
			return walk_toward(body, prop_at, 88.0, delta)
		club_taken = true
		looter.kind = "cudgel"
		looter.attachment.show()
	var reach := 24.0 if club else 20.0
	if not club and looter.role != "bedroom" and distance < 23.0 and try_grab(looter):
		return Vector2.ZERO
	var clear := trace(body.position, hero.position) == hero.position
	looter.cooldown = maxf(0.0, float(looter.cooldown) - delta)
	if looter.swing < 0.0:
		if distance > reach or not clear:
			return walk_toward(body, hero.position, 143.0 if club else 110.0, delta)
		if looter.cooldown > 0.0:
			return Vector2.ZERO
		looter.swing = 0.0
		looter.landed = false
	looter.swing += delta
	body.action_atlas = looter.strike
	body.action_phase = clampf(float(looter.swing) / .34, 0.0, 1.0)
	if not looter.landed and looter.swing >= .15:
		looter.landed = true
		if clear and distance <= reach + 5.0:
			if looter.kind == "knife":
				battle.hurt_player(offset.normalized(), 1, false, floor_decals[floor_number])
			else:
				receive_hit(club, offset.normalized())
	if looter.swing >= .34:
		looter.swing = -1.0
		looter.cooldown = 1.15 if club else 1.35
	return Vector2.ZERO

func receive_hit(club: bool, direction: Vector2) -> void:
	var forward := Vector2.from_angle(hero.facing).dot(direction) > 0.0
	if not battle.hurt_player(direction, 2 if club and forward else 1, true):
		return
	stagger_direction = direction
	stagger_time = DAZE_DURATION if club else maxf(stagger_time, .70)
	if battle.player_hp <= 0:
		return
	hero.play_gesture(STAGGER_FORWARD if forward else STAGGER_BACKWARD, .52, hero.facing)
	if club:
		for looter in looters:
			if valid(looter) and looter.state == "pleading" and looter.role in ["kitchen", "stairs", "lounge"]:
				set_behaviour(looter, "rushing", Condition.ACTIVE)

func stagger_movement(delta: float) -> Vector2:
	if stagger_time <= 0.0:
		return Vector2.ZERO
	stagger_time = maxf(0.0, stagger_time - delta)
	var strength := smoothstep(0.0, DAZE_DURATION, stagger_time)
	var shader_material := dazed_view.material as ShaderMaterial
	shader_material.set_shader_parameter("strength", strength)
	shader_material.set_shader_parameter("drift", stagger_direction)
	dazed_view.visible = indoors() and strength > .02
	if not indoors() or battle.player_hp <= 0 or hero.gesture_time <= 0.0:
		return Vector2.ZERO
	var wobble := sin(stagger_time * 18.0) * 12.0
	return (stagger_direction * 65.0 + stagger_direction.orthogonal() * wobble) * delta

func resolve_shot(origin: Vector2, direction: Vector2) -> void:
	shots_inside += 1
	if floor_number == 1:
		downstairs_noise += 1
		if not upstairs_alert and downstairs_noise >= BALANCE.upstairs_alert_shots:
			alert_upstairs()
			notify("You hear movement upstairs.")
	propagate_gunfire(origin)
	if not finishing_shot.is_empty():
		floor_decals[floor_number].impact(finishing_shot.body.position, direction, .83)
		battle.shots_hit += 1
		return
	if not escape_shot.is_empty():
		var target := escape_shot
		target.subdued = true
		target.condition = Condition.SUBDUED
		target.subdued_time = BALANCE.critical_bleed_seconds
		target.bleed_clock = BALANCE.bleed_pool_interval
		battle.hit_enemy(target, int(target.hp), direction)
		battle.shots_hit += 1
		return
	var stop := trace(origin, origin + direction * Encounter.ACTION_REACH)
	var closest := origin.distance_to(stop) + .1
	var target: Dictionary = {}
	for looter in looters:
		if not valid(looter):
			continue
		var point: Vector2 = looter.body.position
		if (point - origin).dot(direction) < 0.0:
			continue
		var contact := Geometry2D.get_closest_point_to_segment(point, origin, stop)
		var distance := origin.distance_to(contact)
		if point.distance_to(contact) <= 15.0 and distance < closest and trace(contact, point) == point:
			closest = distance
			target = looter
	if not target.is_empty():
		var body: Actor = target.body
		var wall := trace(body.position, body.position + direction * 36.0)
		if wall.distance_to(body.position) < 33.0:
			floor_decals[floor_number].impact(wall + direction * 1.8, direction.orthogonal(), .54)
		battle.hit_enemy(target, 1, direction)
		battle.shots_hit += 1
		if target.role == "knocker":
			knock_audio.stop()
	for looter in looters:
		if valid(looter) and looter.state == "idle" and looter.role not in ["club", "chair"]:
			alert(looter)
			plead(looter, "Wait! Don’t shoot!")

func weapon_ready() -> bool:
	return battle.has_firearm() and battle.rounds[battle.slot] > 0 and battle.reload_clock <= 0.0

func action_target() -> Dictionary:
	if not indoors() or battle.player_hp <= 0 or stagger_time > 0.0:
		return {}
	var chosen: Dictionary = {}
	var best := INF
	var aim := (get_global_mouse_position() - hero.position).normalized()
	for looter in looters:
		if not valid(looter) or not looter.state in ["idle", "pleading", "waiting", "rushing", "armed", "escorted", "pantry_wait"]:
			continue
		var point: Vector2 = looter.body.position
		var offset := point - hero.position
		var distance := offset.length()
		var score := distance + (1.0 - aim.dot(offset.normalized())) * 86.0
		if distance <= BALANCE.action_range and score < best and trace(hero.position, point) == point:
			best = score
			chosen = looter
	return chosen

func open_actions() -> bool:
	if dialogue.open or battle.inventory_open() or struggle.active():
		return false
	wheel_target = action_target()
	if wheel_target.is_empty():
		return false
	wheel.present(action_scores(wheel_target))
	return true

func action_scores(looter: Dictionary) -> Array[Dictionary]:
	var resolve: int = looter.resolve + (BALANCE.hostile_resolve_bonus if looter.state in ["rushing", "armed"] else 0)
	var willing: bool = looter.state in ["pleading", "waiting", "escorted", "pantry_wait"]
	var obeys: bool = looter.state in ["waiting", "escorted", "pantry_wait"] or float(looter.nerve) + battle.profile.score(1) - 3 >= BALANCE.command_pressure
	var presence := battle.profile.score(0) + BALANCE.presence - 3 + (BALANCE.visible_firearm_bonus if weapon_ready() else 0)
	var composure := battle.profile.score(2) + BALANCE.composure - 3 + (BALANCE.cooperative_bonus if willing else 0) - (BALANCE.composure_gunfire_penalty if shots_inside > 0 else 0)
	var guile := battle.profile.score(3) + BALANCE.guile - 2 + (BALANCE.bluff_quiet_bonus if shots_inside == 0 else 0)
	var command_detail := "Pantry · pressure %d/%d" % [int(looter.nerve), int(BALANCE.command_pressure)]
	return [
		{"enabled":true, "passed":presence >= resolve, "detail":"Presence  %d / %d" % [presence, resolve]},
		{"enabled":not pantry_locked, "passed":obeys, "detail":command_detail if not pantry_locked else "Pantry is locked"},
		{"enabled":true, "passed":composure >= resolve, "detail":"Composure  %d / %d" % [composure, resolve]},
		{"enabled":true, "passed":guile >= resolve, "detail":"Guile  %d / %d" % [guile, resolve]},
	]

func choose_action(sector: int) -> void:
	if not wheel.open or sector < 0 or sector >= Wheel.LABELS.size() or not valid(wheel_target):
		return
	var target := wheel_target
	var check := action_scores(target)[sector]
	if not check.enabled:
		return
	wheel.dismiss()
	var phrases := ["Hands where I can see them!", "Into the pantry. Keep your hands up.",
		"Nobody else has to get hurt.", "Police are outside. You don’t want them coming in."]
	spoken.show()
	spoken.show_caption(phrases[sector], 1.9)
	if not check.passed:
		if sector == 1:
			target.feedback.show_alert("?")
			target.feedback.show_caption("Do we have to?", 2.4)
			notify("They hesitate. Build pressure or talk them down.")
		else:
			target.feedback.show_caption("Stay back!", 2.4)
			if sector == 0:
				set_behaviour(target, "rushing", Condition.ACTIVE)
			elif sector == 3:
				target.feedback.show_alert("?")
			notify("%s check failed." % Wheel.LABELS[sector])
		return
	if not target.get("speech_reward", false):
		target.speech_reward = true
		battle.profile.record_check(sector)
	if sector == 1:
		settle_looter(target)
		set_behaviour(target, "escorted", Condition.COMPLIANT)
		target.unwatched = 0.0
		target.secured_at = Vector2(123 + looters.find(target) * 34, 177)
		target.feedback.show_caption("Okay. I’m going.", 2.8)
		notify("Stay with them. Lock the pantry once they’re inside.")
	else:
		var pressure := [BALANCE.intimidation_pressure, 0.0, BALANCE.diplomacy_pressure, BALANCE.bluff_pressure]
		change_pressure(target, pressure[sector])
		settle_looter(target)
		var replies := ["Okay. I’ll stay put.", "", "All right. We can wait.", "Police already? I’ll wait."]
		target.feedback.show_caption(replies[sector], 3.2)
		notify("%s succeeded. The looter will wait." % Wheel.LABELS[sector])
	if target.role == "knocker":
		knock_audio.stop()

func settle_looter(looter: Dictionary) -> void:
	if looter.stolen >= 0:
		battle.place_confiscated_gun(looter.stolen, looter.body.position, floor_number)
		looter.stolen = -1
	set_behaviour(looter, "waiting", Condition.COMPLIANT)
	looter.swing = -1.0
	looter.attachment.hide()
	if looter.role == "knocker":
		knock_audio.stop()

func house_clear() -> bool:
	for looter in looters:
		if not looter.down and not looter.escaped and not looter.state in ["waiting", "confined"]:
			return false
	return true

func draw_pantry_door() -> void:
	var bounds := PANTRY_GATE
	draw_rect(bounds, Color("#a08b76"))
	draw_line(bounds.position + Vector2(0, 3), Vector2(bounds.end.x, bounds.position.y + 3), Color("#584c48"), 2)
	var width := bounds.size.x * door_span
	var draw_x := bounds.position.x
	for i in range(8):
		var step := width / 8.0
		var crease := 3.0 if i % 2 == 0 else 7.0
		draw_line(Vector2(draw_x, bounds.position.y + crease), Vector2(draw_x + step, bounds.position.y + 10.0 - crease),
			Color("#d4c2ad") if i % 2 == 0 else Color("#554b48"), 2.3, true)
		draw_x += step
	if pantry_locked:
		var lock := bounds.end - Vector2(4, 3)
		draw_rect(Rect2(lock - Vector2(6, 5), Vector2(8, 9)), Color("#8d6647"))
		draw_circle(lock, 2.5, GOLD, true, -1.0, true)
		draw_arc(lock + Vector2(3, 3), 3.6, 0, TAU, 14, GOLD, 1.1, true)

func operate_pantry() -> void:
	if pantry_locked:
		pantry_locked = false
		for looter in looters:
			if looter.state == "confined":
				set_behaviour(looter, "pantry_wait", Condition.COMPLIANT)
				looter.unwatched = 0.0
		floor_paths[1] = make_paths(1)
		notify("Pantry unlocked. Stay close to keep them there.")
		return
	for looter in looters:
		if looter.state == "escorted":
			notify("Someone is still on the way to the pantry.")
			return
	pantry_grip = true

func slide_pantry(sideways: float) -> void:
	if not pantry_grip:
		return
	door_span = clampf(door_span + sideways / 59.0,.18,1.0)
	if door_span < 1.0:
		return
	pantry_grip = false
	pantry_locked = true
	var held := 0
	for looter in looters:
		if looter.state == "pantry_wait" and PANTRY.has_point(looter.body.position - VIEW.position):
			set_behaviour(looter,"confined",Condition.RESTRAINED)
			held += 1
	floor_paths[1] = make_paths(1)
	notify("Pantry locked · %d secured. The key is in the lock." % held)

func transfer_looter(looter: Dictionary, destination_floor: int, at: Vector2) -> void:
	looter.house_floor = destination_floor
	looter.decals = floor_decals[destination_floor]
	looter.body.position = VIEW.position + at
	looter.feedback.position = looter.body.position
	show_looter(looter)

func step_custody(looter: Dictionary, delta: float, seen: bool, distance: float) -> Vector2:
	var body: Actor = looter.body
	var watched := seen and distance < BALANCE.watch_distance and (weapon_ready() or distance < BALANCE.unarmed_watch_distance)
	if looter.state == "fleeing":
		var exit := VIEW.position + (STAIR if floor_number == 2 else ENTRY)
		if body.position.distance_to(exit) <= 12.0:
			if floor_number == 2:
				transfer_looter(looter, 1, STAIR + Vector2(-15, 8))
			else:
				looter.escaped = true
				show_looter(looter)
			return Vector2.ZERO
		return walk_toward(body, exit, 130.0, delta)
	if not watched:
		var before: float = looter.unwatched
		looter.unwatched += delta
		if before < BALANCE.escort_hesitation_seconds and looter.unwatched >= BALANCE.escort_hesitation_seconds:
			looter.feedback.show_alert("?")
		if looter.unwatched >= BALANCE.escort_escape_seconds:
			set_behaviour(looter, "fleeing", Condition.ACTIVE)
			looter.feedback.show_caption("Go, go!", 1.6)
		return Vector2.ZERO
	looter.unwatched = 0.0
	if looter.nerve < BALANCE.grab_pressure_limit and distance < 20.0 and try_grab(looter):
		return Vector2.ZERO
	if looter.state == "pantry_wait":
		return Vector2.ZERO
	var destination_point := VIEW.position + (STAIR if floor_number == 2 else Vector2(looter.secured_at))
	if floor_number == 2 and body.position.distance_to(destination_point) <= 12.0:
		transfer_looter(looter, 1, STAIR + Vector2(-15, 8))
	elif floor_number == 1 and body.position.distance_to(destination_point) <= 14.0:
		set_behaviour(looter, "pantry_wait", Condition.COMPLIANT)
	else:
		return walk_toward(body, destination_point, 48.0, delta)
	return Vector2.ZERO

func advance_unwatched_off_floor(delta: float) -> void:
	for looter in looters:
		if looter.house_floor == floor_number or looter.down or looter.escaped:
			continue
		if looter.state in ["escorted", "pantry_wait", "fleeing"]:
			looter.unwatched += delta
			if looter.unwatched >= BALANCE.off_floor_escape_seconds:
				set_behaviour(looter, "fleeing", Condition.ACTIVE)
				looter.escaped = true
				show_looter(looter)

func try_grab(looter: Dictionary) -> bool:
	if grab_guard > 0.0 or battle.player_hp <= 0 or grapplers.size() == 2 or looter in grapplers:
		return false
	if trace(looter.body.position, hero.position) != hero.position:
		return false
	set_behaviour(looter, "grabbing", Condition.ACTIVE)
	looter.attachment.hide()
	looter.swing = -1.0
	grapplers.append(looter)
	if grapplers.size() == 1:
		struggle.start()
		for candidate in looters:
			if candidate != looter and valid(candidate) and candidate.state in ["pleading", "escorted", "rushing"] \
					and candidate.role not in ["club", "bedroom"] and candidate.body.position.distance_to(hero.position) <= 158.0:
				set_behaviour(candidate, "rushing", Condition.ACTIVE)
	else:
		struggle.reinforce()
	return true

func release_grapple() -> void:
	for looter in grapplers:
		if not looter.down:
			set_behaviour(looter, "reeling", Condition.ACTIVE)
			looter.cooldown = 1.1
	grapplers.clear()
	grab_guard = BALANCE.escape_grace

func win_struggle() -> void:
	if grapplers.is_empty():
		return
	var holder := grapplers[0]
	release_grapple()
	if weapon_ready():
		escape_shot = holder
		battle.cooldown = 0.0
		hero.gesture_time = 0.0
		battle.fire_player(holder.body.position, self)
		escape_shot = {}
		notify("Broke free · looter subdued.")
	else:
		if int(holder.hp) <= 1:
			battle.knock_enemy_out(holder)
			notify("Broke free · looter unconscious.")
		else:
			notify("Broke free.")

func lose_struggle() -> void:
	var thief: Dictionary = grapplers[1] if grapplers.size() == 2 else {}
	release_grapple()
	if not thief.is_empty():
		var weapon := battle.confiscate_firearm()
		if weapon >= 0:
			thief.stolen = weapon
			set_behaviour(thief, "armed", Condition.ACTIVE)
			thief.cooldown = 1.1
			var visual := WeaponVisual.new()
			visual.configure(thief.body, false)
			visual.choose_slot(weapon)
			visual.z_index = 4
			thief.attachment.queue_free()
			thief.body.add_child(visual)
			thief.attachment = visual
			notify("Sidearm taken. Recover it from the looter.")
			return
	battle.player_invincible = 0.0
	battle.hurt_player(Vector2.ZERO, BALANCE.double_failure_damage if not thief.is_empty() else BALANCE.single_failure_damage, true)
	if battle.player_hp > 0:
		notify("Hold your ground. They can grab again.")

func step_armed(looter: Dictionary, delta: float, seen: bool) -> void:
	looter.cooldown = maxf(0.0, float(looter.cooldown) - delta)
	if not seen or looter.cooldown > 0.0:
		return
	var weapon: int = looter.stolen
	if battle.rounds[weapon] <= 0:
		set_behaviour(looter, "rushing", Condition.ACTIVE)
		looter.attachment.hide()
		return
	var direction: Vector2 = looter.body.position.direction_to(hero.position)
	battle.rounds[weapon] -= 1
	looter.cooldown = 1.12
	floor_decals[floor_number].eject(looter.attachment.burst(direction))
	battle.audio.play_cue(["beretta_84fs_shot", "cz75_shot", "akm_shot"][weapon])
	battle.hurt_player(direction, 1, false, floor_decals[floor_number])

func find_subdued(aim: Vector2) -> Dictionary:
	for looter in looters:
		if looter.condition != Condition.SUBDUED or looter.house_floor != floor_number:
			continue
		var point: Vector2 = looter.body.position
		if hero.position.distance_to(point) <= BALANCE.subdued_interact_distance and aim.distance_to(point) <= BALANCE.subdued_aim_distance and trace(hero.position, point) == point:
			return looter
	return {}

func can_finish_subdued() -> bool:
	return weapon_ready() or (battle.offhand_drawn and battle.inventory.item_for_slot("Offhand") in ["knife", "stiletto"])

func finish_subdued(aim: Vector2) -> bool:
	if not indoors() or battle.cooldown > 0.0 or hero.gesture_time > 0.0 or not can_finish_subdued():
		return false
	var target := find_subdued(aim)
	if target.is_empty():
		return false
	var point: Vector2 = target.body.position
	target.subdued = false
	target.condition = Condition.DEAD
	if weapon_ready():
		finishing_shot = target
		battle.fire_player(point, self)
		finishing_shot = {}
	else:
		battle.swipe(self, target)
		floor_decals[floor_number].impact(point, hero.position.direction_to(point), .64)
	notify("Looter finished.")
	return true

func alert_upstairs() -> void:
	upstairs_alert = true
	var landing := looters[4]
	if not landing.down and landing.state == "idle":
		landing.role = "chair"
		landing.body.position = VIEW.position + CHAIR_AT
		landing.feedback.position = landing.body.position
		knock_audio.stop()

func step_chair(delta: float) -> void:
	if floor_number == 2 and not flying_chair.is_empty():
		flying_chair.age = minf(BALANCE.chair_flight_seconds, float(flying_chair.age) + delta)
		if flying_chair.age >= BALANCE.chair_flight_seconds:
			var contact: Vector2 = flying_chair.end
			flying_chair = {}
			if hero.position.distance_to(contact) <= BALANCE.chair_hit_radius and battle.player_hp > 0:
				if hero.crouched:
					notify("Saafiya ducked the chair.")
					return
				receive_hit(false, Vector2(1, .6).normalized())
				if battle.player_hp > 0 and contact.distance_to(VIEW.position + STAIR) <= 48.0:
					change_floor(1, STAIR + Vector2(-16, 15))
					chair_follow = BALANCE.chair_follow_delay
	if floor_number == 1 and chair_follow >= 0.0:
		chair_follow -= delta
		if chair_follow <= 0.0:
			chair_follow = -1.0
			for i in [4, 7]:
				var looter := looters[i]
				if looter.house_floor == 2 and not looter.down and looter.state in ["idle", "rushing"]:
					transfer_looter(looter, 1, STAIR + Vector2(-4 - (i - 4) * 5, -7))
					set_behaviour(looter, "rushing", Condition.ACTIVE)

func set_behaviour(looter: Dictionary, behaviour: String, condition: Condition) -> void:
	looter.state = behaviour
	looter.condition = condition

func classify_collapse(looter: Dictionary, nonlethal: bool) -> void:
	if nonlethal:
		looter.condition = Condition.UNCONSCIOUS
	elif not looter.get("subdued", false):
		looter.condition = Condition.DEAD

func change_pressure(looter: Dictionary, amount: float) -> void:
	looter.nerve = clampf(float(looter.nerve) + amount, 0.0, BALANCE.maximum_pressure)

func propagate_gunfire(origin: Vector2) -> void:
	for looter in looters:
		if looter.down or looter.escaped or looter.condition == Condition.RESTRAINED:
			continue
		var position_at: Vector2 = looter.body.position
		if looter.house_floor == floor_number and origin.distance_to(position_at) <= BALANCE.gunfire_range:
			var attenuation := 1.0 if trace(origin, position_at) == position_at else BALANCE.distant_gunfire_fraction
			change_pressure(looter, BALANCE.gunfire_pressure * attenuation)
		elif floor_number == 1 and looter.house_floor == 2:
			change_pressure(looter, BALANCE.gunfire_pressure * BALANCE.distant_gunfire_fraction)

func advance_blood_loss(looter: Dictionary, delta: float) -> void:
	looter.subdued_time = maxf(0.0, float(looter.subdued_time) - delta)
	looter.bleed_clock -= delta
	if looter.bleed_clock <= 0.0:
		var body: Actor = looter.body
		looter.decals.pool(body.position, body.collapse_facing, 0.0, BALANCE.bleed_pool_strength)
		looter.bleed_clock = BALANCE.bleed_pool_interval
	if looter.subdued_time <= 0.0:
		looter.subdued = false
		looter.condition = Condition.DEAD
