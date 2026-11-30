extends SceneTree

const Chapter := preload("res://scripts/chapter_state.gd")
const Rescue := preload("res://scripts/stefan_rescue.gd")
const Interior := preload("res://scripts/stefan_interior.gd")
const Clock := preload("res://scripts/mission_event_clock.gd")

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
	assert(level.encounter.player_hp == 1)
	assert(mission.family.frida.actor.visible and not mission.family.stefan.actor.visible)
	for id in ["frida", "brother"]:
		level.player.position = mission.family[id].actor.position
		mission.tick(0.0)
		assert(mission.resident_target == id and mission.talk_nearby())
		level.district.dialogue.choose_reply(0)
	assert(mission.clock.state("frida_status") == "cancelled" and mission.clock.state("brother_status") == "cancelled")
	level.player.position = mission.family.ivan.actor.position
	mission.tick(0.0)
	assert(mission.resident_target == "ivan" and mission.talk_nearby())
	level.district.dialogue.choose_reply(0)
	assert(mission.completed and not mission.rewarded)
	assert(level.encounter.player_hp == 1)
	mission.accept_meal()
	assert(mission.rewarded and level.encounter.player_hp == 3)
	assert(mission.meal_minutes == 30)
	var data: Dictionary = root.get_meta("pineridge_optional_outcomes")
	assert(data[Rescue.KEY].bones == "reported")
	assert(data[Rescue.KEY].cpf_morale == 2)
	mission.accept_meal()
	assert(mission.meal_minutes == 30)
	level.district.dialogue.close()
	if mission.meal_open():
		mission.close_meal_art()
	level.player.position = Interior.VIEW.position + Interior.LANDING
	assert(mission.interact() and mission.floor_name == "ground")
	level.player.position = Interior.VIEW.position + Interior.ENTRY
	assert(mission.interact() and not mission.indoors())
	assert(level.player.position == Rescue.PORCH and not level.encounter.street_suspended)
	for id in mission.family:
		assert(not mission.family[id].actor.visible)
	var completed_snapshot := Chapter.snapshot(level.encounter)
	assert(completed_snapshot.optional_outcomes[Rescue.KEY].rewarded)
	Chapter.restore_outcomes(self, {"optional_outcomes": {}})
	assert(not root.has_meta(Chapter.OUTCOME_KEY))
	Chapter.restore_outcomes(self, completed_snapshot)
	mission.completed = false
	mission.rewarded = false
	mission.restore_outcome()
	assert(mission.completed and mission.rewarded and mission.meal_minutes == 30)
	assert(mission.clock.state("frida_status") == "cancelled")
	var copy := Chapter.optional_outcomes(self)
	copy[Rescue.KEY].rewarded = false
	assert(Chapter.optional_outcomes(self)[Rescue.KEY].rewarded)
	Chapter.set_screen_entry(self, Chapter.FIRST_SCREEN, {"optional_outcomes": {}})
	assert(not root.has_meta(Chapter.OUTCOME_KEY))
	Chapter.reset(self)
	assert(not root.has_meta(Chapter.OUTCOME_KEY))
	print("Stefan rescue smoke: discovery, dialogue, rescue, one-time meal and outcome record verified.")
	quit()
