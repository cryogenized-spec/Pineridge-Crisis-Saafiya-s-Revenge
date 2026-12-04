extends SceneTree
const Chapter := preload("res://scripts/chapter_state.gd")
const Rescue := preload("res://scripts/stefan_rescue.gd")
const Outcome := preload("res://scripts/stefan_outcome.gd")

func _initialize() -> void:
	call_deferred("run")

func fresh_level() -> Node:
	Chapter.reset(self)
	assert(change_scene_to_file(Chapter.FIRST_SCREEN) == OK)
	await process_frame
	await process_frame
	var level: Node = current_scene
	level.set_physics_process(false)
	level.district.set_process(false)
	level.encounter.set_physics_process(false)
	return level

func run() -> void:
	var level := await fresh_level()
	var mission: Node = level.district.rescue
	assert(not mission.started)
	mission.abandon_on_exit()
	var records := Chapter.optional_outcomes(self)
	assert(records[Rescue.KEY].resolution == "ignored")
	assert(records[Rescue.KEY].cpf_morale == 0)

	level = await fresh_level()
	mission = level.district.rescue
	level.player.position = Rescue.FRONT
	mission.tick(0.1)
	assert(mission.started)
	mission.abandon_on_exit()
	records = Chapter.optional_outcomes(self)
	assert(records[Rescue.KEY].resolution == "abandoned")
	assert(records[Rescue.KEY].cpf_morale == -1)

	level = await fresh_level()
	mission = level.district.rescue
	level.player.position = Rescue.REAR
	mission.tick(0.1)
	assert(mission.interact())
	level.district.dialogue.choose_reply(0)
	level.district.dialogue.choose_reply(0)
	assert(mission.access_granted)
	# Ordinary active time advances even while the player is away.
	level.player.position = level.START
	mission.tick(Rescue.FRIDA_LIMIT + 1.0)
	assert(mission.frida == "critical" and mission.brother == "waiting")
	assert(mission.interior.room_door_state == "changed")
	mission.tick(Rescue.BROTHER_LIMIT - Rescue.FRIDA_LIMIT + 1.0)
	assert(mission.brother == "critical")
	level.player.position = Rescue.PORCH
	assert(mission.interact() and mission.indoors())
	mission.aid_stefan()
	mission.aid_frida()
	mission.aid_brother()
	mission.bones_unaccounted()
	assert(mission.completed and not mission.meal_eligible())
	assert(mission.frida == "critical_rescued" and mission.brother == "critical_rescued")
	records = Chapter.optional_outcomes(self)
	assert(records[Rescue.KEY].resolution == "partial")
	assert(records[Rescue.KEY].bones == "unaccounted")
	assert(not records[Rescue.KEY].rewarded)
	var before: int = level.encounter.player_hp
	mission.accept_meal()
	assert(not mission.rewarded and level.encounter.player_hp == before)
	Chapter.reset(self)
	print("Stefan outcomes smoke: ignored, abandoned, late care and partial completion verified.")
	quit()
