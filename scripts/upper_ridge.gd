extends Node2D
# First playable story segment: uphill residential approach before the mall road.
const World = preload("res://scripts/upper_ridge_world.gd")
const Actor = preload("res://scripts/actor.gd")
const Encounter = preload("res://scripts/encounter.gd")
const Traffic = preload("res://scripts/ambient_traffic.gd")
const Effects = preload("res://scripts/visual_effects.gd")
const ChapterState = preload("res://scripts/chapter_state.gd")
const District := preload("res://scripts/ridge_events.gd")
const Roofs := preload("res://scripts/ridge_roofs.gd")
const StefanInterior := preload("res://scripts/stefan_interior.gd")
const JacobsHouse = preload("res://scripts/jacobs_house.gd")
const START := Vector2(126.0,519.0)
const NEXT_SCENE := "res://scenes/house_one.tscn"
var world: World
var player: Actor
var camera: Camera2D
var traffic: Traffic
var encounter: Encounter
var marker: Effects
var walkers: Array[Actor] = []
var heads: Array[Dictionary] = []
var elapsed := 0.0
var running := false
var crouching := false
var phase := 0.0
var finished := false
var objective: Label
var status: Label
var jacobs: JacobsHouse
var district: District
var action_held := false
const RUN_CYCLE := 0.64

func _ready() -> void:
	world = World.new()
	add_child(world)
	marker = Effects.new()
	marker.marker_visible = true
	marker.marker_position = World.EXIT_POINT
	add_child(marker)
	player = Actor.new()
	player.hero = true
	player.z_index = 2
	player.position = START
	add_child(player)
	traffic=Traffic.new()
	traffic.configure(player,419.0,566.0)
	traffic.enable_clips = true
	traffic.enable_patrols = true
	traffic.ridge_behaviour = true
	traffic.fixed_vehicle_blocked = world.vehicle_blocked
	traffic.safe_landing = world.fixed_blocked
	add_child(traffic)
	world.traffic=traffic
	encounter = Encounter.new()
	encounter.level_id = "upper_ridge"
	encounter.configure(player,world)
	add_child(encounter)
	if get_tree().root.has_meta(ChapterState.PREP_KEY):
		ChapterState.apply_preparation(get_tree(), encounter)
	elif get_tree().root.get_meta(ChapterState.CONTINUE_SCENE_KEY, "") == scene_file_path:
		ChapterState.restore(get_tree(), encounter)
	encounter.capture_screen_entry()
	encounter.campaign_overlay.resumed.connect(release_action_wheel)
	encounter.gunfire.connect(traffic.react_to_gunfire)
	traffic.vehicle_clip.connect(encounter.vehicle_clip)
	jacobs = JacobsHouse.new()
	jacobs.configure(player, encounter)
	jacobs.moved_floor.connect(move_to_house_floor)
	add_child(jacobs)
	var roofs := Roofs.new()
	roofs.wearer = player
	roofs.roofs = world.carports
	roofs.z_index = 3
	add_child(roofs)
	# A continuous stream of ordinary people travels along the road while
	# a smaller set lingers. These are NPCs, not collision or combat targets.
	for i in range(11):
		var npc := Actor.new()
		npc.wardrobe_index = i%12
		var west := (i%2)==0
		var from_x := 380.0+float(i)*157.0
		var lane_y := 402.0 if i%3==0 else (681.0 if i%3==1 else 573.0)
		npc.position = Vector2(from_x,lane_y)
		npc.show_accessory = i%4==0
		add_child(npc)
		npc.set_meta("panic_run",false)
		walkers.append(npc)
		heads.append({
			"home":npc.position,
			"clock":float(i)*0.57,
			"speed":(15.0+float(i%4)*4.0)*(1.0 if west else -1.0),
			"loiter":i%5==0
		})
	encounter.register_bystanders(walkers)
	traffic.road_users.assign(walkers)
	for npc in encounter.actors:
		traffic.road_users.append(npc.body)
	district = District.new()
	encounter.cursor_menu_open = cursor_modal
	district.level = self
	district.world = world
	district.hero = player
	district.battle = encounter
	add_child(district)
	district.rescue.moved_floor.connect(move_to_house_floor)
	camera=Camera2D.new()
	camera.zoom=Vector2(1.85,1.85)
	camera.position=START
	camera.limit_left=0
	camera.limit_top=0
	camera.limit_right=int(World.SIZE.x)
	camera.limit_bottom=int(World.SIZE.y)
	camera.position_smoothing_enabled=true
	camera.position_smoothing_speed=7.0
	add_child(camera)
	camera.make_current()
	build_ui()
	if "--upper-ridge-smoke" in OS.get_cmdline_user_args():
		call_deferred("run_smoke")

func build_ui() -> void:
	encounter.ornate_hud.configure_story(
		"01  /  UPPER PINERIDGE",
		"Follow the downhill road toward the mall district.",
		"Saafiya left her car uphill. The shopping district lies further along the road.",
		"WASD MOVE  •  Q RUN  •  E INTERACT  •  TAB STATS  •  I INVENTORY  •  R RELOAD  •  ESC PAUSE"
	)
	objective = encounter.ornate_hud.story_objective
	status = encounter.ornate_hud.story_status

func can_advance() -> bool:
	return not district.rescue.indoors() and player.position.distance_to(World.EXIT_POINT) <= 48.0 and encounter.player_hp > 0

func advance_stage() -> void:
	if not can_advance() or finished:
		return
	finished = true
	district.rescue.abandon_on_exit()
	ChapterState.store(get_tree(),encounter)
	get_tree().change_scene_to_file(NEXT_SCENE)

func save_optional_progress() -> void:
	if district.rescue.started or district.rescue.completed:
		district.rescue.record_outcome()

func cursor_modal() -> bool:
	return jacobs.dialogue.open or district.dialogue.open or action_held or jacobs.struggle.active() or district.rescue.meal_open()

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if district.rescue.meal_open():
		if event.keycode in [KEY_E, KEY_ENTER, KEY_SPACE]:
			district.rescue.close_meal_art()
		get_viewport().set_input_as_handled()
		return
	if jacobs.dialogue.open:
		if event.keycode == KEY_E:
			jacobs.dialogue.advance()
		elif event.keycode in [KEY_1, KEY_2, KEY_3]:
			jacobs.dialogue.choose_reply(event.keycode - KEY_1)
		elif event.keycode == KEY_Q:
			jacobs.dialogue.close()
		get_viewport().set_input_as_handled()
		return
	if district.dialogue.open:
		if event.keycode == KEY_E:
			district.dialogue.advance()
		elif event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4]:
			district.dialogue.choose_reply(event.keycode - KEY_1)
		elif event.keycode == KEY_Q:
			district.dialogue.close()
		get_viewport().set_input_as_handled()
		return
	if encounter.handle_inventory_shortcut(event.keycode):
		return
	match event.keycode:
		KEY_Q: running = not running
		KEY_C: crouching = not crouching
		KEY_R: encounter.refill()
		KEY_1: encounter.equip_quick(0)
		KEY_2: encounter.equip_quick(1)
		KEY_3: encounter.equip_quick(2)
		KEY_4: encounter.equip_quick(3)
		KEY_I: encounter.toggle_inventory()
		KEY_H: encounter.toggle_holster()
		KEY_G: encounter.throw_brick()
		KEY_X: encounter.swipe(jacobs if jacobs.indoors() else null)
		KEY_E:
			if not encounter.world_interaction_allowed():
				return
			if district.rescue.indoors():
				district.rescue.interact()
				return
			if encounter.open_nearby_loot():
				return
			if encounter.player_hp > 0 and jacobs.interact():
				return
			if not jacobs.indoors() and encounter.player_hp > 0 and player.position.distance_to(World.DRIVER_DOOR) < 28.0:
				encounter.show_cabin()
				return
			if not jacobs.indoors() and encounter.player_hp > 0 and district.interact(event.shift_pressed):
				return
			if not jacobs.indoors() and player.position.distance_to(World.TRUNK_POINT)<47.0:
				encounter.show_car_boot()
				return
			advance_stage()

func release_action_wheel() -> void:
	if action_held and not Input.is_physical_key_pressed(KEY_SPACE):
		action_held = false
		jacobs.wheel.dismiss()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_ESCAPE:
		return
	if is_instance_valid(jacobs) and jacobs.struggle.active():
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			jacobs.struggle.press()
		if event is InputEventMouseButton or event is InputEventKey:
			get_viewport().set_input_as_handled()
		return
	if not action_held:
		if event is InputEventKey and event.keycode == KEY_SPACE and event.pressed and not event.echo \
				and is_instance_valid(district) and not jacobs.indoors() and not jacobs.dialogue.open and not district.dialogue.open \
				and encounter.world_interaction_allowed() and ((district.rescue.indoors() and district.rescue.talk_nearby()) \
				or (district.rescue.nearby_rear() and district.rescue.interact())):
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.keycode == KEY_SPACE and event.pressed and not event.echo \
				and is_instance_valid(jacobs) and encounter.world_interaction_allowed() and jacobs.open_actions():
			action_held = true
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		if (event.keycode == KEY_SPACE and not event.pressed) or (event.keycode == KEY_Q and event.pressed):
			action_held = false
			jacobs.wheel.dismiss()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and jacobs.wheel.open:
			jacobs.choose_action(jacobs.wheel.selected_sector(get_viewport().get_mouse_position()))
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if district.rescue.indoors() or jacobs.dialogue.open or district.dialogue.open or district.rescue.meal_open() or action_held or player.road_pose >= 0.0:
		return
	if event is InputEventMouseButton and event.pressed:
		encounter.handle_mouse(event.button_index, get_global_mouse_position(), jacobs if jacobs.indoors() else null)

func move_to_house_floor(point: Vector2) -> void:
	player.position = point
	action_held = false
	var stefan_inside: bool = district.rescue.indoors()
	var inside := jacobs.indoors() or stefan_inside
	var frame := StefanInterior.VIEW if stefan_inside else (JacobsHouse.VIEW if inside else Rect2(Vector2.ZERO, World.SIZE))
	camera.limit_left = int(frame.position.x)
	camera.limit_top = int(frame.position.y)
	camera.limit_right = int(frame.end.x)
	camera.limit_bottom = int(frame.end.y)
	camera.zoom = Vector2.ONE * (1.43 if inside else 1.85)
	camera.position = frame.get_center() if inside else point
	camera.position_smoothing_enabled = not inside
	camera.reset_smoothing()
	encounter.ornate_hud.minimap.visible = not inside
	encounter.ornate_hud.story_subtitle.visible = not inside
	encounter.street_suspended = inside

func movement_blocked(point: Vector2) -> bool:
	if district.rescue.indoors():
		return district.rescue.interior.blocked(point)
	return jacobs.blocked(point) if jacobs.indoors() else world.blocked(point)

func _physics_process(delta: float) -> void:
	elapsed += delta
	var axis := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	)
	var low := crouching
	var run := running and not low
	var speed := 53.0 if low else (148.0 if run else 91.0)
	var cadence := 1.0
	if run and axis.length_squared()>0.0:
		cadence=1.0-0.48*cos((phase+delta/RUN_CYCLE*0.5)*TAU*2.0)
	var movement := axis.normalized()*speed*cadence*delta*encounter.profile.walk_scale() * encounter.inventory.tool_weight_scale()
	encounter.street_suspended = district.rescue.indoors() or jacobs.indoors() or jacobs.dialogue.open or district.dialogue.open or district.rescue.meal_open()
	if encounter.inventory_open() or jacobs.dialogue.open or district.dialogue.open or district.rescue.meal_open() or action_held or jacobs.struggle.active():
		movement=Vector2.ZERO
	var tumble := jacobs.stagger_movement(delta)
	if jacobs.stagger_time > 0.0:
		movement = movement * .36 + tumble
		run = false
	if jacobs.pantry_grip:
		movement.y = 0.0
	if encounter.pepper_time > 0.0:
		movement *= .64
	if encounter.player_hp <= 0 or jacobs.struggle.active() or player.road_pose >= 0.0:
		movement=Vector2.ZERO
	var before: Vector2=player.position
	var attempt := before+Vector2(movement.x,0)
	if not movement_blocked(attempt):
		player.position.x=attempt.x
	attempt=player.position+Vector2(0,movement.y)
	if not movement_blocked(attempt):
		player.position.y=attempt.y
	var moved := player.position-before
	if jacobs.pantry_grip:
		jacobs.slide_pantry(moved.x)
	var aim := player.facing if action_held or jacobs.struggle.active() or not tumble.is_zero_approx() else (get_global_mouse_position()-player.position).angle()
	player.animate(delta,moved,aim,low,run)
	if run and moved.length()>0.01:
		phase=fposmod(phase+delta/RUN_CYCLE,1.0)
		player.gait_phase=phase
	else:
		phase=player.gait_phase
	camera.position = StefanInterior.VIEW.get_center() if district.rescue.indoors() else (jacobs.destination() if jacobs.indoors() else player.position)
	if district.rescue.indoors():
		objective.text = district.rescue.objective()
		status.text = "Stefan’s house  •  " + ("Ground floor" if district.rescue.floor_name == "ground" else "Upper floor")
		return
	if jacobs.indoors():
		objective.text = jacobs.objective()
		status.text = "Jacobs house  •  " + ("Ground floor" if jacobs.floor_number == 1 else "Upper floor")
		return
	for i in range(walkers.size()):
		var npc: Actor = walkers[i]
		if npc.down_phase>=0 or npc.road_pose >= 0.0 or bool(npc.get_meta("panic_run",false)):
			continue
		var profile: Dictionary=heads[i]
		var home: Vector2=profile["home"]
		var prev: Vector2=npc.position
		var offset := sin(elapsed*0.48+float(profile["clock"]))*27.0 if bool(profile["loiter"]) else sin(elapsed*0.22+float(profile["clock"]))*73.0
		var wanted := home+Vector2(offset,0)
		if not world.blocked(wanted,5):
			npc.position=wanted
		var walked := npc.position-prev
		npc.animate(delta,walked,walked.angle() if walked.length_squared()>0.005 else npc.facing,false,false)
	world.set_cabin_open(encounter.inventory_open() and encounter.inventory_ui.contents_title == "MUSTANG CABIN" and encounter.inventory_ui.taking.is_valid())
	marker.marker_position=World.EXIT_POINT
	var ready := can_advance()
	var side_objective := jacobs.objective()
	if side_objective.is_empty():
		side_objective = district.objective()
	if player.position.distance_to(World.DRIVER_DOOR) < 34.0:
		objective.text = "E  ·  Open the Mustang driver’s door"
	elif not side_objective.is_empty():
		objective.text = side_objective
	else:
		objective.text = "E  ·  Continue to the barricaded house" if ready else "Follow the downhill road toward the residential block."
	status.text="Distance to junction: %d m    •    %d FPS" % [roundi(player.position.distance_to(World.EXIT_POINT)/24.0),Engine.get_frames_per_second()]
	encounter.ornate_hud.story_subtitle.modulate.a=maxf(0.0,1.0-elapsed/9.0)

func run_smoke() -> void:
	assert(World.CAR_LENGTH==108.0)
	assert(World.CAR_WIDTH==43.0)
	assert(not world.blocked(World.TRUNK_POINT))
	assert(encounter.inventory.boot.has("backpack"))
	assert(encounter.inventory.bag.has("keys"))
	assert(encounter.spares[0] == 3)
	var spare_index := encounter.inventory.bag.find("beretta_mag")
	assert(encounter.inventory.move_item("bag", spare_index, "boot", Vector2i(5, 7)))
	assert(encounter.spares[0] == 2)
	assert(encounter.inventory.take_from_boot(encounter.inventory.boot.find("beretta_mag")))
	assert(encounter.spares[0] == 3)
	assert(encounter.inventory.take_from_boot(0))
	assert(encounter.inventory.equip_backpack())
	assert(encounter.inventory.capacity()==18)
	encounter.inventory.add_cash(125)
	assert(encounter.inventory.deposit_cash(50))
	assert(encounter.inventory.cash_rand==75)
	assert(encounter.inventory.boot_cash_rand==50)
	assert(encounter.inventory.withdraw_cash(50))
	assert(encounter.inventory.cash_rand==125)
	assert(traffic!=null)
	traffic.spawn_car()
	assert(traffic.cars.size()==1)
	encounter.show_car_boot()
	assert(encounter.inventory_open())
	encounter.inventory_ui.close_inventory()
	assert(player.has_hero_atlases())
	assert(walkers.size()==11)
	assert(encounter.actors.size()==11)
	assert(world.blocked(Vector2(200,180)))
	assert(world.blocked(Vector2(742, 337)))
	assert(not world.blocked(Vector2(742, 350)))
	assert(not world.blocked(Vector2(742, 300)))
	assert(world.blocked(Vector2(742, 230)))
	assert(not world.blocked(START))
	assert(not world.blocked(Vector2(567, 690)))
	assert(not world.blocked(Vector2(775, 918)))
	run_house_smoke()
	assert(not can_advance())
	run_district_smoke()
	run_police_response_smoke()
	run_environment_smoke()
	player.position=World.EXIT_POINT
	assert(can_advance())
	assert(ResourceLoader.exists(NEXT_SCENE))
	print("Upper Ridge smoke: residential map, inventory keys, Jacobs grounds, two floors, dialogue and chapter transition verified.")
	get_tree().quit()

func run_house_smoke() -> void:
	var e := house_test_key(KEY_E)
	var q := house_test_key(KEY_Q)
	assert(encounter.inventory.item_for_slot("Offhand").is_empty())
	player.position = World.DRIVER_DOOR
	_unhandled_key_input(e)
	assert(encounter.inventory_ui.contents_title == "MUSTANG CABIN")
	assert(encounter.inventory.cabin == ["stiletto", "cigarettes"])
	_unhandled_key_input(e)
	assert(not encounter.inventory_open() and encounter.inventory.cabin.is_empty())
	assert(encounter.inventory.bag.has("cigarettes"))
	assert(encounter.inventory.equip_item("bag", encounter.inventory.bag.find("stiletto"), "Offhand"))
	encounter.handle_mouse(MOUSE_BUTTON_MIDDLE, player.position)
	encounter._physics_process(.01)
	assert(player.accessory == "stiletto" and not player.accessory_main)
	assert(is_equal_approx(encounter.offhand_spread(), deg_to_rad(Encounter.BALANCE.pistol_knife_spread_degrees)))
	encounter.toggle_holster()
	encounter._physics_process(.01)
	assert(player.accessory_main and not encounter.held_visual.visible)
	encounter.toggle_holster()
	encounter.handle_mouse(MOUSE_BUTTON_MIDDLE, player.position)
	player.position = JacobsHouse.FRONT
	_unhandled_key_input(e)
	assert(not jacobs.indoors() and not encounter.inventory.ridge_house_key)
	for point in [Vector2(1972, 346), Vector2(1972, 302), Vector2(2149, 286),
			Vector2(2158, 240), Vector2(2158, 161), Vector2(2158, 110), JacobsHouse.OWNER_AT]:
		assert(not world.blocked(point), "Unexpected fence obstruction at %s" % point)
	player.position = JacobsHouse.OWNER_AT + Vector2(13, 13)
	jacobs._process(.5)
	assert(absf(angle_difference(jacobs.resident.facing, PI / 4.0)) < .01)
	_unhandled_key_input(e)
	assert(jacobs.dialogue.open and jacobs.dialogue.pages[0].hero)
	assert(not encounter.inventory.ridge_house_key)
	_unhandled_key_input(q)
	assert(not jacobs.dialogue.open and not encounter.inventory.ridge_house_key)
	_unhandled_key_input(e)
	_unhandled_key_input(e)
	_unhandled_key_input(e)
	assert(jacobs.dialogue.reply_buttons[1].visible and not jacobs.dialogue.next_button.visible)
	_unhandled_key_input(house_test_key(KEY_2))
	assert(jacobs.dialogue.line.text.begins_with("Take the stairs"))
	_unhandled_key_input(e)
	assert(encounter.inventory.ridge_house_key and not jacobs.dialogue.open)
	player.position = JacobsHouse.BACK
	_unhandled_key_input(e)
	assert(not jacobs.indoors() and not jacobs.back_unlocked)
	player.position = JacobsHouse.FRONT
	_unhandled_key_input(e)
	assert(jacobs.floor_number == 1 and encounter.street_suspended)
	assert(player.position == JacobsHouse.VIEW.position + JacobsHouse.ENTRY)
	assert(jacobs.looters.size() == 8)
	assert(jacobs.looters[0].feedback.alert == "!" and jacobs.looters[1].feedback.caption.begins_with("Ngiyacela"))
	assert(not movement_blocked(JacobsHouse.VIEW.position + Vector2(448, 128)))
	var kitchen: Dictionary = jacobs.looters[0]
	player.position = kitchen.body.position + Vector2(0, 27)
	jacobs._process(.2)
	assert(jacobs.wheel.available and kitchen.body.action_phase > 0.0)
	var space := house_test_key(KEY_SPACE)
	_input(space)
	assert(action_held and jacobs.wheel.open and jacobs.wheel_target == kitchen)
	var center := jacobs.wheel.face.size * .5
	assert(jacobs.wheel.selected_sector(center + Vector2(20, -120)) == 0)
	assert(jacobs.wheel.selected_sector(center + Vector2(400, 100)) == 1)
	assert(jacobs.wheel.selected_sector(center + Vector2(-20, 120)) == 2)
	assert(jacobs.wheel.selected_sector(center + Vector2(-400, -120)) == 3)
	var rounds_before: int = encounter.rounds[0]
	jacobs.choose_action(2)
	assert(kitchen.state == "waiting" and not jacobs.wheel.open)
	assert(kitchen.condition == JacobsHouse.Condition.COMPLIANT and kitchen.nerve >= Encounter.BALANCE.diplomacy_pressure)
	assert(encounter.rounds[0] == rounds_before)
	space.pressed = false
	_input(space)
	assert(not action_held)
	var club: Dictionary = jacobs.looters[2]
	player.position = JacobsHouse.VIEW.position + Vector2(510, 292)
	player.facing = Vector2.UP.angle()
	jacobs.step_looter(club, 1.0 / 60.0)
	assert(club.heard_warning and club.state == "idle")
	player.facing = Vector2.DOWN.angle()
	for frame in range(100):
		jacobs.step_looter(club, 1.0 / 60.0)
		if encounter.player_hp < 3:
			break
	assert(jacobs.club_taken and encounter.player_hp == 1)
	assert(jacobs.stagger_time > 1.0 and player.action_atlas == JacobsHouse.STAGGER_FORWARD)
	assert(jacobs.stagger_movement(.05).length() > 0.0 and jacobs.dazed_view.visible)
	assert(jacobs.looters[1].state == "rushing")
	encounter.player_hp = 3
	encounter.player_invincible = 0.0
	player.facing = Vector2.LEFT.angle()
	jacobs.receive_hit(false, Vector2.RIGHT)
	assert(encounter.player_hp == 2 and player.action_atlas == JacobsHouse.STAGGER_BACKWARD)
	player.gesture_time = 0.0
	jacobs.stagger_movement(2.0)
	assert(not jacobs.dazed_view.visible)
	player.position = JacobsHouse.VIEW.position + Vector2(448, 323)
	var club_hp: int = club.hp
	jacobs.resolve_shot(player.position, Vector2.RIGHT)
	assert(club.hp == club_hp, "The downstairs wall should stop shots")
	player.position = club.body.position + Vector2(24, 0)
	var street_alarms := encounter.gunfire_events
	encounter.fire_player(club.body.position, jacobs)
	assert(encounter.rounds[0] == rounds_before - 1 and encounter.gunfire_events == street_alarms)
	assert(club.hp == club_hp - 1 and not jacobs.floor_decals[1].records.is_empty())
	encounter.cooldown = 0.0
	encounter.fire_player(club.body.position, jacobs)
	assert(club.down and jacobs.floor_decals[1].records.any(func(record): return record.kind == "pool"))
	assert(jacobs.floor_decals[2].records.is_empty())
	var stairs: Dictionary = jacobs.looters[1]
	var lounge: Dictionary = jacobs.looters[3]
	assert(lounge.nerve >= 4.0 and jacobs.downstairs_noise == 3)
	jacobs.wheel_target = lounge
	jacobs.wheel.present(jacobs.action_scores(lounge))
	jacobs.choose_action(1)
	var starting_position: Vector2 = lounge.body.position
	jacobs.step_custody(lounge, .9, false, 190)
	assert(lounge.feedback.alert == "?" and lounge.body.position == starting_position)
	jacobs.step_custody(lounge, 2.2, false, 190)
	assert(lounge.state == "fleeing")
	jacobs.settle_looter(lounge)
	jacobs.wheel_target = lounge
	jacobs.wheel.present(jacobs.action_scores(lounge))
	jacobs.choose_action(1)
	for frame in range(780):
		jacobs.step_custody(lounge, 1.0 / 60.0, true, 28)
		if lounge.state == "pantry_wait":
			break
	assert(lounge.state == "pantry_wait", "The escorted looter should reach the pantry")
	player.position = JacobsHouse.VIEW.position + JacobsHouse.PANTRY_ANCHOR
	_unhandled_key_input(e)
	assert(jacobs.pantry_grip and not jacobs.pantry_locked)
	player.position += Vector2(35,0)
	_unhandled_key_input(e)
	assert(not jacobs.pantry_grip and not jacobs.pantry_locked)
	player.position = JacobsHouse.VIEW.position + JacobsHouse.PANTRY_ANCHOR
	_unhandled_key_input(e)
	jacobs.slide_pantry(68.0)
	assert(lounge.state == "confined" and jacobs.pantry_locked)
	assert(lounge.condition == JacobsHouse.Condition.RESTRAINED)
	assert(movement_blocked(JacobsHouse.VIEW.position + JacobsHouse.PANTRY_DOOR))
	player.position = stairs.body.position + Vector2(0, 18)
	assert(jacobs.try_grab(stairs))
	jacobs.struggle.advance(.12)
	assert(jacobs.struggle.progress < .14)
	var tap := InputEventMouseButton.new()
	tap.pressed = true
	tap.button_index = MOUSE_BUTTON_LEFT
	for step in range(6):
		_input(tap)
	assert(not jacobs.struggle.active() and stairs.down and stairs.subdued)
	assert(stairs.condition == JacobsHouse.Condition.SUBDUED)
	var floor_marks: int = jacobs.floor_decals[1].records.size()
	jacobs.advance_blood_loss(stairs, Encounter.BALANCE.bleed_pool_interval)
	assert(stairs.subdued and jacobs.floor_decals[1].records.size() > floor_marks)
	encounter.cooldown = 0.0
	player.position = stairs.body.position + Vector2(0, 20)
	encounter.handle_mouse(MOUSE_BUTTON_RIGHT, stairs.body.position, jacobs)
	assert(not stairs.subdued)
	assert(stairs.condition == JacobsHouse.Condition.DEAD)
	player.position = JacobsHouse.VIEW.position + JacobsHouse.STAIR
	_unhandled_key_input(e)
	assert(jacobs.floor_number == 2 and not encounter.ornate_hud.minimap.visible)
	assert(jacobs.upstairs_alert and jacobs.looters[4].role == "chair")
	assert(not jacobs.floor_decals[1].visible and jacobs.floor_decals[2].visible)
	assert(movement_blocked(JacobsHouse.VIEW.position + JacobsHouse.LOCKED_DOOR))
	assert(not movement_blocked(JacobsHouse.VIEW.position + Vector2(298, 262)))
	encounter.player_hp = 3
	encounter.player_invincible = 0.0
	jacobs._process(.06)
	assert(jacobs.chair_thrown and not jacobs.flying_chair.is_empty())
	jacobs.step_chair(.55)
	assert(jacobs.floor_number == 1 and encounter.player_hp == 2)
	jacobs.step_chair(.78)
	var landing: Dictionary = jacobs.looters[4]
	var corner: Dictionary = jacobs.looters[7]
	assert(landing.house_floor == 1 and corner.house_floor == 1)
	player.position = landing.body.position + Vector2(0, 13)
	jacobs.grab_guard = 0.0
	assert(jacobs.try_grab(landing) and jacobs.try_grab(corner))
	assert(jacobs.struggle.holders == 2)
	jacobs.struggle.advance(2.6)
	assert(not encounter.has_firearm() and corner.stolen == 0)
	jacobs.settle_looter(corner)
	player.position = corner.body.position
	assert(encounter.open_nearby_loot())
	encounter.inventory_ui.take_all_and_close()
	assert(encounter.has_firearm() and encounter.missing_guns.is_empty())
	player.gesture_time = 0.0
	jacobs.settle_looter(landing)
	player.position = JacobsHouse.VIEW.position + JacobsHouse.STAIR
	_unhandled_key_input(e)
	player.position = JacobsHouse.VIEW.position + Vector2(305, 250)
	jacobs._process(.1)
	assert(not jacobs.looters[6].hidden and jacobs.looters[6].body.visible)
	jacobs.settle_looter(jacobs.looters[5])
	jacobs.settle_looter(jacobs.looters[6])
	player.position = JacobsHouse.VIEW.position + Vector2(607, 311)
	_unhandled_key_input(e)
	assert(jacobs.family_safe)
	player.position = JacobsHouse.VIEW.position + JacobsHouse.STAIR
	_unhandled_key_input(e)
	player.position = JacobsHouse.VIEW.position + JacobsHouse.PATIO_EXIT
	_unhandled_key_input(e)
	assert(jacobs.indoors() and jacobs.back_unlocked)
	_unhandled_key_input(e)
	assert(player.position == JacobsHouse.BACK and not jacobs.indoors())
	assert(encounter.ornate_hud.minimap.visible and not encounter.street_suspended)
	encounter.toggle_inventory()
	_unhandled_key_input(q)
	assert(not encounter.inventory_open() and not running)
	encounter.player_hp = 1
	encounter.player_invincible = 0.0
	assert(encounter.hurt_player(Vector2.ZERO, 1, true))
	player.advance_defeat(Actor.DEFEAT_DURATION)
	encounter.update_hud()
	assert(encounter.player_condition == Encounter.PlayerCondition.UNCONSCIOUS)
	assert(encounter.ornate_hud.knockout_screen.visible and encounter.ornate_hud.notice.text.is_empty())
	encounter.player_hp = 3
	player.defeat_elapsed = -1.0
	encounter.player_condition = Encounter.PlayerCondition.ACTIVE
	encounter.update_hud()

func run_district_smoke() -> void:
	var profile := encounter.profile
	var walk := profile.walk_scale()
	encounter.handle_inventory_shortcut(KEY_TAB)
	assert(encounter.sheet.open)
	encounter.sheet._input(house_test_key(KEY_7))
	encounter.sheet._input(house_test_key(KEY_TAB))
	assert(not encounter.sheet.open)
	assert(profile.walk_scale() > walk and profile.throw_spread() < .19)
	var saved := Encounter.RPG.new()
	saved.restore(profile.snapshot())
	assert(saved.stats == profile.stats and saved.points == profile.points)
	assert(district.dogs.size() == 7 and district.dogs.filter(func(dog): return dog.breed >= 5).size() == 2)
	var bark_paths: Array[String] = []
	for dog in district.dogs:
		if dog.voice.stream is AudioStreamOggVorbis:
			bark_paths.append(dog.voice.stream.resource_path)
			player.position = Vector2(dog.position.x, dog.fence_y)
			dog.advance(.01)
			if dog.deceased:
				assert(not dog.voice.playing)
			else:
				assert(dog.voice.playing and is_equal_approx(dog.voice.pitch_scale, 1.0))
			dog.voice.stop()
	assert(bark_paths.size() == 4 and bark_paths.all(func(path): return bark_paths.count(path) == 1))
	var gate: Dictionary = world.access_points[1]
	player.position = gate.at + Vector2(0,22)
	assert(gate.locked and world.fixed_blocked(gate.at))
	assert(encounter.inventory.stow("crowbar"))
	district.obtain_access(gate,false)
	assert(not district.pending.is_empty() and gate.locked)
	district.step_breach(2.3)
	assert(not gate.locked and gate.open and not world.fixed_blocked(gate.at))
	var reinforced: Dictionary = world.access_points[2]
	player.position = reinforced.at + Vector2(0,22)
	district.obtain_access(reinforced,false)
	assert(district.pending.is_empty() and reinforced.locked)
	assert(encounter.inventory.stow("grinder") and encounter.inventory.stow("tool_battery"))
	district.obtain_access(reinforced,true)
	var battery := encounter.inventory.tool_charge
	district.step_breach(1.1)
	assert(reinforced.open and encounter.inventory.tool_charge == battery - 1)
	assert(district.dogs.any(func(dog): return dog.noise > 0.0))
	var sedan_door: Dictionary = world.access_points.filter(func(panel): return panel.get("car", -1) == 2 and panel.kind == "car door")[0]
	assert(sedan_door.has("car") and sedan_door.locked)
	var sprayer: Dictionary = encounter.actors[9]
	player.position = sprayer.body.position + Vector2(36,0)
	sprayer.cooldown = 0.0
	district.step_sprayer(sprayer, .01)
	assert(encounter.pepper_time > 0.0 and not district.spray_line.is_empty())
	encounter.pepper_time = 0.0
	district.spray_line = {}
	player.position = sprayer.body.position + Vector2(55,0)
	sprayer.cooldown = 0.0
	district.step_sprayer(sprayer,.01)
	assert(encounter.pepper_time == 0.0)
	var officer: Dictionary = encounter.actors[10]
	assert(not officer.escalated)
	district.negotiate(officer,3)
	assert(officer.suspicious and not officer.escalated)
	var car: Dictionary = traffic.cars[0]
	car.pos = Vector2(331,419)
	var old_users := traffic.road_users.duplicate()
	traffic.road_users.clear()
	player.position = car.pos + Vector2(116,20)
	var before: Vector2 = car.pos
	traffic.step_car(car,.10)
	assert(car.pos == before and player.road_pose < 0.0)
	car.hurrying = true
	car.pace = car.speed * 1.9
	car.clip_seen = {player.get_instance_id():true}
	traffic.step_car(car,.10)
	assert(player.road_pose == 0.0 and car.pos.x > before.x)
	traffic.advance_rolls(.26)
	assert(player.scale.x > 1.0 and player.rotation != 0.0)
	traffic.advance_rolls(.35)
	assert(player.z_index < traffic.z_index and player.position.x < car.pos.x)
	traffic.advance_rolls(1.1)
	assert(player.road_pose < 0.0)
	traffic.road_users.assign(old_users)
	car.patrol = "k9"
	car.model = "security"
	car.hurrying = false
	var count_before := encounter.actors.size()
	district.provoke_patrol(car)
	assert(car.deploying and encounter.actors.size() == count_before + 2)
	assert(encounter.actors[-1].attachment.entry().id == "pump_shotgun")
	district._process(.63)
	assert(car.rear_open and district.dogs[-1].working and district.dogs[-1].breed in [0,1])
	print("Suburban smoke: stats, gates, tools, spray, normal braking, rollover and K9 response verified.")

func run_police_response_smoke() -> void:
	district.police_balance = district.police_balance.duplicate()
	var balance = district.police_balance
	assert(is_equal_approx(balance.backup_chance, 0.25))
	var officer: Dictionary = encounter.actors[10]
	var crime_scene: Vector2 = officer.body.position
	balance.backup_chance = 0.0
	var failed := {"body":officer.body}
	district.request_police_response(failed)
	assert(failed.dispatch_checked and not district.response_used)
	balance.backup_chance = 1.0
	district.request_police_response(failed)
	assert(not district.response_used)
	var other := district.add_npc(crime_scene, "pistol", 4, district.step_police)
	other.street_police = true
	encounter.hit_enemy(other, other.hp, Vector2.RIGHT, false)
	assert(other.down and not district.response_used)
	encounter.hit_enemy(officer, 1)
	assert(not officer.down and not district.response_used)
	encounter.hit_enemy(officer, officer.hp)
	assert(officer.down and district.response_used and district.incident == crime_scene)
	player.position = Vector2(700.0, 510.0)
	district.step_police_response(balance.dispatch_delay - 0.5)
	assert(district.response_car.is_empty())
	district.step_police_response(0.5)
	var cruiser := district.response_car
	assert(cruiser.patrol == "bakkie" and cruiser.has("response_stop"))
	var target_x: float = cruiser.response_stop
	assert(is_equal_approx(target_x + traffic.CAR_SIZE.x / 2.0, crime_scene.x))
	for frame in range(1200):
		traffic.step_car(cruiser, 1.0 / 60.0)
		if is_equal_approx(float(cruiser.pos.x), target_x):
			break
	assert(is_equal_approx(float(cruiser.pos.x), target_x))
	var count_before := encounter.actors.size()
	district.step_police_response(balance.inspection_seconds * 0.5)
	assert(cruiser.has("response_stop") and encounter.actors.size() == count_before)
	var car_center := Vector2(cruiser.pos) + traffic.CAR_SIZE * 0.5
	player.position = car_center + Vector2(0, -85)
	district.step_police_response(.1)
	assert(not cruiser.get("deploying", false) and encounter.actors.size() == count_before)
	# A witnessed discharge can trigger a response. A wall between them prevents identification.
	world.fixed_obstacles.append(Rect2(car_center + Vector2(-20, -63), Vector2(40, 10)))
	district.record_player_discharge()
	assert(not cruiser.get("deploying", false))
	world.fixed_obstacles.pop_back()
	district.record_player_discharge()
	assert(cruiser.deploying and encounter.actors.size() == count_before + 1)
	var responder: Dictionary = encounter.actors[-1]
	assert(responder.response_officer and responder.last_seen == player.position)
	player.position = Vector2(250, 800)
	district.step_response_officer(responder, balance.lost_contact_seconds)
	assert(responder.contact_remaining == 0.0 and responder.last_seen != player.position)
	district.response_used = false
	encounter.knock_enemy_out(responder)
	assert(responder.down and not district.response_used and not district.incident.is_finite())
	var quiet := traffic.spawn_police_response(crime_scene)
	quiet.pos.x = quiet.response_stop
	district.response_car = quiet
	district.scene_inspection = 0.0
	district.step_police_response(balance.inspection_seconds)
	assert(not quiet.has("response_stop") and not quiet.get("deploying", false))
	print("Police response smoke: delayed scene arrival, sight checks, disengagement and reinforcement cap verified.")

func run_environment_smoke() -> void:
	var first := district.dogs[0]
	var second := district.dogs[1]
	assert(first.atlas.get_size() == Vector2(280, 448))
	assert(first.dog_rng.seed != second.dog_rng.seed)
	first.facing = 0.0
	first.direction_row = 0
	for frame in range(100):
		first.update_direction(deg_to_rad(25.0 if frame % 2 else 20.0), 1.0 / 60.0)
		assert(first.direction_row == 0)
	first.update_direction(PI / 2.0, .5)
	assert(first.direction_row == 2)
	player.position = Vector2(700.0, 514.0)
	var dog_position := first.position
	first.noise = 0.0
	first.rethink = 0.0
	first.intent = first.Intent.REST
	for frame in range(60):
		first.advance(1.0 / 60.0)
	assert(first.position != dog_position and first.enclosure.has_point(first.position))
	assert(first.position.distance_to(player.position) > 20.0)
	first.alert(first.home + Vector2(40, 0))
	assert(first.intent == first.Intent.STARTLE)

	traffic.cars.clear()
	traffic.road_users.clear()
	traffic.next_spawn = INF
	var timid := traffic.make_car(Vector2(400, 410), 1, 100.0, "sedan_silver")
	var cautious := traffic.make_car(Vector2(400, 505), 1, 100.0, "sedan_silver")
	var panicked := traffic.make_car(Vector2(400, 598), 1, 100.0, "sedan_silver")
	cautious.driver_type = "cautious"
	panicked.driver_type = "panicked"
	traffic.cars.assign([timid, cautious, panicked])
	traffic.react_to_gunfire(Vector2(440, 485))
	assert(timid.hurrying and not cautious.hurrying and panicked.hurrying)
	assert(panicked.alarm_brake > cautious.alarm_brake and cautious.alarm_brake > 0.0)
	traffic.step_car(timid, .12)
	traffic.step_car(cautious, .12)
	assert(timid.pace > timid.speed and cautious.pace < cautious.speed)
	var patrol := traffic.make_car(Vector2(440, 420), 1, 100.0, "security")
	patrol.patrol = "bakkie"
	traffic.disturb_driver(patrol, patrol.pos, false)
	assert(not patrol.hurrying and not patrol.has("alarmed"))

	traffic.cars.clear()
	traffic.balance = traffic.balance.duplicate()
	traffic.balance.return_chance = 1.0
	var persistent := traffic.make_car(Vector2(460, 510), 1, 100.0, "sedan_silver")
	traffic.cars.append(persistent)
	var struck_at := Vector2(persistent.pos) + Vector2(21, 22)
	assert(traffic.impact_vehicle(struck_at, Vector2.RIGHT, struck_at).is_finite())
	assert(persistent.driver_type == "hostile" and persistent.has("incident_x"))
	assert(persistent.damage.hits == 1)
	persistent.pos.x = 2550.0
	traffic._process(.01)
	assert(traffic.cars.is_empty() and is_same(traffic.pending_return.car, persistent))
	traffic._process(traffic.balance.return_delay - .5)
	assert(traffic.cars.is_empty())
	traffic._process(.51)
	assert(traffic.cars.size() == 1 and is_same(traffic.cars[0], persistent))
	assert(persistent.direction == -1 and persistent.damage.hits == 1 and persistent.returning)
	assert(traffic.pending_return.is_empty())
	traffic.step_pending_return()
	assert(traffic.cars.size() == 1)
	persistent.pos.x = 2350.0
	traffic._process(.01)
	assert(traffic.cars.size() == 1 and traffic.pending_return.is_empty())

	traffic.cars.clear()
	var damaged := traffic.make_car(Vector2(896, 525), 1, 120.0, "sedan_silver")
	traffic.cars.append(damaged)
	Traffic.Damage.record_component(damaged.damage, Vector2(.25, .81), 1, -1)
	Traffic.Damage.record_component(damaged.damage, Vector2(.91, .72), 1, -1)
	assert(damaged.damage.wheels.size() == 1 and damaged.damage.lights.size() == 1)
	assert(Traffic.Damage.impaired_speed(damaged.damage) < 1.0 and not traffic.is_disabled(damaged))
	for hit in range(Traffic.Damage.MOTOR_LIMIT):
		Traffic.Damage.record_component(damaged.damage, Vector2(.79, .51), 1, -1)
	assert(traffic.is_disabled(damaged))
	var start: Vector2 = damaged.pos
	traffic.step_car(damaged, .06)
	assert(damaged.pos.x > start.x and damaged.pos.y != start.y)
	assert(damaged.tilt != 0.0 and damaged.pace < damaged.speed)
	var wall := Rect2(1030, 510, 10, 110)
	world.fixed_obstacles.append(wall)
	for frame in range(180):
		traffic.step_car(damaged, 1.0 / 60.0)
	assert(damaged.collision and damaged.pace == 0.0)
	assert(not Traffic.Coast.body_bounds(Rect2(damaged.pos, traffic.CAR_SIZE), damaged.tilt).intersects(wall))
	world.fixed_obstacles.pop_back()
	var parked_wreck := traffic.make_car(Vector2(690, 480), 1, 120.0, "sedan_silver")
	parked_wreck.road_velocity = Vector2.ZERO
	parked_wreck.damage.motor = Traffic.Damage.MOTOR_LIMIT
	traffic.step_car(parked_wreck, .25)
	assert(parked_wreck.pos == Vector2(690, 480) and parked_wreck.pace == 0.0)

	# Advance several live systems together in the actual first street.
	traffic.cars.assign([timid, cautious, panicked])
	var started := Time.get_ticks_usec()
	for frame in range(300):
		for dog in district.dogs:
			dog.advance(1.0 / 60.0)
		traffic._process(1.0 / 60.0)
	assert(world.FOLIAGE.get_size() == Vector2(384, 288))
	print("Upper Ridge environment smoke: canine headings, driver profiles, persistent return, component damage and coast barriers verified.")
	print("Headless street simulation: 300 updates in %d ms." % roundi((Time.get_ticks_usec() - started) / 1000.0))

func house_test_key(key: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	return event
