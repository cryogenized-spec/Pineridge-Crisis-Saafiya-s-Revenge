extends Node2D
## Optional narrative rescue. Keeps its state independent from the Jacobs encounter.
signal moved_floor(destination: Vector2)
const Chapter := preload("res://scripts/chapter_state.gd")
const Outcome := preload("res://scripts/stefan_outcome.gd")
const Interior := preload("res://scripts/stefan_interior.gd")
const Clock := preload("res://scripts/mission_event_clock.gd")
const Actor := preload("res://scripts/actor.gd")
const Feedback := preload("res://scripts/character_feedback.gd")
const World = preload("res://scripts/upper_ridge_world.gd")
const LOT_INDEX := 2
const FRONT := Vector2(1675, 726)
const REAR := Vector2(1731, 998)
const PORCH := Vector2(1675, 790)
const KEY := "stefan_household"
const FRIDA_LIMIT := 180.0
const BROTHER_LIMIT := 240.0
const DOWNSTAIRS_ART := preload("res://assets/ui/stefan_house/downstairs.svg")
const UPSTAIRS_ART := preload("res://assets/ui/stefan_house/upstairs.svg")
const DINING_ART := preload("res://assets/ui/stefan_house/dining.svg")
const KITCHEN_ART := preload("res://assets/ui/stefan_house/kitchen.svg")
const BEDROOM_ART := preload("res://assets/ui/stefan_house/bedroom.svg")
const BATHROOM_ART := preload("res://assets/ui/stefan_house/bathroom.svg")
const FAMILY_FALLBACK := "res://assets/characters/stefan_household/fallback/"
const FAMILY_WORLD := "res://assets/characters/stefan_household/world/"
const ART_IDS := {"Daughter": "daughter", "Stefan": "stefan", "Frida": "frida", "Ivan": "ivan", "Brother": "brother"}
const WORLD_PREFIXES := {"daughter": "stefan_daughter", "stefan": "stefan", "frida": "frida", "ivan": "ivan", "brother": "stefan_son_injured"}
const PORTRAIT_DIR := "res://assets/characters/stefan_household/portraits/"
const PORTRAITS := {"Daughter": "stefan_daughter_portrait_neutral.png", "Stefan": "stefan_portrait_wounded.png", "Frida": "frida_portrait_terrified.png", "Ivan": "ivan_portrait_urgent.png", "Brother": "stefan_son_injured_portrait_unconscious.png"}
const INTRUDER_RECOLLECTION := preload("res://assets/characters/stefan_household/portraits/intruder_recollection.png")
const MEAL_ART := "res://assets/ui/stefan_house/a_moment_in_the_sun.png"
const MEAL_FALLBACK := preload("res://assets/ui/stefan_house/meal_fallback.svg")

var district: Node2D
var hero: Node2D
var battle: Node2D
var started := false
var clock := Clock.new()
var elapsed: float:
	get:
		return clock.elapsed
var stage := "undiscovered"
var frida := "waiting"
var brother := "waiting"
var stefan := "waiting"
var bones := "unresolved"
var ivan_trust := 0
var daughter_trust := 0
var access_granted := false
var daughter: Actor
var daughter_feedback: Node2D
var daughter_art: Sprite2D
var family: Dictionary = {}
var resident_target := ""
var cpf_morale := 0
var rewarded := false
var meal_minutes := 0
var meal_declined := false
var completed := false
var discovery_hint := false
var floor_name := "ground"
var interior: Interior
var meal_layer: CanvasLayer

func configure(owner_node: Node2D, player_node: Node2D, encounter_node: Node2D) -> void:
	district = owner_node
	hero = player_node
	battle = encounter_node
	z_index = 6

func _ready() -> void:
	clock.expired.connect(on_event_expired)
	interior = Interior.new()
	interior.z_as_relative = false
	interior.z_index = 0
	add_child(interior)
	interior.show_floor(0)
	daughter = Actor.new()
	daughter.hair = Color("#d6b778")
	daughter.skin = Color("#edc4a7")
	daughter.jacket = Color("#a8b5ae")
	daughter.position = REAR + Vector2(0, -33)
	add_child(daughter)
	daughter_art = attach_resident_art(daughter, "daughter")
	daughter_feedback = Feedback.new()
	daughter.add_child(daughter_feedback)
	daughter.hide()
	add_resident("stefan", 1, Vector2(286, 171), Color("#a6a3a0"), Color("#767f89"))
	add_resident("frida", 2, Vector2(518, 170), Color("#d9c08b"), Color("#a48199"))
	add_resident("brother", 2, Vector2(192, 353), Color("#c2a676"), Color("#70849d"))
	add_resident("ivan", 2, Vector2(625, 290), Color("#544138"), Color("#8b9b76"))
	add_resident("daughter", 1, Vector2(180, 351), Color("#d6b778"), Color("#a8b5ae"))
	restore_outcome()

func add_resident(id: String, floor_id: int, at: Vector2, hair_color: Color, clothing: Color) -> void:
	var actor := Actor.new()
	actor.hair = hair_color
	actor.skin = Color("#edc4a7")
	actor.jacket = clothing
	actor.position = Interior.VIEW.position + at
	actor.z_as_relative = false
	actor.z_index = 2
	add_child(actor)
	var art := attach_resident_art(actor, id)
	var feedback := Feedback.new()
	actor.add_child(feedback)
	actor.hide()
	family[id] = {"actor": actor, "feedback": feedback, "floor": floor_id, "art": art}

func attach_resident_art(actor: Actor, id: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.position = Vector2(0, -7)
	actor.add_child(sprite)
	orient_resident_art(sprite, id, PI * 0.5)
	# Suppress the procedural actor art without hiding its child sprite or feedback.
	actor.self_modulate.a = 0.0
	return sprite

func orient_resident_art(sprite: Sprite2D, id: String, angle: float) -> void:
	var direction := "front"
	var axis := Vector2.from_angle(angle)
	if absf(axis.x) > absf(axis.y):
		direction = "right" if axis.x > 0.0 else "left"
	elif axis.y < 0.0:
		direction = "back"
	var path := FAMILY_WORLD + str(WORLD_PREFIXES[id]) + "_idle_" + direction + ".png"
	if id == "brother":
		var pose := "lying_injured" if brother in ["waiting", "critical"] else "seated_recovery"
		path = FAMILY_WORLD + "stefan_son_injured_" + pose + ".png"
	if sprite.has_meta("art_path") and sprite.get_meta("art_path") == path:
		return
	sprite.set_meta("art_path", path)
	var texture: Texture2D
	if ResourceLoader.exists(path):
		texture = load(path) as Texture2D
	if texture == null:
		texture = load(FAMILY_FALLBACK + id + "_world.svg") as Texture2D
	sprite.texture = texture
	sprite.scale = Vector2.ONE * (42.0 / float(maxi(texture.get_width(), texture.get_height())))

func resident_available(id: String) -> bool:
	if completed:
		return id in ["stefan", "daughter", "ivan", "frida", "brother"]
	match id:
		"stefan": return stefan == "waiting"
		"frida": return frida in ["waiting", "critical"]
		"brother": return brother in ["waiting", "critical"]
		"ivan": return bones == "unresolved"
		"daughter": return true
	return false

func update_residents(delta: float) -> void:
	resident_target = ""
	var reach := 33.0
	for id in family:
		var entry: Dictionary = family[id]
		var actor: Actor = entry.actor
		actor.visible = indoors() and interior.floor_number == int(entry.floor)
		if not actor.visible:
			continue
		actor.animate(delta, Vector2.ZERO, actor.position.angle_to_point(hero.position))
		orient_resident_art(entry.art, str(id), actor.position.angle_to_point(hero.position))
		entry.feedback.advance(delta)
		var distance := actor.position.distance_to(hero.position)
		if resident_available(str(id)) and distance < reach:
			resident_target = str(id)
			reach = distance

func resident_notice(id: String, words: String) -> void:
	if family.has(id):
		family[id].feedback.show_alert("!")
		family[id].feedback.show_caption(words, 3.0)

func discover() -> void:
	if started:
		return
	started = true
	stage = "discovered"
	clock.schedule("frida_status", FRIDA_LIMIT)
	clock.schedule("brother_status", BROTHER_LIMIT)

func on_event_expired(event_id: String) -> void:
	match event_id:
		"frida_status":
			if frida == "waiting":
				frida = "critical"
				if interior.room_door_state == "closed":
					interior.set_room_door_state("changed")
				resident_notice("frida", "Help!")
		"brother_status":
			if brother == "waiting":
				brother = "critical"
				resident_notice("brother", "Medical help needed")

func tick(delta: float) -> void:
	queue_redraw()
	var other_house: bool = district.level.jacobs.indoors()
	var modal: bool = district.dialogue.open or district.level.jacobs.dialogue.open or battle.inventory_open() or meal_open() or district.level.jacobs.wheel.open
	if not completed and battle.player_hp > 0:
		if not started and not other_house and (hero.position.distance_to(FRONT) < 100.0 or hero.position.distance_to(REAR) < 90.0):
			discover()
		if started and not modal and not get_tree().paused:
			clock.advance(delta)
	discovery_hint = not other_house and not indoors() and not completed and not access_granted and nearby_rear() and battle.world_interaction_allowed() and not modal
	update_residents(delta)
	if not other_house:
		district.level.jacobs.wheel.show_hint(discovery_hint or (indoors() and not resident_target.is_empty() and not modal and battle.world_interaction_allowed()), "SPACE  ·  TALK")
	var show_daughter := started and not completed and not other_house and not indoors() and not access_granted and hero.position.distance_to(REAR) < 95.0
	if show_daughter and not daughter.visible:
		daughter_feedback.show_alert("!")
	daughter.visible = show_daughter
	if show_daughter:
		daughter.animate(delta, Vector2.ZERO, daughter.position.angle_to_point(hero.position))
		orient_resident_art(daughter_art, "daughter", daughter.position.angle_to_point(hero.position))
		daughter_feedback.advance(delta)

func nearby_front() -> bool:
	return hero.position.distance_to(FRONT) <= 46.0

func nearby_rear() -> bool:
	return hero.position.distance_to(REAR) <= 48.0

func objective() -> String:
	if indoors():
		if interior.near_entry(hero.position):
			return "E  ·  Return outside"
		if interior.near_landing(hero.position):
			return "E  ·  " + ("Downstairs" if interior.floor_number == 2 else "Upstairs")
		if interior.near_room_door(hero.position) and interior.room_door_state == "closed":
			return "E  ·  Check the room"
		return "SPACE / E  ·  Speak to resident" if not resident_target.is_empty() else "Explore the household"
	if access_granted and hero.position.distance_to(PORCH) < 29.0:
		return "E  ·  Enter Stefan’s house"
	if completed:
		return ""
	if nearby_front():
		return "Family has granted access." if access_granted else "Locked property — something has happened here."
	if nearby_rear() and not access_granted:
		return "SPACE  ·  " + ("Investigate the cries" if stage in ["undiscovered", "discovered"] else "Speak to the resident")
	return ""

func interact() -> bool:
	if district.dialogue.open or battle.inventory_open() or meal_open():
		return false
	if indoors():
		if interior.near_entry(hero.position):
			leave_house()
		elif interior.near_landing(hero.position):
			change_floor("upper" if interior.floor_number == 1 else "ground")
		elif interior.near_room_door(hero.position) and interior.room_door_state == "closed":
			page("Frida", "Is someone there?", [reply("It’s Saafiya. I’m here to help.", open_resident_room), reply("Continue", district.dialogue.close)])
		else:
			update_residents(0.0)
			if not resident_target.is_empty():
				talk_resident(resident_target)
		return true
	if access_granted and hero.position.distance_to(PORCH) < 29.0:
		enter_house()
		return true
	if access_granted or completed or not (nearby_front() or nearby_rear()):
		return false
	if nearby_front() and not nearby_rear() and not access_granted:
		district.level.jacobs.notify("The gate is locked. The dog is motionless; someone is crying inside.")
		return true
	discover()
	discovery_hint = false
	queue_redraw()
	district.level.jacobs.wheel.show_hint(false)
	show_current()
	return true

func talk_nearby() -> bool:
	if not indoors() or district.dialogue.open or battle.inventory_open() or meal_open():
		return false
	update_residents(0.0)
	if resident_target.is_empty():
		return false
	talk_resident(resident_target)
	return true

func talk_resident(id: String) -> void:
	if not indoors() or not resident_available(id):
		return
	match id:
		"stefan":
			if completed:
				if meal_eligible() and not rewarded:
					offer_meal()
				else:
					page("Stefan", "Thank you for staying with us.", [reply("Continue", district.dialogue.close)])
			else:
				page("Stefan", "Please check on my family.", [reply("Offer assistance", aid_stefan), reply("Continue", district.dialogue.close)])
		"frida":
			if completed:
				page("Frida", "Thank you for helping our family.", [reply("Continue", district.dialogue.close)])
			else:
				page("Frida", "I'm frightened. Please help me.", [reply("Reassure Frida", aid_frida), reply("Continue", district.dialogue.close)])
		"brother":
			if completed:
				page("Brother", "He is receiving care and needs time to recover.", [reply("Continue", district.dialogue.close)])
			else:
				page("Brother", "He needs medical assistance.", [reply("Arrange medical assistance", aid_brother), reply("Continue", district.dialogue.close)])
		"ivan":
			if completed:
				page("Ivan", "I won't forget what you did for us.", [reply("Continue", district.dialogue.close)])
			else:
				resolve_bones()
		"daughter":
			page("Daughter", "Thank you for coming inside.", [reply("Continue", district.dialogue.close)])

func finish_or_close() -> void:
	if not completed and frida not in ["waiting", "critical"] and brother not in ["waiting", "critical"] and stefan != "waiting" and bones != "unresolved":
		finish()
	else:
		district.dialogue.close()

func page(who: String, words: String, choices: Array[Dictionary], art: Texture2D = null) -> void:
	if art == null and PORTRAITS.has(who):
		var portrait_path := PORTRAIT_DIR + str(PORTRAITS[who])
		if ResourceLoader.exists(portrait_path):
			art = load(portrait_path) as Texture2D
	if art == null and ART_IDS.has(who):
		art = load(FAMILY_FALLBACK + str(ART_IDS[who]) + "_portrait.svg") as Texture2D
	if art == null and who == "Brother":
		art = BEDROOM_ART
	if art == null and who == "Household":
		art = DOWNSTAIRS_ART if floor_name == "ground" else UPSTAIRS_ART
	var pages: Array[Dictionary] = [{"text": words, "replies": choices}]
	district.dialogue.show_dialogue(who, art, pages)

func reply(label: String, action: Callable) -> Dictionary:
	return {"label": label, "action": action}

func show_current() -> void:
	match stage:
		"discovered", "undiscovered":
			page("Daughter", "Who are you?! Please, my family is inside.", [
				reply("I'm Saafiya. Do you need help?", accept_contact),
				reply("Open the gate. Now.", reject_contact),
				reply("Leave", district.dialogue.close)])
		"contact":
			page("Daughter", "Please help us. My sister Frida is inside, my brother is hurt, and Dad is downstairs.", [
				reply("Help the family", start_rescue),
				reply("Leave for now", district.dialogue.close)])
		"rescue":
			if frida not in ["waiting", "critical"] and brother not in ["waiting", "critical"] and stefan != "waiting" and bones != "unresolved":
				finish()
				return
			var options: Array[Dictionary] = []
			if floor_name == "ground":
				if stefan == "waiting":
					options.append(reply("Check on Stefan", aid_stefan))
				options.append(reply("Explore the house", district.dialogue.close))
				page("Household", "Ground floor — the family needs assistance.", options)
			else:
				if frida in ["waiting", "critical"]:
					options.append(reply("Check on Frida", aid_frida))
				if brother in ["waiting", "critical"]:
					options.append(reply("Arrange medical assistance for the injured brother", aid_brother))
				if bones == "unresolved":
					options.append(reply("Ask Ivan about the missing man", resolve_bones))
				options.append(reply("Explore the house", district.dialogue.close))
				page("Household", "Upper floor — account for the remaining family members.", options)
		_:
			district.dialogue.close()

func accept_contact() -> void:
	daughter_trust += 1
	stage = "contact"
	show_current()

func reject_contact() -> void:
	daughter_trust -= 1
	page("Daughter", "I don't know if I can trust you.", [
		reply("I'm sorry. I want to help.", accept_contact),
		reply("Leave", district.dialogue.close)])

func start_rescue() -> void:
	access_granted = true
	stage = "rescue"
	open_family_gate()
	district.dialogue.close()
	district.level.jacobs.notify("The family has opened the front gate. Enter at the house.")

func open_family_gate() -> void:
	for panel in district.world.access_points:
		if panel.kind == "gate" and panel.lot == World.SOUTH_LOTS[LOT_INDEX]:
			panel.locked = false
			panel.open = true
			district.world.queue_redraw()
			break

func indoors() -> bool:
	return is_instance_valid(interior) and interior.floor_number > 0

func enter_house() -> void:
	if not access_granted or indoors():
		return
	district.dialogue.close()
	floor_name = "ground"
	interior.show_floor(1)
	moved_floor.emit(Interior.VIEW.position + Interior.ENTRY + Vector2(0, -32))
	update_residents(0.0)

func leave_house() -> void:
	if not indoors():
		return
	district.dialogue.close()
	interior.show_floor(0)
	floor_name = "ground"
	moved_floor.emit(PORCH)
	update_residents(0.0)

func change_floor(destination: String) -> void:
	if not indoors() or destination not in ["ground", "upper"]:
		return
	district.dialogue.close()
	floor_name = destination
	interior.show_floor(2 if destination == "upper" else 1)
	moved_floor.emit(Interior.VIEW.position + Interior.LANDING + Vector2(0, -32))
	update_residents(0.0)

func open_resident_room() -> void:
	interior.set_room_door_state("open")
	district.dialogue.close()

func aid_frida() -> void:
	if frida not in ["waiting", "critical"]:
		return
	clock.cancel("frida_status")
	if interior.room_door_state == "closed":
		interior.set_room_door_state("open")
	frida = "safe" if frida == "waiting" else "critical_rescued"
	resident_notice("frida", "Thank you.")
	finish_or_close()

func aid_brother() -> void:
	if brother not in ["waiting", "critical"]:
		return
	clock.cancel("brother_status")
	brother = "safe" if brother == "waiting" else "critical_rescued"
	resident_notice("brother", "Assistance arranged")
	finish_or_close()

func aid_stefan() -> void:
	stefan = "safe"
	resident_notice("stefan", "Thank you.")
	finish_or_close()

func resolve_bones() -> void:
	page("Ivan", "There was another man in a pink shirt. He calls himself Bones.", [
		reply("Report him and focus on the family", bones_reported),
		reply("Leave his fate unresolved", bones_unaccounted)], INTRUDER_RECOLLECTION)

func bones_reported() -> void:
	bones = "reported"
	finish_or_close()

func bones_unaccounted() -> void:
	bones = "unaccounted"
	finish_or_close()

func finish() -> void:
	if completed:
		return
	completed = true
	stage = "complete"
	var everyone_safe := frida == "safe" and brother == "safe" and stefan == "safe"
	cpf_morale = 2 if everyone_safe else -1
	ivan_trust += 2 if everyone_safe else -1
	record_outcome()
	if everyone_safe:
		offer_meal()
	else:
		page("Stefan", "Thank you for coming. We still have a long road ahead.", [reply("Continue", district.dialogue.close)])

func meal_eligible() -> bool:
	return completed and frida == "safe" and brother == "safe" and stefan == "safe"

func offer_meal() -> void:
	page("Stefan", "Please stay for lunch. After today, we could all use a moment in the sun.", [
		reply("Share a meal and rest", accept_meal),
		reply("Thank you, but I must go", decline_meal)], DINING_ART)

func decline_meal() -> void:
	meal_declined = true
	record_outcome()
	district.dialogue.close()

func accept_meal() -> void:
	if not meal_eligible() or rewarded:
		return
	rewarded = true
	meal_declined = false
	meal_minutes = 30
	battle.player_hp = 3
	battle.exertion = 0.0
	battle.profile.award(20)
	battle.update_hud()
	record_outcome()
	district.dialogue.close()
	show_meal_art()

func show_meal_art() -> void:
	if meal_open():
		return
	meal_layer = CanvasLayer.new()
	meal_layer.layer = 30
	add_child(meal_layer)
	var backdrop := ColorRect.new()
	backdrop.color = Color.BLACK
	meal_layer.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var picture := TextureRect.new()
	picture.texture = load(MEAL_ART) as Texture2D if ResourceLoader.exists(MEAL_ART) else MEAL_FALLBACK
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	backdrop.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.modulate.a = 0.0
	create_tween().tween_property(picture, "modulate:a", 1.0, 1.4)
	var title := Label.new()
	title.text = "A Moment in the Sun"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color("#f6e2be"))
	title.add_theme_color_override("font_shadow_color", Color("#261d22"))
	title.add_theme_constant_override("shadow_offset_y", 3)
	backdrop.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.offset_left = -340
	title.offset_right = 340
	title.offset_top = 26
	title.offset_bottom = 80
	var note := Label.new()
	note.text = "Rested  ·  Health restored  ·  +20 XP"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 19)
	note.add_theme_color_override("font_color", Color("#f6e2be"))
	note.add_theme_color_override("font_shadow_color", Color("#261d22"))
	note.add_theme_constant_override("shadow_offset_y", 2)
	backdrop.add_child(note)
	note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	note.offset_left = -300
	note.offset_right = 300
	note.offset_top = -105
	note.offset_bottom = -72
	var leave := Button.new()
	leave.text = "Continue"
	backdrop.add_child(leave)
	leave.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	leave.offset_left = -100
	leave.offset_right = 100
	leave.offset_top = -64
	leave.offset_bottom = -16
	leave.pressed.connect(close_meal_art)

func close_meal_art() -> void:
	if is_instance_valid(meal_layer):
		meal_layer.visible = false
		meal_layer.queue_free()
		meal_layer = null

func meal_open() -> bool:
	return is_instance_valid(meal_layer)

func restore_outcome() -> void:
	var records := Chapter.optional_outcomes(get_tree())
	var saved: Dictionary = records.get(KEY, {})
	if saved.is_empty() or str(saved.get("stage", "")) in ["ignored", "abandoned"]:
		return
	stage = str(saved.get("stage", "undiscovered"))
	started = bool(saved.get("started", stage != "undiscovered"))
	completed = stage == "complete"
	frida = str(saved.get("frida", "waiting"))
	brother = str(saved.get("brother", "waiting"))
	stefan = str(saved.get("stefan", "waiting"))
	bones = str(saved.get("bones", "unresolved"))
	ivan_trust = int(saved.get("ivan_trust", 0))
	daughter_trust = int(saved.get("daughter_trust", 0))
	cpf_morale = int(saved.get("cpf_morale", 0))
	rewarded = bool(saved.get("rewarded", false))
	meal_minutes = int(saved.get("meal_minutes", 0))
	meal_declined = bool(saved.get("meal_declined", false))
	access_granted = bool(saved.get("access_granted", false))
	clock.restore(saved.get("clock", {}))
	interior.set_room_door_state(str(saved.get("room_door_state", "closed")))
	if access_granted:
		open_family_gate()

func record_outcome() -> void:
	var records := Chapter.optional_outcomes(get_tree())
	records[KEY] = {"stage": stage, "started": started, "frida": frida, "brother": brother, "stefan": stefan,
		"bones": bones, "ivan_trust": ivan_trust, "daughter_trust": daughter_trust, "access_granted": access_granted,
		"cpf_morale": cpf_morale, "rewarded": rewarded, "meal_declined": meal_declined, "meal_minutes": meal_minutes, "clock": clock.snapshot(),
		"room_door_state": interior.room_door_state}
	records[KEY]["resolution"] = Outcome.classify(records[KEY])
	get_tree().root.set_meta(Chapter.OUTCOME_KEY, records)

func abandon_on_exit() -> void:
	if completed:
		return
	stage = "ignored" if not started else "abandoned"
	cpf_morale = -1 if started else 0
	record_outcome()

func _draw() -> void:
	if indoors():
		if not resident_target.is_empty() and not district.dialogue.open and not battle.inventory_open() and not meal_open() and battle.world_interaction_allowed():
			Feedback.draw_action_marker(self, family[resident_target].actor.position + Vector2(0, 13))
		return
	if completed or access_granted or not is_instance_valid(hero) or district.level.jacobs.indoors() or indoors():
		return
	if hero.position.distance_to(REAR) > 120.0:
		return
	var anchor := REAR + Vector2(0, -16)
	var burst := PackedVector2Array()
	for i in range(20):
		var angle := TAU * i / 20.0
		var radius := 1.0 if i % 2 == 0 else 0.83
		burst.append(anchor + Vector2(cos(angle) * 37.0, sin(angle) * 14.0) * radius)
	draw_colored_polygon(burst, Color("#f8e8d9"))
	draw_string(ThemeDB.fallback_font, anchor + Vector2(-28, 4), "HELP! HELP!", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#371b25"))
	if discovery_hint:
		Feedback.draw_action_marker(self, daughter.position + Vector2(0, 13))
