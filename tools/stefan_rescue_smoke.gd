extends SceneTree

const Chapter := preload("res://scripts/chapter_state.gd")
const Rescue := preload("res://scripts/stefan_rescue.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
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
	assert(mission.interact() and not level.district.dialogue.open)
	level.player.position = Rescue.REAR
	mission.tick(0.1)
	assert(level.jacobs.wheel.available and level.jacobs.wheel.hint_text == "SPACE  ·  TALK")
	assert(mission.interact() and level.district.dialogue.open)
	assert(not level.jacobs.wheel.available)
	mission.accept_contact()
	mission.start_rescue()
	level.encounter.player_hp = 1
	assert(mission.floor_name == "ground")
	mission.aid_stefan()
	mission.change_floor("upper")
	assert(mission.floor_name == "upper")
	mission.aid_frida()
	mission.aid_brother()
	mission.bones_reported()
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
	Chapter.reset(self)
	assert(not root.has_meta("pineridge_optional_outcomes"))
	print("Stefan rescue smoke: discovery, dialogue, rescue, one-time meal and outcome record verified.")
	quit()
