extends Node2D
## Optional narrative rescue. Keeps its state independent from the Jacobs encounter.
signal moved_floor(destination: Vector2)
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
const DAUGHTER_PORTRAIT := "res://assets/characters/stefan_household/portraits/stefan_daughter_portrait_neutral.png"
const MEAL_ART := "res://assets/ui/stefan_house/a_moment_in_the_sun.png"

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
var cpf_morale := 0
var rewarded := false
var meal_minutes := 0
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
	daughter_feedback = Feedback.new()
	daughter.add_child(daughter_feedback)
	daughter.hide()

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
		"brother_status":
			if brother == "waiting":
				brother = "critical"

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
	if not other_house:
		district.level.jacobs.wheel.show_hint(discovery_hint, "SPACE  ·  TALK")
	var show_daughter := started and not completed and not other_house and not indoors() and not access_granted and hero.position.distance_to(REAR) < 95.0
	if show_daughter and not daughter.visible:
		daughter_feedback.show_alert("!")
	daughter.visible = show_daughter
	if show_daughter:
		daughter.animate(delta, Vector2.ZERO, daughter.position.angle_to_point(hero.position))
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
		return "Explore the household" if completed else "E  ·  Check on the household"
	if access_granted and not completed and hero.position.distance_to(PORCH) < 29.0:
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
		elif not completed:
			show_current()
		return true
	if access_granted and not completed and hero.position.distance_to(PORCH) < 29.0:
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

func page(who: String, words: String, choices: Array[Dictionary], art: Texture2D = null) -> void:
	if art == null and who == "Daughter" and ResourceLoader.exists(DAUGHTER_PORTRAIT):
		art = load(DAUGHTER_PORTRAIT) as Texture2D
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
	for panel in district.world.access_points:
		if panel.kind == "gate" and panel.lot == World.SOUTH_LOTS[LOT_INDEX]:
			panel.locked = false
			panel.open = true
			district.world.queue_redraw()
			break
	district.dialogue.close()
	district.level.jacobs.notify("The family has opened the front gate. Enter at the house.")

func indoors() -> bool:
	return is_instance_valid(interior) and interior.floor_number > 0

func enter_house() -> void:
	if not access_granted or indoors():
		return
	district.dialogue.close()
	floor_name = "ground"
	interior.show_floor(1)
	moved_floor.emit(Interior.VIEW.position + Interior.ENTRY + Vector2(0, -32))

func leave_house() -> void:
	if not indoors():
		return
	district.dialogue.close()
	interior.show_floor(0)
	floor_name = "ground"
	moved_floor.emit(PORCH)

func change_floor(destination: String) -> void:
	if not indoors() or destination not in ["ground", "upper"]:
		return
	district.dialogue.close()
	floor_name = destination
	interior.show_floor(2 if destination == "upper" else 1)
	moved_floor.emit(Interior.VIEW.position + Interior.LANDING + Vector2(0, -32))

func aid_frida() -> void:
	if frida not in ["waiting", "critical"]:
		return
	clock.cancel("frida_status")
	frida = "safe" if frida == "waiting" else "critical_rescued"
	show_current()

func aid_brother() -> void:
	if brother not in ["waiting", "critical"]:
		return
	clock.cancel("brother_status")
	brother = "safe" if brother == "waiting" else "lost"
	show_current()

func aid_stefan() -> void:
	stefan = "safe"
	show_current()

func resolve_bones() -> void:
	page("Ivan", "There was another man in a pink shirt. He calls himself Bones.", [
		reply("Report him and focus on the family", bones_reported),
		reply("Leave his fate unresolved", bones_escaped)])

func bones_reported() -> void:
	bones = "reported"
	show_current()

func bones_escaped() -> void:
	bones = "escaped"
	show_current()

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
		page("Stefan", "Please stay for lunch. After today, we could all use a moment in the sun.", [
			reply("Share a meal and rest", accept_meal),
			reply("Thank you, but I must go", district.dialogue.close)], DINING_ART)
	else:
		page("Stefan", "Thank you for coming. We still have a long road ahead.", [reply("Continue", district.dialogue.close)])

func accept_meal() -> void:
	if not completed or rewarded or frida != "safe" or brother != "safe" or stefan != "safe":
		return
	rewarded = true
	meal_minutes = 30
	battle.player_hp = 3
	battle.exertion = 0.0
	battle.profile.award(20)
	battle.update_hud()
	record_outcome()
	if ResourceLoader.exists(MEAL_ART):
		district.dialogue.close()
		show_meal_art()
	else:
		page("Stefan", "A Moment in the Sun — a meal, a rest, and a family reunited.", [
			reply("Continue", district.dialogue.close)], DINING_ART)

func show_meal_art() -> void:
	meal_layer = CanvasLayer.new()
	meal_layer.layer = 30
	add_child(meal_layer)
	var backdrop := ColorRect.new()
	backdrop.color = Color.BLACK
	meal_layer.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var picture := TextureRect.new()
	picture.texture = load(MEAL_ART)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	backdrop.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.modulate.a = 0.0
	create_tween().tween_property(picture, "modulate:a", 1.0, 1.4)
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
		meal_layer.queue_free()
		meal_layer = null

func meal_open() -> bool:
	return is_instance_valid(meal_layer)

func record_outcome() -> void:
	var records: Dictionary = get_tree().root.get_meta("pineridge_optional_outcomes", {})
	records[KEY] = {"stage": stage, "frida": frida, "brother": brother, "stefan": stefan,
		"bones": bones, "ivan_trust": ivan_trust, "daughter_trust": daughter_trust, "access_granted": access_granted,
		"cpf_morale": cpf_morale, "rewarded": rewarded, "meal_minutes": meal_minutes, "clock": clock.snapshot()}
	get_tree().root.set_meta("pineridge_optional_outcomes", records)

func abandon_on_exit() -> void:
	if completed:
		return
	stage = "ignored" if not started else "abandoned"
	cpf_morale = -1
	record_outcome()

func _draw() -> void:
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
