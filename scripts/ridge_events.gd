extends Node2D

const Rescue := preload("res://scripts/stefan_rescue.gd")
const Dog := preload("res://scripts/ridge_dog.gd")
const Dialogue := preload("res://scripts/house_dialogue.gd")
const World := preload("res://scripts/upper_ridge_world.gd")
const Actor := preload("res://scripts/actor.gd")
const Model := preload("res://scripts/inventory_model.gd")
const Profile := preload("res://scripts/rpg_profile.gd")
const Portrait := preload("res://assets/ui/jacobs_house/looter.png")
const Daze := preload("res://scripts/house_dazed.gdshader")
const SPRAY_MAX := 48.0
const POLICE_BALANCE := preload("res://balance/ridge_police.tres")

var level: Node2D
var world: World
var hero: Actor
var battle: Node2D
var dialogue: Dialogue
var rescue: Rescue
var dogs: Array[Dog] = []
var tools: Array[Dictionary] = []
var pending: Dictionary = {}
var spray_line: Dictionary = {}
var spray_shade: ColorRect
var orange: ColorRect
var rng := RandomNumberGenerator.new()
var patrols: Array[Dictionary] = []
var tallied: Dictionary = {}
var police_balance := POLICE_BALANCE
var dispatch_rng := RandomNumberGenerator.new()
var response_used := false
var incident := Vector2.INF
var dispatch_remaining := 0.0
var response_car: Dictionary = {}
var scene_inspection := 0.0
var player_shot_point := Vector2.INF
var player_shot_remaining := 0.0

func _ready() -> void:
	z_index = 5
	rng.seed = 809
	dispatch_rng.randomize()
	dialogue = Dialogue.new()
	add_child(dialogue)
	rescue = Rescue.new()
	rescue.configure(self, hero, battle)
	add_child(rescue)
	for kind in ["crowbar","grinder","tool_battery"]:
		tools.append({"item":kind,"label":Model.ITEM_NAMES[kind]})
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	spray_shade = ColorRect.new()
	spray_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(spray_shade)
	spray_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var material := ShaderMaterial.new()
	material.shader = Daze
	spray_shade.material = material
	spray_shade.hide()
	orange = ColorRect.new()
	orange.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(orange)
	orange.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	orange.hide()
	var small_first := rng.randi_range(0,world.enclosures.size() - 1)
	var small_second := (small_first + rng.randi_range(1,world.enclosures.size() - 1)) % world.enclosures.size()
	var large_breeds: Array[int] = [Dog.Breed.GERMAN_SHEPHERD, Dog.Breed.ROTTWEILER, Dog.Breed.PITBULL,
		Dog.Breed.BOERBOEL, Dog.Breed.DOBERMAN]
	for i in range(world.enclosures.size()):
		var bounds := world.enclosures[i]
		var fence := bounds.end.y - 12.0 if i < World.LOTS.size() else bounds.position.y + 9.0
		var breed: int
		if i == small_first:
			breed = Dog.Breed.FOX_TERRIER
		elif i == small_second:
			breed = Dog.Breed.JACK_RUSSELL
		else:
			var pick := rng.randi_range(0, large_breeds.size() - 1)
			breed = large_breeds[pick]
			large_breeds.remove_at(pick)
		var spot := Vector2(bounds.position.x + 57.0 + i * 32.0, fence + (-29.0 if i < World.LOTS.size() else 27.0))
		add_dog(breed, spot, bounds, fence)
		if i == World.LOTS.size() + Rescue.LOT_INDEX:
			dogs[-1].deceased = true
			dogs[-1].queue_redraw()
	var sed := World.SILVER_CAR
	var thief := add_npc(sed.position + Vector2(-15,17), "grinder" if rng.randf() < .30 else "crowbar", 4, step_thief)
	thief.tool_swapped = false
	var support := add_npc(sed.end + Vector2(30,-5), "pistol", 9, step_support)
	support.cooldown = .22
	add_npc(sed.get_center() + Vector2(0,34), "sprayer", 7, step_sprayer)
	var officer := add_npc(Vector2(1408, 368), "pistol", 4, step_police)
	officer.street_police = true
	officer.archetype = "police"
	officer.escalated = false
	level.traffic.patrol_hit.connect(provoke_patrol)
	battle.npc_provoked.connect(provoke_officer)
	battle.police_downed.connect(request_police_response)
	battle.player_discharged.connect(record_player_discharge)
	battle.gunfire.connect(alert_dogs)

func add_dog(breed: int, point: Vector2, enclosure := Rect2(), fence := 0.0) -> void:
	var dog := Dog.new()
	dog.breed = breed
	dog.position = point
	dog.home = point
	dog.target = hero
	dog.barrier = world.blocked
	dog.enclosure = enclosure
	dog.fence_y = fence
	dog.working = not enclosure.has_area()
	dog.contact.connect(dog_contact)
	add_child(dog)
	dogs.append(dog)

func dog_contact(dog: Node2D) -> void:
	battle.hurt_player(dog.position.direction_to(hero.position),1,true)

func add_npc(point: Vector2, kind: String, look: int, step: Callable) -> Dictionary:
	battle.spawn_character(point,kind,look,true)
	var npc: Dictionary = battle.actors[-1]
	npc.street_step = step
	level.traffic.road_users.append(npc.body)
	return npc

func _process(delta: float) -> void:
	rescue.tick(delta)
	var strength := clampf(battle.pepper_time / 2.5,0.0,1.0)
	var dazed: ShaderMaterial = spray_shade.material
	dazed.set_shader_parameter("strength",strength * .80)
	spray_shade.visible = strength > .01
	orange.visible = spray_shade.visible
	orange.color = Color(.91,.29,.07,strength * .25)
	if not spray_line.is_empty():
		spray_line.time -= delta
		if spray_line.time <= 0.0:
			spray_line = {}
	step_police_response(delta)
	if level.jacobs.indoors() or rescue.indoors():
		queue_redraw()
		return
	for dog in dogs:
		dog.advance(delta)
	for car in patrols:
		if car.get("rear_open",false) or car.patrol != "k9":
			continue
		car.release -= delta
		if car.release <= 0.0:
			car.rear_open = true
			var rear: Vector2 = car.pos + Vector2(46, 57)
			add_dog(rng.randi_range(0,1),rear)
	if not pending.is_empty():
		step_breach(delta)
	queue_redraw()

func step_breach(delta: float) -> void:
	var panel: Dictionary = pending.panel
	if battle.player_hp <= 0 or hero.position.distance_to(panel.at) > 37.0:
		pending = {}
		level.jacobs.notify("Entry interrupted.")
		return
	pending.remaining -= delta
	pending.sound -= delta
	if pending.grinder and pending.sound <= 0.0:
		pending.sound = .30
		battle.audio.play_cue("grinder_game", 2.0)
		noise_at(panel.at)
	if pending.remaining <= 0.0:
		if pending.grinder:
			battle.inventory.tool_charge -= 1
		panel.locked = false
		panel.open = true
		pending = {}
		world.queue_redraw()
		battle.profile.award(8)
		level.jacobs.notify("%s opened." % str(panel.kind).capitalize())

func noise_at(point: Vector2) -> void:
	for car in level.traffic.cars:
		if car.has("patrol") and Vector2(car.pos).distance_to(point) < 240.0:
			car.investigate = 2.0
	alert_dogs(point)
	for npc in battle.actors:
		if npc.down or npc.body.position.distance_to(point) > 245.0:
			continue
		npc.feedback.show_alert("?")
		npc.alerted = true
		if npc.get("street_police",false) and not npc.get("escalated",false):
			npc.suspicious = true

func alert_dogs(point: Vector2) -> void:
	for dog in dogs:
		if dog.position.distance_to(point) < 260.0:
			dog.alert(point)

func interact(prefer_grinder: bool) -> bool:
	if rescue.interact():
		return true
	if hero.position.distance_to(World.TOOL_BOX) <= 25.0 and not tools.is_empty():
		battle.inventory_ui.show_loot(tools,take_tool,"ROADSIDE TOOLBOX")
		return true
	if prefer_grinder and hero.position.distance_to(World.TRUNK_POINT) <= 40.0 and "tool_battery" in battle.inventory.bag:
		battle.inventory.tool_charge = 3
		level.jacobs.notify("20V pack recharged at the Mustang.")
		return true
	var panel := world.closest_access(hero.position)
	if not panel.is_empty():
		obtain_access(panel, prefer_grinder)
		return true
	var actor := nearby_speaker()
	if not actor.is_empty():
		talk(actor)
		return true
	return false

func take_tool(entry: Dictionary) -> String:
	if not battle.inventory.stow(entry.item):
		return ""
	tools.erase(entry)
	return "bag"

func obtain_access(panel: Dictionary, prefer_grinder: bool) -> void:
	if panel.kind == "gate" and panel.get("lot", Vector2.ZERO) == World.SOUTH_LOTS[Rescue.LOT_INDEX] and not rescue.access_granted:
		level.jacobs.notify("The resident must grant access first.")
		return
	if not pending.is_empty():
		return
	if not panel.locked:
		if panel.kind == "gate" and panel.open and panel.rect.grow(8.0).has_point(hero.position):
			level.jacobs.notify("Step clear of the gate first.")
			return
		panel.open = not panel.open
		world.queue_redraw()
		return
	if panel.get("jacobs", false):
		panel.locked = false
		panel.open = true
		world.queue_redraw()
		level.jacobs.notify("You call through the gate. Jacobs lets you in.")
		return
	var bag: Array[String] = battle.inventory.bag
	var pry: bool = ("crowbar" in bag or battle.inventory.item_for_slot("Offhand") == "crowbar") and not panel.reinforced
	var cut: bool = "grinder" in bag and "tool_battery" in bag and battle.inventory.tool_charge > 0
	if not pry and not cut:
		level.jacobs.notify("The lock needs a charged grinder." if panel.reinforced else "Locked. Find a crowbar or charged grinder.")
		return
	var grinding := cut and (prefer_grinder or not pry)
	pending = {"panel":panel, "grinder":grinding, "remaining":1.0 if grinding else 2.2, "sound":0.0}
	level.jacobs.notify("Cutting the lock…" if grinding else "Working the lock with the crowbar…")

func nearby_speaker() -> Dictionary:
	var targets: Array = battle.actors.duplicate()
	targets.append_array(battle.bystanders)
	var chosen: Dictionary = {}
	var reach := 40.0
	for npc in targets:
		var gap: float = hero.position.distance_to(npc.body.position)
		if gap < reach and not npc.down and not npc.escaped and not npc.get("escalated",false) \
				and battle.stage_trace(hero.position,npc.body.position) == npc.body.position:
			chosen = npc
			reach = gap
	return chosen

func talk(npc: Dictionary) -> void:
	var police: bool = npc.get("street_police", false)
	var civilian: bool = not npc.has("kind")
	var role := "Officer" if police else ("Resident" if civilian else "Looter")
	var line := "What are you doing here?" if police else ("Can you help me get away from here?" if civilian else "Keep walking. This doesn’t concern you.")
	var replies: Array[Dictionary] = []
	for i in range(4):
		replies.append({"label":Profile.CHECKS[i], "action":negotiate.bind(npc,i)})
	dialogue.show_dialogue(role,Portrait,[{"text":line,"replies":replies}])

func negotiate(npc: Dictionary, option: int) -> void:
	dialogue.close()
	var police: bool = npc.get("street_police",false)
	var civilian: bool = not npc.has("kind")
	var resolve := (4 if police else (2 if civilian else 3)) + int(npc.get("suspicious",false))
	var pressure_bonus := int(option == 1 and npc.get("alerted",false))
	var modifier := int(option == 0 and battle.has_firearm()) + pressure_bonus
	var score: int = battle.profile.score(option) + modifier
	var prompt: String = Profile.CHECKS[option]
	if score < resolve:
		npc.feedback.show_alert("?")
		npc.feedback.show_caption("I don’t believe you.",2.2)
		if option == 3:
			npc.suspicious = true
		if option == 0 and not civilian:
			if police:
				provoke_officer(npc)
			else:
				npc.alerted = true
				npc.stood_down = false
		level.jacobs.notify("%s failed  ·  %d / %d" % [prompt,score,resolve])
		return
	if not tallied.has(npc.body.get_instance_id()):
		tallied[npc.body.get_instance_id()] = true
		battle.profile.record_check(option)
	if not civilian:
		npc.stood_down = true
		npc.windup = 0.0
	else:
		npc.hesitation = 0.0
		npc.panicked = false
		npc.body.set_meta("panic_run",false)
	if option == 3:
		for panel in world.access_points:
			if panel.kind == "gate" and not panel.get("jacobs",false) and panel.at.distance_to(npc.body.position) < 112.0:
				panel.locked = false
				panel.open = true
				world.queue_redraw()
				break
	npc.feedback.show_caption("All right. Go ahead.",2.2)
	level.jacobs.notify("%s passed  ·  %d / %d" % [prompt,score,resolve])

func objective() -> String:
	var rescue_hint := rescue.objective()
	if not rescue_hint.is_empty():
		return rescue_hint
	if not pending.is_empty():
		return "Stay close while opening the %s." % pending.panel.kind
	if hero.position.distance_to(World.TOOL_BOX) <= 28.0 and not tools.is_empty():
		return "E  ·  Search the roadside toolbox"
	var panel := world.closest_access(hero.position)
	if not panel.is_empty():
		if panel.locked:
			return "E  ·  Check locked %s  /  Shift+E grinder" % panel.kind
		return "E  ·  %s %s" % ["Close" if panel.open else "Open", panel.kind]
	return "E  ·  Speak" if not nearby_speaker().is_empty() else ""

func move_actor(actor: Actor, goal: Vector2, speed: float, delta: float, look := Vector2.INF) -> void:
	var was := actor.position
	var step := was.move_toward(goal,speed * delta)
	if not world.blocked(Vector2(step.x,was.y),5.0): actor.position.x = step.x
	if not world.blocked(Vector2(actor.position.x,step.y),5.0): actor.position.y = step.y
	var facing := actor.position.angle_to_point(look if look.is_finite() else hero.position)
	actor.animate(delta,actor.position-was,facing,false,speed > 82.0)

func visible_from(npc: Dictionary, radius: float) -> bool:
	var point: Vector2 = npc.body.position
	return point.distance_to(hero.position) <= radius and battle.stage_trace(point,hero.position) == hero.position

func step_thief(npc: Dictionary, delta: float) -> void:
	var body: Actor = npc.body
	if npc.get("stood_down", false):
		body.animate(delta,Vector2.ZERO,body.facing)
		return
	if visible_from(npc, 118.0):
		npc.alerted = true
	if npc.alerted:
		move_actor(body,hero.position,104.0,delta)
		npc.cooldown = maxf(0.0,float(npc.cooldown)-delta)
		if body.position.distance_to(hero.position) <= 24.0 and npc.cooldown <= 0.0 and visible_from(npc,26.0):
			battle.hurt_player(body.position.direction_to(hero.position),1,true)
			npc.cooldown = 1.25
	else:
		npc.attack += delta
		body.action_phase = fmod(float(npc.attack),1.2) / 1.2
		body.animate(delta,Vector2.ZERO,Vector2.RIGHT.angle())
		if npc.kind == "grinder" and fmod(float(npc.attack),1.2) < delta:
			noise_at(body.position)
	battle.position_held_prop(body,npc.attachment,npc.alerted,0.17)

func step_support(npc: Dictionary, delta: float) -> void:
	if not npc.get("stood_down", false) and visible_from(npc, 300.0):
		if not npc.alerted:
			npc.alerted = true
			npc.feedback.show_alert("!")
		fire_arcade(npc,delta,.63,"cz75_shot",false)
	else:
		npc.body.animate(delta,Vector2.ZERO,npc.body.position.angle_to_point(hero.position))

func step_sprayer(npc: Dictionary, delta: float) -> void:
	var body: Actor = npc.body
	if npc.get("stood_down", false):
		body.animate(delta,Vector2.ZERO,body.facing)
		return
	npc.cooldown = maxf(0.0,float(npc.cooldown)-delta)
	if visible_from(npc,SPRAY_MAX) and npc.cooldown <= 0.0:
		var heading := body.position.direction_to(hero.position)
		spray_line = {"from":body.position + heading * 7.0,"to":body.position + heading * minf(SPRAY_MAX,body.position.distance_to(hero.position)),"time":.27}
		battle.pepper_time = maxf(1.4,2.6 - (battle.profile.attributes[3]-3)*.13)
		npc.cooldown = 3.1
		return
	var center := World.SILVER_CAR.get_center()
	if hero.position.distance_to(center) > 220.0:
		return
	var relative := hero.position - center
	var opposite := center + Vector2(clampf(-relative.x * .38,-40,40), 34.0 if relative.y < 0 else -36.0)
	if battle.stage_trace(body.position,opposite) != opposite:
		var side := -1.0 if body.position.x < center.x else 1.0
		if absf(body.position.x-center.x) < 65.0:
			opposite = Vector2(center.x+side*66.0,body.position.y)
		else:
			opposite.x = body.position.x
	move_actor(body,opposite,29.0,delta)
	battle.position_held_prop(body,npc.attachment,false,0)

func request_police_response(officer: Dictionary) -> void:
	if response_used or officer.get("response_officer", false) or officer.get("dispatch_checked", false):
		return
	officer.dispatch_checked = true
	if police_balance.backup_chance < 1.0 and dispatch_rng.randf() >= police_balance.backup_chance:
		return
	response_used = true
	incident = officer.body.position
	dispatch_remaining = police_balance.dispatch_delay

func record_player_discharge() -> void:
	player_shot_point = hero.position
	player_shot_remaining = 0.55
	if not response_car.is_empty() and response_car.has("response_stop"):
		check_response_sight(response_car)

func step_police_response(delta: float) -> void:
	player_shot_remaining = maxf(0.0, player_shot_remaining - delta)
	if incident.is_finite():
		dispatch_remaining = maxf(0.0, dispatch_remaining - delta)
		if dispatch_remaining == 0.0:
			response_car = level.traffic.spawn_police_response(incident)
			if not response_car.is_empty():
				incident = Vector2.INF
	if response_car.is_empty() or not response_car.has("response_stop"):
		return
	if check_response_sight(response_car):
		return
	var stop_x: float = response_car.response_stop
	var reached_scene := is_equal_approx(float(response_car.pos.x), stop_x)
	# A damaged response vehicle inspects from where it stopped.
	if reached_scene or level.traffic.is_disabled(response_car):
		scene_inspection += delta
		if scene_inspection >= police_balance.inspection_seconds:
			response_car.erase("response_stop")

func check_response_sight(car: Dictionary, hit := false) -> bool:
	if level.jacobs.indoors() or battle.player_hp <= 0:
		return false
	var observer: Vector2 = level.traffic.line_of_sight_origin(car, hero.position)
	var visible: bool = observer.distance_to(hero.position) <= police_balance.sight_distance \
		and battle.stage_trace(observer, hero.position) == hero.position
	if not visible:
		return false
	var fired_here := player_shot_remaining > 0.0 and hero.position.distance_to(player_shot_point) < 24.0
	if hit or fired_here:
		provoke_patrol(car, true)
		return true
	var near_scene := absf(float(car.pos.x) - float(car.response_stop)) < 64.0
	if near_scene and (battle.has_firearm() or not pending.is_empty()):
		car.investigate = 1.0
	return false

func provoke_patrol(car: Dictionary, identified := false) -> void:
	if car.get("deploying",false):
		return
	var reacting_to_response: bool = car.get("response", false)
	if reacting_to_response and not identified:
		check_response_sight(car, true)
		return
	car.erase("response_stop")
	car.deploying = true
	car.release = .60
	patrols.append(car)
	var center: Vector2 = car.pos + Vector2(54,21)
	var shell := Rect2(car.pos, Vector2(108,43)).grow(2.0)
	for actor in level.traffic.road_users:
		if not actor.visible or actor.down_phase >= 0.0 or actor.road_pose >= 0.0 or not shell.has_point(actor.position):
			continue
		var side := -1.0 if actor.position.y < center.y else 1.0
		var beside := Vector2(actor.position.x, center.y + side * 37.0)
		if not world.fixed_blocked(beside, 6.0):
			actor.position = beside
	for i in range(1 if reacting_to_response else 2):
		var side := 1.0 if (i == 1 or (reacting_to_response and hero.position.y > center.y)) else -1.0
		var gap := Vector2(13-27*i,38.0 * side)
		var position_at := center + gap
		if world.fixed_blocked(position_at, 6.0):
			position_at = center + Vector2(70 if i == 0 else -70, gap.y * .4)
		var officer := add_npc(position_at,"pistol",[4,9][i],step_police)
		officer.street_police = true
		officer.archetype = "police"
		officer.escalated = true
		if reacting_to_response:
			officer.response_officer = true
			officer.last_seen = hero.position
			officer.contact_remaining = police_balance.lost_contact_seconds
		officer.shotgun = i == 1
		officer.loot_item = "" if i == 1 else "pistol"
		if i == 1:
			officer.attachment.choose_catalog(3)
		provoke_officer(officer)

func provoke_officer(officer: Dictionary) -> void:
	if officer.down:
		return
	if officer.get("response_officer", false) and visible_from(officer, police_balance.sight_distance):
		officer.last_seen = hero.position
		officer.contact_remaining = police_balance.lost_contact_seconds
	officer.escalated = true
	officer.stood_down = false
	officer.feedback.show_alert("!")

func step_police(officer: Dictionary, delta: float) -> void:
	var actor: Actor = officer.body
	if not officer.get("escalated",false):
		actor.animate(delta,Vector2.ZERO,actor.position.angle_to_point(hero.position))
		return
	if officer.get("response_officer", false):
		step_response_officer(officer, delta)
		return
	var shotgun: bool = officer.get("shotgun",false)
	if visible_from(officer,270.0 if shotgun else 370.0):
		fire_arcade(officer,delta,.66 if shotgun else .39,"shotgun_12ga_shot" if shotgun else "cz75_shot",shotgun)
	else:
		move_actor(actor,hero.position,83.0,delta)

func step_response_officer(officer: Dictionary, delta: float) -> void:
	var actor: Actor = officer.body
	var contact: float = officer.contact_remaining
	var seen := visible_from(officer, police_balance.sight_distance)
	var firing := player_shot_remaining > 0.0 and hero.position.distance_to(player_shot_point) < 24.0
	if seen and (contact > 0.0 or firing):
		officer.last_seen = hero.position
		officer.contact_remaining = police_balance.lost_contact_seconds
		fire_arcade(officer, delta, .66, "cz75_shot", false)
	elif contact > 0.0:
		officer.contact_remaining = maxf(0.0, contact - delta)
		move_actor(actor, officer.last_seen, 83.0, delta, officer.last_seen)
	else:
		actor.animate(delta, Vector2.ZERO, actor.facing)

func fire_arcade(npc: Dictionary, delta: float, interval: float, cue: String, wide: bool) -> void:
	var body: Actor = npc.body
	var heading := body.position.direction_to(hero.position)
	body.animate(delta,Vector2.ZERO,heading.angle())
	npc.cooldown = maxf(0.0,float(npc.cooldown)-delta)
	if npc.cooldown > 0.0 or battle.player_hp <= 0:
		return
	npc.cooldown = interval
	heading = battle.npc_shot_direction(npc, heading.angle())
	for angle in ([-.085,0.0,.085] if wide else [0.0]):
		battle.add_shot(body.position+heading*12,heading.rotated(angle),false,"street_burst",960.0,body)
	battle.stage_decals.eject(npc.attachment.burst(heading))
	battle.audio.play_cue(cue,-4.0)

func _draw() -> void:
	if not spray_line.is_empty():
		draw_line(spray_line.from,spray_line.to,Color("#ff923e"),2.6,true)
	if not pending.is_empty() and pending.grinder:
		var at: Vector2 = pending.panel.at
		for i in range(5):
			var ray := Vector2.from_angle(i * 1.14 + pending.remaining * 9.0)
			draw_line(at+ray * 2,at+ray * 11,Color("#fdd18b"),1.2,true)
