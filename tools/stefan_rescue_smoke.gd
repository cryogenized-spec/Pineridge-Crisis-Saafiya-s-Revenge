extends SceneTree

const Chapter := preload("res://scripts/chapter_state.gd")
const Rescue := preload("res://scripts/stefan_rescue.gd")
const Interior := preload("res://scripts/stefan_interior.gd")
const Clock := preload("res://scripts/mission_event_clock.gd")
const Outcome := preload("res://scripts/stefan_outcome.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var clock := Clock.new()
	var seen: Array[String] = []
	clock.expired.connect(func(id: String): seen.append(id))
	assert(clock.schedule("sample_a", 3.0))
	assert(clock.schedule("sample_b", 5.0))
	assert(not clock.schedule("sample_a", 1.0))
	assert(clock.cancel("sample_b"))
	clock.advance(4.0)
	clock.advance(10.0)
	assert(seen == ["sample_a"] and clock.state("sample_b") == "cancelled")
	var restored := Clock.new()
	restored.restore(clock.snapshot())
	assert(restored.elapsed == clock.elapsed and restored.state("sample_a") == "expired")
	assert(Outcome.classify({}) == "not_recorded")
	assert(Outcome.classify({"stage": "ignored"}) == "ignored")
	assert(Outcome.classify({"stage": "abandoned"}) == "abandoned")
	assert(Outcome.classify({"stage": "complete", "frida": "critical_rescued", "brother": "safe", "stefan": "safe"}) == "partial")
	assert(Outcome.community_note({}).is_empty())
	assert(Outcome.community_note({"stage": "ignored"}) != Outcome.community_note({"stage": "abandoned"}))
	assert(change_scene_to_file(Chapter.FIRST_SCREEN) == OK)
	await process_frame
	await process_frame
	assert(is_instance_valid(current_scene))
	var level: Node = current_scene
	var mission: Node = level.district.rescue
	level.set_physics_process(false)
	level.district.set_process(false)
	level.encounter.set_physics_process(false)
	assert(level.district.dogs[7 - 1].deceased)
	for id in mission.family:
		var resident: Dictionary = mission.family[id]
		assert(is_instance_valid(resident.art) and resident.art.texture.resource_path.begins_with(Rescue.FAMILY_WORLD))
	assert(mission.daughter_art.texture.resource_path.ends_with("stefan_daughter_idle_front.png"))
	level.player.position = Rescue.FRONT
	mission.tick(0.1)
	assert(mission.started and mission.stage == "discovered")
	assert(mission.clock.state("frida_status") == "pending")
	var gate: Dictionary = level.world.access_points.filter(func(panel): return panel.kind == "gate" and panel.get("lot") == level.world.SOUTH_LOTS[Rescue.LOT_INDEX])[0]
	assert(gate.locked and not gate.open and not mission.access_granted)
	assert(mission.interact() and not level.district.dialogue.open)
	level.player.position = Rescue.REAR
	mission.tick(0.1)
	assert(level.jacobs.wheel.available and level.jacobs.wheel.hint_text == "SPACE  ·  TALK")
	assert(mission.interact() and level.district.dialogue.open)
	assert(level.district.dialogue.right.texture.resource_path.ends_with("stefan_daughter_portrait_neutral.png"))
	assert(not level.jacobs.wheel.available and mission.daughter.visible)
	var before: float = mission.elapsed
	mission.tick(1.0)
	assert(mission.elapsed == before)
	mission.reject_contact()
	assert(mission.daughter_trust == -1 and gate.locked)
	level.district.dialogue.close()
	assert(mission.interact())
	mission.accept_contact()
	assert(mission.daughter_trust == 0 and gate.locked)
	mission.start_rescue()
	assert(mission.access_granted and gate.open and not gate.locked)
	assert(not mission.indoors())
	level.player.position = Rescue.PORCH
	assert(not level.world.fixed_blocked(Rescue.PORCH))
	assert(mission.interact() and mission.indoors())
	assert(level.encounter.street_suspended and not level.movement_blocked(level.player.position))
	assert(level.movement_blocked(Interior.VIEW.position + Vector2(5, 5)))
	assert(level.movement_blocked(Interior.VIEW.position + Vector2(85, 90)))
	level.encounter.player_hp = 1
	assert(mission.floor_name == "ground")
	assert(mission.family.stefan.actor.visible and not mission.family.frida.actor.visible)
	level.player.position = mission.family.stefan.actor.position + Vector2.LEFT * 15.0
	mission.tick(0.0)
	assert(mission.family.stefan.art.texture.resource_path.ends_with("stefan_idle_left.png"))
	level.player.position = mission.family.stefan.actor.position
	mission.tick(0.0)
	assert(mission.resident_target == "stefan" and mission.talk_nearby())
	assert(level.district.dialogue.open)
	level.district.dialogue.choose_reply(0)
	assert(mission.stefan == "safe" and not level.district.dialogue.open)
	before = mission.elapsed
	level.player.position = Interior.VIEW.position + Interior.LANDING
	assert(mission.interact())
	assert(mission.floor_name == "upper" and mission.elapsed == before)
	assert(mission.interior.floor_number == 2 and not level.movement_blocked(level.player.position))
	var room_prop: Vector2 = Interior.VIEW.position + Interior.ROOM_DOOR.get_center()
	assert(level.movement_blocked(room_prop))
	level.player.position = room_prop + Vector2(0, 18)
	assert(mission.interact() and level.district.dialogue.open)
	level.district.dialogue.choose_reply(0)
	assert(mission.interior.room_door_state == "open" and not level.movement_blocked(room_prop))
	assert(level.encounter.player_hp == 1)
	assert(mission.family.frida.actor.visible and not mission.family.stefan.actor.visible)
	assert(mission.family.brother.art.texture.resource_path.ends_with("stefan_son_injured_lying_injured.png"))
	for id in ["frida", "brother"]:
		level.player.position = mission.family[id].actor.position
		mission.tick(0.0)
		assert(mission.resident_target == id and mission.talk_nearby())
		level.district.dialogue.choose_reply(0)
	assert(mission.clock.state("frida_status") == "cancelled" and mission.clock.state("brother_status") == "cancelled")
	level.player.position = mission.family.ivan.actor.position
	mission.tick(0.0)
	assert(mission.resident_target == "ivan" and mission.talk_nearby())
	assert(level.district.dialogue.right.texture == Rescue.INTRUDER_RECOLLECTION)
	assert(level.district.dialogue.counterpart.text == "IVAN")
	assert(mission.family.brother.art.texture.resource_path.ends_with("stefan_son_injured_seated_recovery.png"))
	level.district.dialogue.choose_reply(0)
	assert(mission.completed and not mission.rewarded)
	assert(level.encounter.player_hp == 1)
	level.district.dialogue.choose_reply(1)
	assert(mission.meal_declined and not mission.rewarded and level.encounter.player_hp == 1)
	level.player.position = Interior.VIEW.position + Interior.LANDING
	assert(mission.interact() and mission.floor_name == "ground")
	level.player.position = mission.family.stefan.actor.position
	assert(mission.talk_nearby() and level.district.dialogue.open)
	level.district.dialogue.choose_reply(0)
	assert(mission.rewarded and not mission.meal_declined and level.encounter.player_hp == 3)
	assert(mission.meal_open() and not level.district.dialogue.open)
	assert(mission.meal_layer.get_child(0).get_child(0).texture != null)
	assert(mission.meal_minutes == 30)
	var data: Dictionary = root.get_meta("pineridge_optional_outcomes")
	assert(data[Rescue.KEY].bones == "reported")
	assert(data[Rescue.KEY].cpf_morale == 2)
	assert(data[Rescue.KEY].resolution == "family_safe")
	assert(Outcome.aftercare_note(data[Rescue.KEY]).contains("shared a meal"))
	var original_layer: CanvasLayer = mission.meal_layer
	var recovered_profile: Dictionary = level.encounter.profile.snapshot()
	mission.accept_meal()
	assert(mission.meal_minutes == 30 and mission.meal_layer == original_layer)
	assert(level.encounter.profile.snapshot() == recovered_profile)
	level.district.dialogue.close()
	if mission.meal_open():
		mission.close_meal_art()
	assert(not mission.meal_open())
	level.player.position = Interior.VIEW.position + Interior.ENTRY
	assert(mission.interact() and not mission.indoors())
	assert(level.player.position == Rescue.PORCH and not level.encounter.street_suspended)
	for id in mission.family:
		assert(not mission.family[id].actor.visible)
	assert(mission.interact() and mission.indoors())
	level.player.position = mission.family.stefan.actor.position
	assert(mission.talk_nearby() and level.district.dialogue.open)
	level.district.dialogue.close()
	level.player.position = Interior.VIEW.position + Interior.ENTRY
	assert(mission.interact() and not mission.indoors())
	var completed_snapshot := Chapter.snapshot(level.encounter)
	assert(completed_snapshot.optional_outcomes[Rescue.KEY].rewarded)
	Chapter.restore_outcomes(self, {"optional_outcomes": {}})
	assert(not root.has_meta(Chapter.OUTCOME_KEY))
	Chapter.restore_outcomes(self, completed_snapshot)
	mission.completed = false
	mission.rewarded = false
	mission.restore_outcome()
	assert(mission.completed and mission.rewarded and mission.meal_minutes == 30)
	assert(mission.clock.state("frida_status") == "cancelled" and mission.interior.room_door_state == "open")
	var copy := Chapter.optional_outcomes(self)
	copy[Rescue.KEY].rewarded = false
	assert(Chapter.optional_outcomes(self)[Rescue.KEY].rewarded)
	# Independent expiry branch: one-shot scripted prop state and late assistance.
	mission.completed = false
	mission.rewarded = false
	mission.frida = "waiting"
	mission.brother = "waiting"
	mission.clock.restore({"elapsed": 0.0, "events": {}})
	mission.interior.set_room_door_state("closed")
	mission.clock.schedule("frida_status", 1.0)
	mission.clock.schedule("brother_status", 2.0)
	mission.clock.advance(3.0)
	assert(mission.frida == "critical" and mission.brother == "critical")
	assert(mission.interior.room_door_state == "changed")
	mission.clock.advance(3.0)
	assert(mission.interior.room_door_state == "changed")
	Chapter.set_screen_entry(self, Chapter.FIRST_SCREEN, {"optional_outcomes": {}})
	assert(not root.has_meta(Chapter.OUTCOME_KEY))
	# Verify actual downstream scene reads the same stored outcome, not just a helper.
	Chapter.restore_outcomes(self, completed_snapshot)
	Chapter.store(self, level.encounter)
	assert(change_scene_to_file("res://scenes/house_one.tscn") == OK)
	await process_frame
	await process_frame
	var next_scene: Node = current_scene
	assert(next_scene.scene_file_path == "res://scenes/house_one.tscn")
	assert(next_scene.dialogue.text.contains("received help"))
	assert(Chapter.optional_outcomes(self)[Rescue.KEY].rewarded)
	Chapter.reset(self)
	assert(not root.has_meta(Chapter.OUTCOME_KEY))
	print("Stefan rescue smoke: discovery, dialogue, rescue, one-time meal, outcome record and downstream continuity verified.")
	quit()
