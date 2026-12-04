extends Node2D
# Arcade-style fictional action gameplay. All health, cooldown and movement
# values are game abstractions rather than real-world weapon performance.
signal gunfire(at: Vector2)
signal npc_provoked(target: Dictionary)
signal police_downed(target: Dictionary)
signal player_discharged

const RPG := preload("res://scripts/rpg_profile.gd")
const LooterProfiles := preload("res://scripts/looter_profiles.gd")
const CharacterSheet := preload("res://scripts/rpg_panel.gd")
const Actor = preload("res://scripts/actor.gd")
const Feedback = preload("res://scripts/character_feedback.gd")
const CZ_DROP_ART := preload("res://assets/props/rendered/CZ_75+P07.jpeg")
const Props = preload("res://scripts/prop_library.gd")
const GroundDecals = preload("res://scripts/ground_decals.gd")
const ChapterState = preload("res://scripts/chapter_state.gd")
const CampaignOverlay := preload("res://scripts/campaign_overlay.gd")
const Audio = preload("res://scripts/preview_audio.gd")
const WeaponVisual = preload("res://scripts/weapon_visual.gd")
const WeaponAccuracy = preload("res://scripts/weapon_accuracy.gd")
const WeaponReticle = preload("res://scripts/weapon_reticle.gd")
const InventoryModel = preload("res://scripts/inventory_model.gd")
const InventoryPanel = preload("res://scripts/inventory_panel.gd")
const OrnateHud = preload("res://scripts/saafiya_hud.gd")
const SpriteKitReview := preload("res://scenes/sprite_kit_review.tscn")
const BALANCE := preload("res://balance/jacobs_house.tres")

const REVOLVER := InventoryModel.REVOLVER_SLOT
const KIT := [
	{"id":"beretta_84fs", "name":"Beretta 84FS","size":InventoryModel.MAG_CAPACITY[0],"interval":0.24,"shot":"beretta_84fs_shot","reload":"beretta_reload"},
	{"id":"cz75_p07", "name":"CZ 75 P-07","size":InventoryModel.MAG_CAPACITY[1],"interval":0.31,"shot":"cz75_shot","reload":"cz75_reload"},
	{"id":"norinco_akm", "name":"AKM","size":InventoryModel.MAG_CAPACITY[2],"interval":0.14,"shot":"akm_shot","reload":"akm_reload"},
	{"id":"sw_revolver_engraved", "name":"Engraved .357 Revolver","size":InventoryModel.REVOLVER_SIZE,"interval":0.38,"shot":"revolver_shot","reload":"revolver_reload"}
]
const ROLES := {
	"knife":{"life":2,"speed":132.0,"reach":23.0,"prop":"blade_icon"},
	"crowbar":{"life":3,"speed":108.0,"reach":28.0,"prop":"crowbar"},
	"grinder":{"life":3,"speed":100.0,"reach":25.0,"prop":"grinder"},
	"sprayer":{"life":2,"speed":47.0,"reach":48.0,"prop":"bottle"},
	"cudgel":{"life":3,"speed":112.0,"reach":26.0,"prop":"club_icon"},
	"brick":{"life":2,"speed":66.0,"reach":156.0,"prop":"brick"},
	"slingshot":{"life":2,"speed":68.0,"reach":185.0,"prop":"slingshot_icon"},
	"pistol":{"life":3,"speed":72.0,"reach":330.0},
	"rifle":{"life":3,"speed":67.0,"reach":255.0},
	"machete":{"life":3,"speed":119.0,"reach":26.0,"prop":"blade_icon"},
	"runner":{"life":2,"speed":112.0,"reach":20.0,"prop":"bottle"}
}
var profile := RPG.new()
var sheet: CharacterSheet
var avatar: Node2D
var street: Node2D
var audio: Node
var held_visual: WeaponVisual
var accuracy := WeaponAccuracy.new()
var reticle: WeaponReticle
var cursor_menu_open: Callable
# External status contribution and persistent arcade exertion are distinct.
var aim_fatigue := 0.0
var exertion := 0.0
var stage_decals: GroundDecals
var shout_cooldown := 0.0
var gunfire_events := 0
var escaped_count := 0
const HEARING_RADIUS := 850.0
const ESCAPE_MARGIN := 45.0
const LEVEL_WIDTH := 2320.0
const PANIC_CAPTIONS := ["Baleka!", "Awu…", "Baleka!"]

var male_death_take := 0
var rng := RandomNumberGenerator.new()
var actors: Array[Dictionary] = []
var bystanders: Array[Dictionary] = []
const ACTION_REACH := 480.0
const CHARACTER_HIT_RADIUS := 18.0
const LOOT_REACH := 42.0
const PISTOL_VOLLEY := [0.28, 0.16]
const MELEE_WINDUP := 0.37
const MELEE_FOLLOW := 0.38
const MELEE_SWINGS := {
	0:preload("res://assets/characters/reactions/swing_00.png"),
	7:preload("res://assets/characters/reactions/swing_07.png"),
	3:preload("res://assets/characters/reactions/cudgel_03.png"),
	4:preload("res://assets/characters/reactions/cudgel_04.png"),
	5:preload("res://assets/characters/reactions/cudgel_05.png"),
	12:preload("res://assets/characters/reactions/swipe_12.png"),
	13:preload("res://assets/characters/reactions/swipe_13.png")
}
const SLING_POSES := {
	5:preload("res://assets/characters/reactions/slingshot_05.png"),
	6:preload("res://assets/characters/reactions/slingshot_06.png"),
	10:preload("res://assets/characters/reactions/slingshot_10.png")
}
const HERO_SWIPE := preload(Actor.HERO_SPRITES + "saafiya_swipe.png")
const BOWIE_SWIPES := [
	preload(Actor.HERO_SPRITES + "saafiya_bowie_swipe_0.png"),
	preload(Actor.HERO_SPRITES + "saafiya_bowie_swipe_1.png"),
	preload(Actor.HERO_SPRITES + "saafiya_bowie_swipe_2.png"),
	preload(Actor.HERO_SPRITES + "saafiya_bowie_swipe_3.png"),
]
const BLADE_STAGGER := 0.55
const BLADE_RECOIL := 14.0
const HERO_PICKUP := preload(Actor.HERO_SPRITES + "saafiya_pickup.png")
const RIFLE_VOLLEY := [0.48, 0.26, 0.26]
const KNIFE_RADIUS := 33.0
var shots: Array[Dictionary] = []
var motes: Array[Dictionary] = []
var loot: Array[Dictionary] = []
var inventory: InventoryModel = InventoryModel.new()
var inventory_ui: InventoryPanel
var player_hp := 3
var player_invincible := 0.0
var cooldown := 0.0
var reload_clock := 0.0
var slot := 0
var rounds := [14,0,24,0]
var spares := [0, 0, 0, 0]
var unlocked := [true,false,false,false]
var shots_fired := 0
var shots_hit := 0
var defeated := 0
var looter_takedowns := 0
var phase := 0
var elapsed := 0.0
var finished := false
var street_suspended := false
var active_house_floor := 0
var offhand_drawn := false
var torch_lit := false
var holstered := false
var pepper_time := 0.0
var missing_guns: Array[int] = []
enum PlayerCondition { ACTIVE, UNCONSCIOUS, DEAD }
var player_condition := PlayerCondition.ACTIVE
var smoke_test := false
var level_id := "feeder"
var ornate_hud
var kit_review: CanvasLayer
var campaign_overlay: CampaignOverlay
var screen_entry := {}
var recovering := false

func configure(main_actor: Node2D, world: Node2D) -> void:
	avatar = main_actor
	street = world

func register_bystanders(characters: Array[Actor]) -> void:
	for character in characters:
		var reaction := Feedback.new()
		reaction.position = character.position
		reaction.z_index = 4
		add_child(reaction)
		bystanders.append({
			"body":character,"feedback":reaction,"down":false,"fall_variant":bystanders.size()%6,
			"panicked":false,"escaped":false,"hesitation":0.0,"escape_x":0.0,
			"escape_lane":character.position.y,"escape_speed":118.0,
			"panic_personality":bystanders.size()%4
		})


func _ready() -> void:
	material = preload("res://assets/ui/inventory/green_screen.tres")
	rng.seed = 4872011
	audio = Audio.new()
	add_child(audio)
	stage_decals = GroundDecals.new()
	stage_decals.configure(ChapterState.stage_decals(get_tree(), level_id), level_id)
	street.add_child(stage_decals)
	held_visual = WeaponVisual.new()
	held_visual.configure(avatar as Actor)
	held_visual.z_index = 6
	add_child(held_visual)
	held_visual.sync_ammo(rounds[slot])
	spawn_group(false)
	inventory.reserves_changed.connect(update_reserves)
	update_reserves()
	make_hud()
	inventory_ui=InventoryPanel.new()
	inventory_ui.configure(inventory, func() -> int: return slot)
	add_child(inventory_ui)
	sheet = CharacterSheet.new()
	sheet.profile = profile
	add_child(sheet)
	reticle = WeaponReticle.new()
	reticle.state = cursor_mode
	reticle.read_spread = player_spread
	reticle.read_family = reticle_family
	add_child(reticle)
	campaign_overlay = CampaignOverlay.new()
	campaign_overlay.can_pause = func() -> bool: return player_hp > 0
	campaign_overlay.continue_requested.connect(recover.bind(false))
	campaign_overlay.redo_requested.connect(recover.bind(true))
	campaign_overlay.title_requested.connect(return_to_title)
	add_child(campaign_overlay)
	smoke_test = "--encounter-smoke" in OS.get_cmdline_user_args()
	if smoke_test:
		call_deferred("run_test")

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if player_hp <= 0:
		return
	if event.keycode == KEY_F10:
		get_viewport().set_input_as_handled()
		return_to_title()
		return
	if event.keycode in [KEY_K, KEY_F7]:
		kit_review = SpriteKitReview.instantiate()
		kit_review.close_requested.connect(close_sprite_kit)
		add_child(kit_review)
		get_tree().paused = true
		get_viewport().set_input_as_handled()

func return_to_title() -> void:
	var tree := get_tree()
	if recovering or tree.current_scene == null:
		return
	recovering = true
	if tree.current_scene.has_method("save_optional_progress"):
		tree.current_scene.save_optional_progress()
	ChapterState.store(tree, self)
	tree.root.set_meta(ChapterState.CONTINUE_SCENE_KEY, tree.current_scene.scene_file_path)
	tree.paused = false
	tree.change_scene_to_file(ChapterState.TITLE_SCENE)

func close_sprite_kit() -> void:
	kit_review.queue_free()
	kit_review = null
	get_tree().paused = false

func spawn_group(return_wave: bool) -> void:
	if level_id == "barricaded_house":
		var house_group := [
			[Vector2(950,530),"runner",0],
			[Vector2(1225,459),"brick",2],
			[Vector2(1470,468),"cudgel",4],
			[Vector2(1605,491),"slingshot",6],
			[Vector2(1760,543),"knife",7],
			[Vector2(1955,552),"pistol",9]
		]
		for item in house_group:
			spawn_character(item[0],item[1],int(item[2]),bool(item[1] in ["pistol","knife","cudgel"]))
		return
	if level_id == "upper_ridge":
		# Opening chapter: compact, abstract arcade encounter, with most
		# residential movement portrayed through neutral passersby.
		var opening := [
			[Vector2(565,519),"runner",0],
			[Vector2(815,456),"brick",3],
			[Vector2(1078,570),"knife",7],
			[Vector2(1136,476),"pistol",9],
			[Vector2(1920,587),"cudgel",5],
			[Vector2(719,574),"runner",6],
			[Vector2(1486,620),"slingshot",10]
		]
		for item in opening:
			spawn_character(item[0],item[1],int(item[2]),bool(item[1] in ["pistol","knife"]))
		return
	var descriptions := [
		[Vector2(626,382),"knife",0,true],
		[Vector2(492,369),"pistol",5,true],
		[Vector2(810,282),"pistol",1,true],
		[Vector2(1035,420),"brick",2],
		[Vector2(1330,290),"cudgel",4,true],
		[Vector2(1650,416),"slingshot",6],
		[Vector2(2060,350),"pistol",9,true],
		[Vector2(1180,420),"runner",11]
	]
	if return_wave:
		descriptions = [
			[Vector2(1680,260),"brick",7,true],
			[Vector2(1220,424),"cudgel",3],
			[Vector2(900,280),"slingshot",5,true],
			[Vector2(660,430),"pistol",8]
		]
	for desc in descriptions:
		spawn_character(desc[0],desc[1],int(desc[2]),bool(desc[3]) if desc.size()>3 else false)

func spawn_character(at: Vector2, kind: String, look: int, male_voice: bool = false) -> void:
	var character := Actor.new()
	character.position = at
	character.wardrobe_index = look
	if kind in ["knife", "cudgel", "machete", "crowbar", "grinder"]:
		character.action_atlas = MELEE_SWINGS.get(look)
	elif kind == "slingshot":
		character.action_atlas = SLING_POSES.get(look)
	character.z_index = 2
	add_child(character)
	var attachment: Node2D
	if kind in ["pistol", "rifle"]:
		var firearm := WeaponVisual.new()
		firearm.configure(character, false)
		firearm.choose_slot(1 if kind == "pistol" else 2)
		attachment = firearm
	else:
		var prop := Sprite2D.new()
		prop.texture = Props.texture(ROLES[kind]["prop"])
		prop.scale = Vector2.ONE * (0.105 if kind in ["slingshot", "cudgel"] else 0.095)
		prop.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		attachment = prop
		position_held_prop(character, prop, false, 0.0)
	attachment.z_index = 1
	character.add_child(attachment)
	var feedback := Feedback.new()
	feedback.position = at
	feedback.z_index = 4
	add_child(feedback)
	actors.append({
		"body":character,"attachment":attachment,"feedback":feedback,
		"kind":kind,"archetype":LooterProfiles.choose(kind, look),"hp":int(ROLES[kind]["life"]),
		"max":int(ROLES[kind]["life"]),"alerted":false,
		"cooldown":rng.randf_range(0.4,1.3),"attack":0.0,
		"windup":0.0,"volley":0,"aim":0.0,
		"reaction":0.0,"wander":rng.randf_range(0,TAU),
		"origin":at,"down":false,"visible_prop":true,"flee_said":false,"male_voice":male_voice,
		"fall_variant":(look+actors.size())%6,
		"startle":0.0,"fleeing":false,"escaped":false,
		"escape_x":0.0,"escape_lane":at.y,"escape_speed":110.0,
		"cash_rand":([0,35,0,0,80,0,20,0,0,50,0,0][actors.size()%12])
	})

# The alarm propagates through the fictional level without requiring line of sight.
# It deliberately uses simplified stage reactions rather than tactical sensing.
func on_gunfire(at: Vector2) -> void:
	gunfire_events += 1
	gunfire.emit(at)
	var alarms := 0
	for person in bystanders:
		if bool(person["down"]) or bool(person["escaped"]):
			continue
		var body: Actor = person["body"]
		var distance := body.position.distance_to(at)
		if distance <= HEARING_RADIUS:
			start_bystander_escape(person, at)
			alarms += 1
	for enemy in actors:
		if bool(enemy["down"]) or bool(enemy["escaped"]) or enemy.get("street_police",false):
			continue
		var body: Actor = enemy["body"]
		if body.position.distance_to(at) > HEARING_RADIUS:
			continue
		var feedback: Node2D = enemy["feedback"]
		var first_alarm: bool = not bool(enemy["alerted"])
		enemy["alerted"] = true
		var kind: String = enemy.kind
		if kind in ["runner", "brick", "slingshot"]:
			start_enemy_escape(enemy, at)
		elif first_alarm:
			enemy.startle = rng.randf_range(0.18, 0.36)
			body.start_reaction(float(enemy.startle))
			feedback.show_alert("!")
			feedback.show_caption("Nangu!")
		alarms += 1
	if alarms > 0 and shout_cooldown <= 0.0:
		audio.play_cue("crowd_shout")
		shout_cooldown = 2.5

func escape_parameters(state: Dictionary, alarm: Vector2) -> void:
	var body: Actor = state["body"]
	var towards_west := body.position.x < alarm.x
	state["escape_x"] = -ESCAPE_MARGIN if towards_west else LEVEL_WIDTH + ESCAPE_MARGIN
	if level_id == "feeder":
		state["escape_lane"] = 184.0 if body.position.y < 335.0 else 520.0
	else:
		state["escape_lane"] = 412.0 if body.position.y < alarm.y else 647.0
	state["escape_speed"] = rng.randf_range(108.0,155.0)

func start_bystander_escape(person: Dictionary, alarm: Vector2 = Vector2.INF) -> void:
	if bool(person["panicked"]):
		return
	person["panicked"] = true
	person["hesitation"] = [0.0,0.17,0.42,0.08][int(person["panic_personality"])]
	escape_parameters(person, avatar.position if alarm == Vector2.INF else alarm)
	var body: Actor = person["body"]
	body.set_meta("panic_run",true)
	var feedback: Node2D = person["feedback"]
	feedback.show_alert("!")
	feedback.show_caption(PANIC_CAPTIONS[int(person["panic_personality"])%PANIC_CAPTIONS.size()])

func start_enemy_escape(enemy: Dictionary, alarm: Vector2) -> void:
	if bool(enemy["fleeing"]):
		return
	enemy["fleeing"] = true
	enemy["startle"] = rng.randf_range(0.14,0.35)
	escape_parameters(enemy, alarm)
	var feedback: Node2D = enemy["feedback"]
	feedback.show_alert("!")
	feedback.show_caption("Baleka!")

func advance_escape(state: Dictionary, delta: float) -> void:
	if bool(state["escaped"]):
		return
	var body: Actor = state["body"]
	var feedback: Node2D = state["feedback"]
	if float(state.get("hesitation",0.0)) > 0.0:
		state["hesitation"] = maxf(0.0,float(state["hesitation"])-delta)
		body.animate(delta,Vector2.ZERO,body.facing)
		feedback.position = body.position
		return
	var start := body.position
	var speed: float = state["escape_speed"]
	var x_target: float = state["escape_x"]
	var lane: float = state["escape_lane"]
	var lateral := clampf(lane-body.position.y,-speed*0.42*delta,speed*0.42*delta)
	var next_y := body.position+Vector2(0,lateral)
	# Some legacy pedestrian starting positions overlap scenic car blockers.
	# Let them step out of an existing overlap towards the open escape lane.
	var trapped: bool = street.blocked(start,5.0)
	if not street.blocked(next_y,5.0) or (trapped and absf(lane-next_y.y) < absf(lane-start.y)):
		body.position = next_y
	var x_step := clampf(x_target-body.position.x,-speed*delta,speed*delta)
	var next_x := body.position+Vector2(x_step,0)
	# Escape remains simulated all the way to the actual ends of the stage.
	var beyond: bool = next_x.x < 5.0 or next_x.x > LEVEL_WIDTH-5.0
	if beyond or not street.blocked(next_x,5.0):
		body.position = next_x
	var displacement := body.position-start
	body.animate(delta,displacement,displacement.angle() if displacement.length_squared()>0.001 else body.facing,false,true)
	feedback.position = body.position
	if body.position.x < -28.0 or body.position.x > LEVEL_WIDTH+28.0:
		state["escaped"] = true
		body.visible = false
		feedback.visible = false
		if state.has("attachment"):
			state["attachment"].visible = false
		escaped_count += 1
		update_hud()

func make_hud() -> void:
	ornate_hud = OrnateHud.new()
	ornate_hud.configure(avatar, street, self, level_id)
	add_child(ornate_hud)
	update_hud()

func update_hud() -> void:
	if not is_instance_valid(ornate_hud):
		return
	var message := ""
	var unconscious: bool = player_hp <= 0 and avatar.defeat_elapsed >= Actor.DEFEAT_DURATION \
		and player_condition == PlayerCondition.UNCONSCIOUS
	ornate_hud.show_knockout(unconscious)
	if finished:
		message = "ROUTE COMPLETE\nEsc to pause"
	ornate_hud.show_encounter_notice(message)

func set_phase(next: int) -> void:
	if next == phase:
		return
	phase = next
	if next == 1:
		# Equipment does not appear automatically at a waypoint.
		spawn_group(true)
		audio.play_cue("alert")
	elif next == 2:
		finished = true
	update_hud()

func equip(number: int) -> void:
	if player_hp <= 0 or number < 0 or number >= KIT.size() or not unlocked[number] or number in missing_guns:
		return
	slot = number
	holstered = false
	if slot == 2:
		offhand_drawn = false
	if is_instance_valid(held_visual):
		held_visual.choose_slot(slot)
		held_visual.sync_ammo(rounds[slot])
	reload_clock = 0.0
	audio.play_cue("pickup")
	if inventory_open():
		inventory_ui.board.queue_redraw()
	update_hud()

func equip_quick(index: int) -> void:
	if index >= 0 and index < inventory.quick_slots.size():
		equip(inventory.quick_slots[index])

func start_with_revolver() -> void:
	unlocked[0] = false
	unlocked[REVOLVER] = true
	rounds[0] = 0
	rounds[REVOLVER] = InventoryModel.REVOLVER_SIZE
	inventory.prepare_revolver()
	equip(REVOLVER)

func update_reserves() -> void:
	for weapon in range(KIT.size()):
		spares[weapon] = inventory.reserve_count(weapon)
	update_hud()

func handle_inventory_shortcut(key: int) -> bool:
	if key == KEY_TAB and player_hp > 0 and (sheet.open or not inventory_ui.open):
		sheet.toggle()
		get_viewport().set_input_as_handled()
		return true
	if sheet.open:
		if key == KEY_Q:
			sheet.toggle()
		get_viewport().set_input_as_handled()
		return true
	if not inventory_open() or (key != KEY_E and key != KEY_Q):
		return false
	if key == KEY_Q:
		inventory_ui.close_inventory()
	elif inventory_ui.taking.is_valid():
		inventory_ui.take_all_and_close()
	get_viewport().set_input_as_handled()
	return true

func refill() -> void:
	if player_hp <= 0:
		if player_condition == PlayerCondition.UNCONSCIOUS and avatar.defeat_elapsed >= Actor.DEFEAT_DURATION:
			recover(false)
		return
	if not has_firearm() or not world_interaction_allowed() or inventory_open() or avatar.gesture_time > 0.0:
		return
	if not inventory.can_reload(slot, rounds[slot]):
		return
	var cue: String = KIT[slot].reload
	# Stay in the reload state while this project's replacement clip plays.
	# Avoid completing early and layering a synthesized 'reset' tone over it.
	var stream: AudioStream = audio.stream_for(cue)
	reload_clock = clampf(stream.get_length(), 0.65, 4.0) if stream != null else 1.5
	held_visual.begin_service(reload_clock)
	audio.play_cue(cue)
	update_hud()

func capture_screen_entry() -> void:
	screen_entry = ChapterState.snapshot(self)
	if level_id == "upper_ridge":
		ChapterState.preserve_run_start(get_tree(), screen_entry)

func recover(redo_stage: bool) -> void:
	var tree := get_tree()
	if recovering or tree.current_scene == null:
		return
	recovering = true
	tree.paused = false
	if redo_stage:
		var starting: Dictionary = tree.root.get_meta(ChapterState.RUN_START_KEY, {})
		ChapterState.reset(tree)
		if not starting.is_empty():
			ChapterState.set_screen_entry(tree, ChapterState.FIRST_SCREEN, starting)
		tree.change_scene_to_file(ChapterState.FIRST_SCREEN)
	else:
		ChapterState.clear_stage_decals(tree, level_id)
		if not screen_entry.is_empty():
			ChapterState.set_screen_entry(tree, tree.current_scene.scene_file_path, screen_entry)
		tree.reload_current_scene()

func fire_player(aim_override: Vector2 = Vector2.INF, room: Node2D = null) -> void:
	if not world_interaction_allowed() or not has_firearm() or finished or cooldown > 0.0 or inventory_open() or avatar.gesture_time > 0.0:
		return
	if rounds[slot] <= 0:
		audio.play_cue("reset")
		return
	rounds[slot] -= 1
	held_visual.sync_ammo(rounds[slot])
	cooldown = float(KIT[slot]["interval"])
	shots_fired += 1
	var aim := get_global_mouse_position() if aim_override == Vector2.INF else aim_override
	var heading := (aim - avatar.position).normalized()
	if heading.length_squared() < 0.01:
		heading=Vector2.RIGHT
	var spread := player_spread()
	heading = heading.rotated(rng.randf_range(-spread, spread))
	accuracy.fired(KIT[slot].id)
	aim = avatar.position + heading * avatar.position.distance_to(aim)
	var decals := stage_decals
	if room == null:
		resolve_player_action(avatar.position, heading, aim)
		player_discharged.emit()
	else:
		room.resolve_shot(avatar.position, heading)
		decals = room.floor_decals[active_house_floor]
	decals.eject(held_visual.burst(heading))
	audio.play_cue(KIT[slot].shot)
	if room == null:
		on_gunfire(avatar.position)
	update_hud()

func swipe(room: Node2D = null, subdued: Dictionary = {}) -> bool:
	if (street_suspended and room == null) or finished or not world_interaction_allowed() or cooldown > 0.0 or inventory_open():
		return false
	var item := inventory.item_for_slot("Offhand")
	if not item in ["knife", "stiletto", "crowbar"] or avatar.gesture_time > 0.0:
		return false
	var target: Dictionary = {}
	var reach := KNIFE_RADIUS
	var candidates: Array[Dictionary] = room.looters if room != null else actors
	for candidate in candidates:
		if not subdued.is_empty():
			target = subdued
			break
		if candidate.down or candidate.escaped:
			continue
		if room != null and not room.valid(candidate):
			continue
		var point: Vector2 = candidate.body.position
		var distance := avatar.position.distance_to(point)
		var contact: Vector2 = room.trace(avatar.position, point) if room != null else stage_trace(avatar.position, point)
		if distance < reach and contact == point:
			target = candidate
			reach = distance
	var heading := float(avatar.facing)
	if not target.is_empty():
		var offset: Vector2 = target.body.position - avatar.position
		heading = offset.angle()
		var direction := offset.normalized() if not offset.is_zero_approx() else Vector2.from_angle(avatar.facing)
		hit_enemy(target, profile.melee_damage() + int(item == "crowbar"), direction, true, item != "crowbar")
		audio.play_cue("knife_swipe")
	if item == "stiletto":
		var hold_pistol := has_firearm() and slot != 2
		var pose := (3 if slot == REVOLVER else slot + 1) if hold_pistol else 0
		avatar.play_gesture(BOWIE_SWIPES[pose], .42, heading, hold_pistol)
	else:
		avatar.play_gesture(HERO_SWIPE, .42, heading)
	cooldown = .55
	return true

func player_spread() -> float:
	var status_penalty := offhand_spread() + .23 * clampf(pepper_time / 2.4, 0.0, 1.0)
	var condition := clampf(aim_fatigue + exertion + (1.0 - clampf(float(player_hp) / 3.0, 0.0, 1.0)) * .30 + inventory.carried_burden() * .20, 0.0, 1.0)
	return accuracy.spread(KIT[slot].id, 3, avatar.crouched, condition, status_penalty, profile.arcade_precision_scale())

func reticle_family() -> String:
	return WeaponAccuracy.WEAPONS[KIT[slot].id].family

func world_interaction_allowed() -> bool:
	return player_hp > 0 and reload_clock <= 0.0 and avatar.road_pose < 0.0

func cursor_mode() -> int:
	if inventory_open() or get_tree().paused or finished or player_hp <= 0 \
			or (cursor_menu_open.is_valid() and cursor_menu_open.call()):
		return WeaponReticle.Mode.SYSTEM
	if reload_clock > 0.0:
		return WeaponReticle.Mode.RELOADING
	if not world_interaction_allowed():
		return WeaponReticle.Mode.UNAVAILABLE
	return WeaponReticle.Mode.TARGET if has_firearm() else WeaponReticle.Mode.SYSTEM

func offhand_spread() -> float:
	if not offhand_drawn or slot == 2:
		return 0.0
	match inventory.item_for_slot("Offhand"):
		"knife", "stiletto": return deg_to_rad(BALANCE.pistol_knife_spread_degrees)
		"torch": return deg_to_rad(BALANCE.pistol_torch_spread_degrees)
	return 0.0

func has_firearm() -> bool:
	return not holstered and unlocked[slot] and not slot in missing_guns

func confiscate_firearm() -> int:
	if not has_firearm():
		return -1
	missing_guns.append(slot)
	holstered = true
	cancel_reload()
	return slot

func place_confiscated_gun(weapon: int, point: Vector2, floor_id: int) -> void:
	var entries: Array[Dictionary] = [{"item":InventoryModel.WEAPONS[weapon],
		"label":"Recover " + KIT[weapon].name, "recovery":weapon}]
	loot.append({"point":point, "items":entries, "house_floor":floor_id})

func handle_mouse(button: int, aim: Vector2, room: Node2D = null) -> void:
	if player_hp <= 0 or inventory_open() or avatar.road_pose >= 0.0:
		return
	# Equipment changes can still cancel a reload.
	if reload_clock > 0.0 and button != MOUSE_BUTTON_MIDDLE:
		return
	var accessory_item := inventory.item_for_slot("Offhand")
	match button:
		MOUSE_BUTTON_MIDDLE:
			if not accessory_item.is_empty():
				offhand_drawn = not offhand_drawn
				if offhand_drawn and slot == 2:
					holstered = true
					cancel_reload()
				if not offhand_drawn:
					torch_lit = false
		MOUSE_BUTTON_RIGHT:
			if room != null and room.finish_subdued(aim):
				return
			if offhand_drawn:
				if accessory_item == "torch":
					torch_lit = not torch_lit
				else:
					swipe(room)
		MOUSE_BUTTON_LEFT:
			if has_firearm():
				fire_player(aim, room)
			elif offhand_drawn:
				swipe(room)

func toggle_holster() -> void:
	if player_hp > 0 and not inventory_open() and slot not in missing_guns:
		holstered = not holstered
		if holstered:
			cancel_reload()
		elif slot == 2:
			offhand_drawn = false

func cancel_reload() -> void:
	if reload_clock > 0.0:
		reload_clock = 0.0
		held_visual.finish_service(rounds[slot])
		update_hud()

func show_cabin() -> void:
	var entries: Array[Dictionary] = []
	for item in inventory.cabin:
		entries.append({"item":item, "label":InventoryModel.ITEM_NAMES[item]})
	inventory_ui.show_loot(entries, take_cabin, "MUSTANG CABIN")

func take_cabin(entry: Dictionary) -> String:
	if entry.item not in inventory.cabin or not inventory.stow(entry.item):
		return ""
	inventory.cabin.erase(entry.item)
	inventory_ui.contents.erase(entry)
	audio.play_cue("pickup")
	return "bag"

func resolve_player_action(origin: Vector2, direction: Vector2, aim: Vector2 = Vector2.INF) -> void:
	# Immediate fictional arcade collision: no tracer or projectile rendering.
	var full_reach := origin + direction * ACTION_REACH
	var reach_end := stage_trace(origin, full_reach)
	var nearest := ACTION_REACH + 1.0
	var candidate: Dictionary = {}
	var ambient := false
	for item in actors:
		if bool(item["down"]) or bool(item.get("escaped",false)):
			continue
		var body: Actor = item["body"]
		var point := Geometry2D.get_closest_point_to_segment(body.position,origin,reach_end)
		var along := origin.distance_to(point)
		if body.position.distance_to(point) <= CHARACTER_HIT_RADIUS and along < nearest \
			and not street.blocked(point, 2.0) and stage_trace(point, body.position) == body.position:
			nearest = along
			candidate = item
			ambient = false
	for item in bystanders:
		if bool(item["down"]) or bool(item.get("escaped",false)):
			continue
		var body: Actor = item["body"]
		var point := Geometry2D.get_closest_point_to_segment(body.position,origin,reach_end)
		var along := origin.distance_to(point)
		if body.position.distance_to(point) <= CHARACTER_HIT_RADIUS and along < nearest \
			and stage_trace(point, body.position) == body.position:
			nearest = along
			candidate = item
			ambient = true
	if candidate.is_empty():
		if reach_end != full_reach and street.has_method("impact_vehicle"):
			var contact: Vector2 = street.impact_vehicle(reach_end + direction * 6.0, direction, aim)
			if contact.is_finite():
				motes.append({"point":contact, "life":0.28})
				audio.play_cue("vehicle_impact")
		return
	if ambient:
		affect_bystander(candidate, direction)
	else:
		hit_enemy(candidate, 1, direction)
	shots_hit += 1
	update_hud()

func stage_trace(from: Vector2, to: Vector2) -> Vector2:
	var steps := maxi(1, ceili(from.distance_to(to) / 6.0))
	for i in range(1, steps + 1):
		if street.blocked(from.lerp(to, float(i) / steps), 2.0):
			return from.lerp(to, float(i - 1) / steps)
	return to

func register_character_impact(feedback: Node2D) -> void:
	# A distinct local mark per character and per hit, not a fixed stamp.
	var local := Vector2(rng.randf_range(-4.8,4.8),rng.randf_range(-4.8,4.8))
	feedback.register_impact(local,rng.randf_range(0.7,1.55))

func begin_collapse(target: Dictionary, pool_strength: float = 1.0) -> void:
	var body: Actor = target["body"]
	var style := posmod(int(target.get("fall_variant", 0)), Actor.COLLAPSE_NAMES.size())
	target["fall_clock"] = 0.0
	target["fall_duration"] = Actor.COLLAPSE_TIMES[style] * (0.94 + 0.025 * posmod(body.wardrobe_index, 6))
	body.z_index = 0
	target.feedback.z_index = 0
	body.start_collapse(style)
	var lean := Vector2.from_angle(body.collapse_facing)
	var rest_offset: Vector2 = [lean * 3.0, -lean * 3.0, lean.orthogonal() * 3.0,
		-lean.orthogonal() * 3.0, lean * 2.0, -lean * 2.0][style]
	var decals: GroundDecals = target.get("decals", stage_decals)
	if pool_strength > 0.0:
		decals.pool(body.global_position + rest_offset, body.collapse_facing,
			float(target["fall_duration"]) * 0.55, pool_strength)

func advance_collapse(target: Dictionary, delta: float) -> void:
	var body: Actor = target["body"]
	var duration: float = target["fall_duration"]
	target["fall_clock"] = minf(float(target["fall_clock"]) + delta, duration)
	body.set_down_progress(float(target["fall_clock"]) / duration)

func affect_bystander(target: Dictionary, direction: Vector2 = Vector2.ZERO) -> void:
	if bool(target["down"]):
		return
	target["down"] = true
	var person: Actor = target["body"]
	var feedback: Node2D = target["feedback"]
	register_character_impact(feedback)
	feedback.show_caption("Awu…")
	begin_collapse(target)
	stage_decals.impact(person.global_position, direction, 0.83)
	audio.play_cue("reaction")

func add_shot(start: Vector2, direction: Vector2, friendly: bool, kind: String, velocity: float, source: Node2D = null) -> void:
	shots.append({"point":start,"prior":start,"vector":direction.normalized()*velocity,
	"friendly":friendly,"kind":kind,"life":0.32 if friendly else 1.05,"rotation":rng.randf_range(0,TAU),"source":source})
	if shots.size()>90:
		shots.pop_front()

func throw_brick() -> void:
	var index := inventory.bag.find("brick")
	if index < 0 or inventory_open() or not world_interaction_allowed() or cooldown > 0.0 or street_suspended:
		return
	var direction := avatar.position.direction_to(get_global_mouse_position())
	if direction.is_zero_approx():
		return
	inventory.remove("bag", index)
	var spread := profile.throw_spread()
	add_shot(avatar.position + direction * 12.0, direction.rotated(rng.randf_range(-spread, spread)), true, "brick", 530.0)
	cooldown = .55

func nearby_loot() -> Dictionary:
	var nearest: Dictionary = {}
	var reach := LOOT_REACH
	for pile in loot:
		if int(pile.get("house_floor", 0)) != active_house_floor:
			continue
		var distance := avatar.position.distance_to(pile.point)
		if distance < reach and not pile.items.is_empty():
			nearest = pile
			reach = distance
	return nearest

func open_nearby_loot() -> bool:
	if not world_interaction_allowed() or inventory_open():
		return false
	var pile := nearby_loot()
	if pile.is_empty():
		return false
	inventory_ui.show_loot(pile.items, take_loot.bind(pile))
	return true

func take_loot(entry: Dictionary, pile: Dictionary) -> String:
	if player_hp <= 0 or not inventory_open() or avatar.position.distance_to(pile.point) >= LOOT_REACH:
		return ""
	var items: Array[Dictionary] = pile.items
	var index := items.find(entry)
	if index == -1:
		return ""
	var destination := "bag"
	match entry.item:
		"cash":
			inventory.add_cash(entry.amount)
			destination = "wallet"
		"beretta", "pistol", "rifle", "revolver":
			if entry.has("recovery"):
				missing_guns.erase(int(entry.recovery))
				equip(int(entry.recovery))
				destination = "equipment"
			else:
				var index_slot := InventoryModel.WEAPONS.find(entry.item)
				if not unlocked[index_slot]:
					unlocked[index_slot] = true
					rounds[index_slot] = int(KIT[index_slot]["size"])
					inventory.equipment[InventoryModel.WEAPON_EQUIPMENT[index_slot]] = KIT[index_slot]["name"]
					inventory.unlock_quick(index_slot)
					destination = "equipment"
				elif not inventory.stow(entry.item):
					return ""
		_:
			if not inventory.stow(entry.item):
				return ""
			var ammo_type := InventoryModel.MAGAZINES.find(entry.item)
			if ammo_type >= 0:
				inventory.loose_rounds[ammo_type] += int(entry.get("loose_rounds", 0))
	items.remove_at(index)
	if items.is_empty():
		loot.erase(pile)
	avatar.play_gesture(HERO_PICKUP, .38, avatar.position.angle_to_point(pile.point))
	audio.play_cue("pickup")
	update_hud()
	return destination

func toggle_inventory() -> void:
	if player_hp > 0 and is_instance_valid(inventory_ui):
		inventory_ui.toggle()

func show_car_boot() -> void:
	if player_hp > 0 and is_instance_valid(inventory_ui):
		inventory_ui.show_inventory(true)

func inventory_open() -> bool:
	return (is_instance_valid(inventory_ui) and inventory_ui.open) or (is_instance_valid(sheet) and sheet.open)

func hit_enemy(target: Dictionary, amount: int, direction: Vector2 = Vector2.ZERO, player_credit: bool = true, blade: bool = false) -> void:
	if bool(target["down"]):
		return
	if player_credit and target.get("street_police", false):
		npc_provoked.emit(target)
	target["hp"] = maxi(0,int(target["hp"])-amount)
	var feedback = target["feedback"]
	var body: Actor = target.body
	var fatal := int(target.hp) <= 0
	var decals: GroundDecals = target.get("decals", stage_decals)
	target.reaction = BLADE_STAGGER if blade else .28
	register_character_impact(feedback)
	feedback.show_caption("Awu…")
	decals.impact(body.global_position, direction, 1.48 if blade else (1.14 if fatal else .82))
	if blade:
		body.facing = (-direction).angle()
		body.action_phase = -1.0
		if fatal:
			body.gait_moving = false
			target.fall_variant = 1
		else:
			target.blade_stagger = BLADE_STAGGER
			target.blade_direction = direction
			target.windup = 0.0
			target.attack = 0.0
			target.volley = 0
	if fatal:
		target["down"]=true
		if player_credit and target.get("street_police", false):
			police_downed.emit(target)
		var on_collapse: Callable = target.get("on_collapse", Callable())
		if on_collapse.is_valid():
			on_collapse.call(target, false)
		target["attachment"].visible=false
		begin_collapse(target, 1.18 if blade else (.46 if target.get("subdued", false) else 1.0))
		defeated+=1
		if player_credit:
			profile.award(15)
		var kind: String = target.kind
		if player_credit and not target.get("subdued", false) and kind not in ["rifle", "machete"]:
			looter_takedowns += 1
		var item: String = target.get("loot_item", "knife" if kind == "machete" else kind)
		var items: Array[Dictionary] = []
		if InventoryModel.ITEM_NAMES.has(item):
			items.append({"item":item, "label":InventoryModel.ITEM_NAMES[item]})
		if item == "pistol":
			items.append({"item":"pistol_mag", "label":InventoryModel.ITEM_NAMES["pistol_mag"], "loose_rounds":4})
		elif kind == "rifle":
			items.append({"item":"rifle_mag", "label":InventoryModel.ITEM_NAMES["rifle_mag"], "loose_rounds":8})
		var notes: int=int(target.get("cash_rand",0))
		if notes > 0:
			items.append({"item":"cash", "label":"Wallet · R%d" % notes, "amount":notes})
		if not items.is_empty():
			loot.append({"point":target["body"].position, "items":items, "house_floor":target.get("house_floor", 0)})
		if int(target.get("stolen", -1)) >= 0:
			place_confiscated_gun(int(target.stolen), target.body.position, int(target.house_floor))
			target.stolen = -1
		if target.get("subdued", false):
			audio.play_cue("reaction")
		elif bool(target.get("male_voice",false)):
			var id := "male_looter_death_1" if male_death_take%2==0 else "male_looter_death_2"
			male_death_take+=1
			audio.play_cue(id)
		else:
			audio.play_cue("down")
	else:
		body.start_reaction(float(target.reaction))
		audio.play_cue("reaction")
	update_hud()

func step_blade_stagger(target: Dictionary, delta: float, solid: Callable) -> bool:
	var previous := float(target.get("blade_stagger", 0.0))
	if previous <= 0.0:
		return false
	var remaining := maxf(0.0, previous - delta)
	target.blade_stagger = remaining
	var direction: Vector2 = target.blade_direction
	var body: Actor = target.body
	var distance := BLADE_RECOIL * (pow(previous / BLADE_STAGGER, 2.0) - pow(remaining / BLADE_STAGGER, 2.0))
	var destination := body.position + direction * distance
	if not solid.call(destination, 7.0):
		body.position = destination
	# Preserve the backward-facing recoil pose while the body slides away.
	body.animate(delta, Vector2.ZERO, (-direction).angle())
	target.feedback.position = body.position
	var bleed_at := BLADE_STAGGER * .32
	if previous > bleed_at and remaining <= bleed_at:
		var decals: GroundDecals = target.get("decals", stage_decals)
		decals.pool(body.global_position, direction.angle(), .12, .58)
	return true

func knock_enemy_out(target: Dictionary) -> void:
	if target.down:
		return
	target.down = true
	if target.get("street_police", false):
		police_downed.emit(target)
	var on_collapse: Callable = target.get("on_collapse", Callable())
	if on_collapse.is_valid():
		on_collapse.call(target, true)
	target.attachment.hide()
	begin_collapse(target, 0.0)
	if int(target.get("stolen", -1)) >= 0:
		place_confiscated_gun(int(target.stolen), target.body.position, int(target.house_floor))
		target.stolen = -1
	target.feedback.show_caption("Unconscious", 2.3)

func hurt_player(direction: Vector2 = Vector2.ZERO, damage: int = 1, nonlethal: bool = false, room_decals: GroundDecals = null) -> bool:
	if player_invincible > 0.0 or player_hp <= 0:
		return false
	player_hp = maxi(0, player_hp - damage)
	player_invincible = 0.82
	var decals := room_decals if room_decals != null else stage_decals
	if not nonlethal:
		decals.impact(avatar.global_position, direction, 0.78)
	if player_hp > 0 or nonlethal:
		audio.play_cue("reaction")
	if player_hp <= 0:
		player_condition = PlayerCondition.UNCONSCIOUS if nonlethal else PlayerCondition.DEAD
		avatar.start_defeat()
		avatar.modulate = Color.WHITE
		held_visual.hide()
		inventory_ui.close_inventory()
		if sheet.open:
			sheet.toggle()
		cancel_reload()
		if not nonlethal:
			avatar.road_pose = -1.0
			campaign_overlay.start_death()
			decals.pool(avatar.global_position, float(avatar.facing), 0.18, 0.87)
	update_hud()
	return true

func vehicle_clip(body: Actor, direction: Vector2) -> void:
	if body == avatar:
		hurt_player(direction, 1, true)

func update_character(target: Dictionary, delta: float) -> void:
	var body: Actor = target["body"]
	var accessory: Node2D = target["attachment"]
	var feedback: Node2D = target["feedback"]
	target["reaction"]=maxf(0.0,float(target["reaction"])-delta)
	feedback.advance(delta)
	feedback.position=body.position
	if bool(target["escaped"]) or body.road_pose >= 0.0:
		return
	if bool(target["down"]):
		advance_collapse(target,delta)
		feedback.position=body.position
		return
	if step_blade_stagger(target, delta, street.blocked):
		return
	var custom: Callable = target.get("street_step", Callable())
	if custom.is_valid():
		custom.call(target, delta)
		return
	if target.get("stood_down", false):
		body.animate(delta, Vector2.ZERO, body.position.angle_to_point(avatar.position))
		return
	target["cooldown"]=maxf(0.0,float(target["cooldown"])-delta)
	target["attack"]=maxf(0.0,float(target["attack"])-delta)
	target["startle"]=maxf(0.0,float(target["startle"])-delta)
	if bool(target["fleeing"]):
		if float(target["startle"])>0.0:
			body.animate(delta,Vector2.ZERO,body.facing)
		else:
			advance_escape(target,delta)
		return
	if float(target["startle"])>0.0:
		body.animate(delta,Vector2.ZERO,body.facing)
		return
	var to_avatar := avatar.position-body.position
	var distance := to_avatar.length()
	var kind: String = target.kind
	var melee := kind in ["knife", "cudgel", "machete", "crowbar", "grinder"]
	var ranged := kind in ["pistol", "rifle"]
	var clear_lane := distance <= 475.0 and stage_trace(body.position, avatar.position) == avatar.position
	var motion := Vector2.ZERO
	var heading := to_avatar.angle()
	var notice_radius := 385.0 if ranged else 250.0
	var alerted_radius := 475.0 if ranged else 380.0
	if float(target.windup) > 0.0:
		heading = target.aim
		target.windup = maxf(0.0, float(target.windup) - delta)
		if target.windup == 0.0:
			if ranged:
				fire_volley(target)
			elif melee:
				target.attack = MELEE_FOLLOW
				target.cooldown = 0.58
				if distance < float(ROLES[kind].reach) + 4.0 and clear_lane:
					hurt_player(to_avatar.normalized())
	elif (distance < notice_radius or (bool(target.alerted) and distance < alerted_radius)) and player_hp > 0:
		if not bool(target["alerted"]):
			target["alerted"]=true
			feedback.show_alert("?")
			feedback.show_caption("Nangu!")
			if shout_cooldown <= 0.0:
				audio.play_cue("crowd_shout")
				shout_cooldown = 3.2
			else:
				audio.play_cue("alert")
		elif feedback.alert_time<=0.0 and feedback.alert=="?":
			feedback.show_alert("!")
		if kind == "runner":
			if distance < 95.0:
				if not bool(target["flee_said"]):
					target["flee_said"] = true
					feedback.show_caption("Baleka!")
				motion = -to_avatar.normalized()*float(ROLES["runner"]["speed"])*delta
		elif melee:
			if float(target.cooldown) <= 0.0:
				if distance <= float(ROLES[kind].reach) and clear_lane:
					target.windup = MELEE_WINDUP
					target.aim = heading
				else:
					motion = to_avatar.normalized() * float(ROLES[kind].speed) * delta
		elif ranged:
			if distance > float(ROLES[kind].reach) or not clear_lane:
				motion = to_avatar.normalized() * float(ROLES[kind].speed) * delta
			elif float(target.cooldown) <= 0.0:
				target.aim = heading
				target.volley = 0
				target.windup = PISTOL_VOLLEY[0] if kind == "pistol" else RIFLE_VOLLEY[0]
		else:
			if distance>125.0:
				motion = to_avatar.normalized()*float(ROLES[target["kind"]]["speed"])*delta
			if float(target["cooldown"])<=0 and distance<float(ROLES[target["kind"]]["reach"]):
				attack_character(target,to_avatar)
	else:
		var t := elapsed*0.47+float(target["wander"])
		motion=Vector2(sin(t),cos(t*0.77))*delta*7.0
		heading = motion.angle()
	var step := Vector2.ZERO
	if not motion.is_zero_approx():
		step.x = motion.x if not street.blocked(body.position + Vector2(motion.x, 0), 8) else 0.0
		step.y = motion.y if not street.blocked(body.position + Vector2(step.x, motion.y), 8) else 0.0
		body.position += step
	body.animate(delta,step,heading,false,(melee or kind == "runner") and not step.is_zero_approx())
	if body.action_atlas != null:
		body.action_phase = -1.0
		if target.windup > 0.0:
			body.action_phase = .46 * (1.0 - float(target.windup) / MELEE_WINDUP)
		elif target.attack > 0.0:
			body.action_phase = 1.0 - .54 * float(target.attack) / MELEE_FOLLOW
		elif kind == "slingshot" and step.is_zero_approx() and target.alerted:
			body.action_phase = .0
		accessory.visible = body.action_phase < 0.0
	if float(target["reaction"])>0.0:
		body.modulate=Color(1.0,0.61,0.61)
	else:
		body.modulate=Color.WHITE
	if accessory is Sprite2D:
		position_held_prop(body, accessory, float(target["attack"]) > 0.0, float(target["attack"]))
	feedback.position=body.position

func position_held_prop(body: Actor, accessory: Sprite2D, gesturing: bool, attack_clock: float) -> void:
	var angle := body.travel if body.gait_moving else body.facing
	var motion := sin(body.gait_phase * TAU) * 1.6 if body.gait_moving else 0.0
	var gesture := sin(clampf(1.0 - attack_clock / 0.38, 0.0, 1.0) * PI) if gesturing else 0.0
	var pivot := Vector2(8.0 + gesture * 4.0, 5.0 + motion + gesture * 4.0)
	accessory.position = pivot.rotated(angle - PI / 2.0)
	# Rendered props point up in their source texture. Follow the same facing
	# as the body atlas while keeping the grip at the near hand.
	accessory.rotation = angle + PI / 2.0 + gesture * 0.55

func attack_character(target: Dictionary, to_avatar: Vector2) -> void:
	var kind: String = target["kind"]
	target["cooldown"] = 1.75
	target["attack"] = 0.38
	var direction := Vector2.from_angle(to_avatar.angle() + rng.randf_range(-0.24, 0.24))
	add_shot(target["body"].position + direction * 10.0, direction, false, kind, 510.0 if kind == "slingshot" else 230.0)

func npc_shot_direction(target: Dictionary, aim: float, follow_up: int = 0) -> Vector2:
	var movement := (2.0 if avatar.gait_running else 1.0) if avatar.gait_moving else 0.0
	var spread := LooterProfiles.shot_spread(target.get("archetype", "armed_looter"), movement, follow_up)
	return Vector2.from_angle(aim + rng.randf_range(-spread, spread))

func fire_volley(target: Dictionary) -> void:
	var body: Actor = target.body
	var burst_sequence := PISTOL_VOLLEY if target.kind == "pistol" else RIFLE_VOLLEY
	var follow_up: int = target.volley
	if target.volley + 1 < burst_sequence.size():
		target.volley += 1
		target.windup = burst_sequence[target.volley]
	else:
		target.cooldown = rng.randf_range(1.02, 1.35)
	var direction := npc_shot_direction(target, float(target.aim), follow_up)
	if target.kind == "rifle":
		add_shot(body.position + direction * 12.0, direction, false, "taxi_burst", 425.0, body)
	else:
		var end := stage_trace(body.position, body.position + direction * ACTION_REACH)
		var nearest := Geometry2D.get_closest_point_to_segment(avatar.position, body.position, end)
		if nearest.distance_to(avatar.position) < 12.0 and stage_trace(nearest, avatar.position) == avatar.position:
			hurt_player(direction)
	var weapon: WeaponVisual = target.attachment
	stage_decals.eject(weapon.burst(direction))
	audio.play_cue("cz75_shot" if target.kind == "pistol" else "akm_shot", -4.0)
	on_gunfire(body.position)

func step_shots(delta: float) -> void:
	for i in range(shots.size()-1,-1,-1):
		var s: Dictionary=shots[i]
		s["prior"]=s["point"]
		s["point"]+=s["vector"]*delta
		s["rotation"]+=delta*9.0
		s["life"]-=delta
		var p: Vector2=s["point"]
		var previous: Vector2=s["prior"]
		var stop := stage_trace(previous, p)
		var remove := float(s.life) <= 0.0
		if not remove:
			var player_shot: bool = s.friendly
			var avatar_contact := Geometry2D.get_closest_point_to_segment(avatar.position, previous, stop)
			var hit_avatar := not player_shot and player_hp > 0 and avatar_contact.distance_to(avatar.position) < 11.0
			var nearest := previous.distance_squared_to(avatar_contact) if hit_avatar else INF
			var target: Dictionary = {}
			if player_shot or s.kind == "taxi_burst":
				for enemy in actors:
					if enemy.down or enemy.escaped or enemy.body == s.source:
						continue
					var contact := Geometry2D.get_closest_point_to_segment(enemy.body.position, previous, stop)
					var distance := previous.distance_squared_to(contact)
					if contact.distance_to(enemy.body.position) < 12.0 and distance < nearest:
						nearest = distance
						target = enemy
			var heading := Vector2(s.vector).normalized()
			if not target.is_empty():
				hit_enemy(target, 1, heading, player_shot)
				if player_shot:
					shots_hit += 1
				remove = true
			elif hit_avatar:
				hurt_player(heading)
				remove = true
		if remove or stop != p:
			motes.append({"point":stop,"life":0.28})
			shots.remove_at(i)
	for i in range(motes.size()-1,-1,-1):
		motes[i]["life"]-=delta
		if float(motes[i]["life"])<=0:
			motes.remove_at(i)
func _physics_process(delta: float) -> void:
	pepper_time = maxf(0.0, pepper_time - delta)
	if player_hp > 0:
		var item := inventory.item_for_slot("Offhand")
		if item.is_empty():
			offhand_drawn = false
		avatar.accessory = item if offhand_drawn else ""
		avatar.accessory_main = not has_firearm()
		avatar.accessory_lit = offhand_drawn and item == "torch" and torch_lit and reload_clock <= 0.0
		held_visual.visible = has_firearm() and avatar.road_pose < 0.0
	if not street_suspended:
		for item in bystanders:
			if bool(item["escaped"]):
				continue
			var feedback: Node2D = item["feedback"]
			feedback.position = item["body"].position
			feedback.advance(delta)
			if bool(item["down"]):
				advance_collapse(item,delta)
				feedback.position=item["body"].position
			elif bool(item["panicked"]) and item.body.road_pose < 0.0:
				advance_escape(item,delta)
	if avatar != null and player_hp > 0:
		avatar.modulate = Color(1.0,0.55,0.55) if player_invincible>0.0 and (int(elapsed*14.0)%2)==0 else Color.WHITE
	if smoke_test:
		return
	elapsed+=delta
	accuracy.advance(delta, (2.0 if avatar.gait_running else 1.0) if avatar.gait_moving else 0.0)
	if player_hp > 0 and not inventory_open() and not sheet.open:
		var stamina_factor := .7 + float(profile.stats[RPG.ENDURANCE]) / 100.0
		var active: bool = avatar.gait_moving and avatar.gait_running
		var change := delta * (.045 * (1.0 + inventory.carried_burden()) / stamina_factor if active else -.08 * stamina_factor)
		exertion = clampf(exertion + change, 0.0, 1.0)
	cooldown=maxf(0.0,cooldown-delta)
	player_invincible=maxf(0.0,player_invincible-delta)
	shout_cooldown=maxf(0.0,shout_cooldown-delta)
	if player_hp <= 0:
		if avatar.defeat_elapsed < Actor.DEFEAT_DURATION:
			avatar.advance_defeat(delta)
			update_hud()
		if player_condition == PlayerCondition.DEAD and avatar.defeat_elapsed >= Actor.DEFEAT_DURATION:
			campaign_overlay.on_collapse_finished()
		shots.clear()
		queue_redraw()
		return
	if reload_clock>0:
		reload_clock=maxf(0.0,reload_clock-delta)
		if reload_clock <= 0.0:
			var next := inventory.load_weapon(slot, rounds[slot])
			if next >= 0:
				rounds[slot] = next
			held_visual.finish_service(rounds[slot])
			update_hud()
	if not street_suspended and not finished:
		for item in actors:
			update_character(item,delta)
		step_shots(delta)
	queue_redraw()

func _draw() -> void:
	for s in shots:
		var kind: String = s["kind"]
		if kind == "brick" or kind == "slingshot":
			var point: Vector2 = s["point"]
			var size := Vector2.ONE * (9.0 if kind == "brick" else 3.7)
			draw_set_transform(point, float(s.rotation))
			draw_texture_rect(Props.texture("brick" if kind == "brick" else "pebble"), Rect2(-size / 2.0, size), false)
			draw_set_transform(Vector2.ZERO)
		elif kind == "taxi_burst":
			draw_circle(s.point, 2.4, Color("#e5bc88"), true, -1, true)
	for target in actors:
		if not target.down and not target.escaped and target.kind in ["pistol", "rifle"] and float(target.windup) > 0.0:
			var top: Vector2 = target.body.position + Vector2(0, -19)
			draw_circle(top, 2.5, Color("#efb086"), true, -1, true)
	for pile in loot:
		if int(pile.get("house_floor", 0)) == active_house_floor:
			for entry in pile.items:
				if entry.item == "pistol":
					draw_texture_rect(CZ_DROP_ART, Rect2(Vector2(pile.point) + Vector2(8, 6), Vector2(22, 17)), false)
					break
	for spark in motes:
		var strength := float(spark["life"])/0.28
		draw_circle(spark["point"],3.0*(1.0-strength)+1.0,Color(0.96,0.77,0.52,strength*0.55),false,0.9,true)
	if player_hp > 0 and not inventory_open():
		var pile := nearby_loot()
		if not pile.is_empty():
			var p: Vector2 = pile.point + Vector2(-29, -32)
			draw_rect(Rect2(p, Vector2(58, 17)), Color("#1a161e"))
			draw_string(ThemeDB.fallback_font, p + Vector2(6, 12), "E · LOOT",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#ffdf9e"))

func run_test() -> void:
	for clip in ["saafiya_death.ogg","beretta_84fs_shot.ogg","cz75_shot.ogg","akm_reload.ogg","akm_shot.mp3","crowd_shout.ogg","shotgun_12ga_shot.ogg","shotgun_pump.ogg","beretta_reload.mp3","cz75_reload.ogg","male_looter_death_1.ogg","male_looter_death_2.ogg"]:
		assert(ResourceLoader.exists("res://assets/audio/" + clip), "Missing audio import: " + clip)
	assert(actors.size()==8)
	assert(actors[0]["body"].npc_down != null)
	assert(actors[0]["body"].npc_down_back != null)
	assert(player_hp==3)
	assert(bystanders.size() > 0)
	on_gunfire(avatar.position)
	assert(gunfire_events == 1)
	assert(bool(bystanders[0]["panicked"]))
	assert(bool(actors[0]["alerted"]))
	var first_startle: float = actors[0]["startle"]
	on_gunfire(avatar.position)
	assert(is_equal_approx(float(actors[0]["startle"]),first_startle))
	var escaping: Dictionary = bystanders[0]
	escaping["hesitation"] = 0.0
	escaping["body"].position = Vector2(12,184)
	escaping["escape_x"] = -ESCAPE_MARGIN
	advance_escape(escaping,1.0)
	assert(bool(escaping["escaped"]))
	assert(escaping["body"].position.x < 0.0)
	assert(escaped_count >= 1)
	# Even pedestrians placed inside an old car obstacle can exit its bounds.
	var obstructed: Dictionary = bystanders[6]
	var obstructed_body: Actor = obstructed["body"]
	assert(street.blocked(obstructed_body.position,5.0))
	start_bystander_escape(obstructed)
	obstructed["hesitation"]=0.0
	var starting_y: float=obstructed_body.position.y
	advance_escape(obstructed,0.2)
	assert(obstructed_body.position.y > starting_y)
	var foe: Dictionary=actors[0]
	hit_enemy(foe,1)
	assert(int(foe["hp"])==1)
	assert(foe["body"].reaction_phase == 0.0)
	hit_enemy(foe,1)
	assert(bool(foe["down"]))
	assert(defeated==1)
	assert(male_death_take==1)
	assert(stage_decals.records.any(func(record: Dictionary) -> bool: return record.kind == "pool"))
	assert(foe["feedback"].impact_marks.size()==2)
	assert(foe.has("fall_variant") and foe.has("fall_duration"))
	var downed: Actor = foe["body"]
	var fall_origin := downed.position
	assert(downed.npc_reactions != null and downed.down_phase == 0.0)
	for i in range(90):
		advance_collapse(foe,1.0/60.0)
	assert(downed.down_phase == 1.0 and downed.position == fall_origin)
	assert(downed.rotation == 0.0 and downed.scale == Vector2.ONE)
	assert(audio.stream_for("fire") == null)
	assert(audio.stream_for("beretta_84fs_shot") != null)
	var next_enemy: Dictionary = actors[1]
	var health_before := int(next_enemy["hp"])
	var center: Vector2 = next_enemy["body"].position
	resolve_player_action(center-Vector2(32,0),Vector2.RIGHT)
	assert(int(next_enemy["hp"])==health_before-1)
	var person_state: Dictionary = bystanders[1]
	var person_center: Vector2 = person_state["body"].position
	resolve_player_action(person_center-Vector2(32,0),Vector2.RIGHT)
	assert(bool(person_state["down"]))
	hurt_player()
	assert(player_hp==2)
	assert(not open_nearby_loot())
	equip(0)
	refill()
	set_phase(1)
	assert(actors.size()==12)
	assert(not unlocked[2])
	assert(inventory.bag.size()==5)
	assert(inventory.cash_rand==0)
	# An optional wallet is physical currency; it cannot refill ammunition.
	var reserve_before: Array=spares.duplicate()
	var wallet_owner: Dictionary=actors[4]
	for j in range(int(wallet_owner["max"])):
		hit_enemy(wallet_owner,1)
	assert(bool(wallet_owner["down"]))
	var previous_position: Vector2=avatar.position
	avatar.position=wallet_owner["body"].position+Vector2(12,8)
	assert(open_nearby_loot())
	assert(inventory.cash_rand == 0)
	inventory_ui.take_entry(1)
	assert(inventory.cash_rand==80)
	inventory_ui.take_entry(1)
	assert(inventory.cash_rand==80)
	assert(inventory_ui.contents.size() == 1)
	inventory_ui.take_entry(0)
	assert(inventory.bag.has("cudgel") and inventory_ui.contents.is_empty())
	inventory_ui.close_inventory()
	assert(not open_nearby_loot())
	assert(spares==reserve_before)
	var carrier: Dictionary = actors[1]
	hit_enemy(carrier, int(carrier.hp))
	avatar.position = carrier.body.position
	assert(open_nearby_loot() and inventory_ui.contents.size() == 3)
	assert(handle_inventory_shortcut(KEY_Q))
	assert(not inventory_open() and not unlocked[1] and inventory.cash_rand == 80)
	assert(open_nearby_loot() and handle_inventory_shortcut(KEY_E))
	assert(not inventory_open() and unlocked[1] and inventory.cash_rand == 115)
	assert(inventory.bag.count("pistol_mag") == 1 and spares[1] == 1)
	assert(inventory.stow("brick") and inventory.bag.size() == inventory.capacity())
	var second_carrier: Dictionary = actors[2]
	hit_enemy(second_carrier, int(second_carrier.hp))
	avatar.position = second_carrier.body.position
	assert(open_nearby_loot() and handle_inventory_shortcut(KEY_E))
	assert(not inventory_open() and inventory.bag.count("pistol_mag") == 1)
	assert(nearby_loot().items.size() == 2)
	avatar.position=previous_position
	add_shot(Vector2(400,300),Vector2.RIGHT,true,"spark",350.0)
	assert(shots.size()==1)
	ornate_hud.run_hud_smoke()
	print("Encounter smoke: actors, arcade damage, defeat, pickup, return wave and projectiles initialized.")
	get_tree().quit()
