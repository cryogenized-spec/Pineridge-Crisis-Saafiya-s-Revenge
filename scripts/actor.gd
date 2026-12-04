extends Node2D

const Art = preload("res://scripts/sprite_kit_art.gd")
# Switch the complete playable character, including encounter and house gestures.
const USE_PAINTED_SAAFIYA := true
const HERO_SPRITES := "res://assets/characters/saafiya_painted_alt/" if USE_PAINTED_SAAFIYA else "res://assets/characters/sprite_kit/"
const PRERENDER_IDLE_SHEET := preload("res://art_prototypes/saafiya/blender_eight_way/saafiya-turn-eight.png")
const HERO_LOWER_WALK := preload(HERO_SPRITES + "saafiya_walk_lower.png")
const HERO_LOWER_RUN := preload(HERO_SPRITES + "saafiya_run_lower.png")
const HERO_LOWER_IDLE := preload(HERO_SPRITES + "saafiya_idle_lower.png")
const HERO_UPPER := preload(HERO_SPRITES + "saafiya_upper_poses.png")
const HERO_DEFEAT := preload(HERO_SPRITES + "saafiya_defeat.png")
const CROUCH_IDLE := preload(HERO_SPRITES + "saafiya_crouch_idle.png")
const CROUCH_WALK := preload(HERO_SPRITES + "saafiya_crouch_walk.png")
const CROUCH_UPPER := preload(HERO_SPRITES + "saafiya_crouch_upper.png")
const LEFT_PISTOL := preload(HERO_SPRITES + "saafiya_left_pistol_standing.png")
const LEFT_PISTOL_CROUCH := preload(HERO_SPRITES + "saafiya_left_pistol_crouch.png")
const RIGHT_OFFHAND := preload(HERO_SPRITES + "saafiya_right_offhand_standing.png")
const RIGHT_OFFHAND_CROUCH := preload(HERO_SPRITES + "saafiya_right_offhand_crouch.png")
const BOWIE_HELD := preload("res://assets/characters/sprite_kit/saafiya_bowie_held.png")
const KNIFE_ICON := preload("res://assets/ui/icons/fairbairn_sykes.png")
const CROWBAR_ICON := preload("res://assets/ui/inventory/crowbar.png")
const TORCH_ICON := preload("res://assets/ui/inventory/torch.png")
const DEFEAT_TILE := 192
const DEFEAT_DURATION := 1.05
const TILE := 128
const COUNT := 16
const WALK_DISTANCE := 91.0 * 1.12
const RUN_DISTANCE := 148.0 * 0.64
const DISPLAY_SIZE := 42.0
const REACTION_TILE := 176
const REACTION_COLUMNS := 5
const REACTION_FRAMES := 10
const COLLAPSE_NAMES := ["FORWARD", "BACKWARD", "LEFT", "RIGHT", "KNEELING", "SEATED"]
const COLLAPSE_TIMES := [0.80, 0.91, 0.76, 0.82, 1.04, 1.16]
const STUMBLE := 6
var gait_phase := 0.0
var gait_running := false
var gait_moving := false
const Wardrobe = preload("res://scripts/crowd_wardrobe.gd")
var wardrobe_index := -1
var npc_idle: Texture2D
var npc_walk: Texture2D
var npc_run: Texture2D
var npc_down: Texture2D
var npc_down_back: Texture2D
var npc_down_side: Texture2D
var npc_reactions: Texture2D
var action_atlas: Texture2D
var action_phase := -1.0
var gesture_time := 0.0
var gesture_duration := 0.0
var gesture_heading := 0.0
var collapse_style := 0
var down_phase := -1.0
var collapse_facing := 0.0
var entry_atlas: Texture2D
var entry_frame := 0
var entry_reaction := -1
var entry_reaction_weight := 0.0
var reaction_phase := -1.0
var reaction_duration := 0.28
var cosmetic_accessory: Texture2D
var show_accessory := false
var hero := false
# Optional prototype only: static true-3D eight-direction idle frames.
# Animated, crouched and equipped poses continue to use the approved painted atlases.
var prerender_idle := false
var defeat_elapsed := -1.0
var defeat_heading := 0.0
var gear_row := 0
var gear_frame := 0
var gear_heading := 0.0
var road_pose := -1.0
var accessory := ""
var accessory_main := false
var gesture_holds_pistol := false
var accessory_lit := false
var facing := 0.0
var travel := 0.0
var stride := 0.0
var motion := 0.0
var crouched := false
var jacket := Color("#55516a")
var skin := Color("#b68062")
var hair := Color("#392b34")

func _ready() -> void:
	if not hero and wardrobe_index >= 0:
		var look := clampi(wardrobe_index, 0, 14)
		var prefix := "res://assets/characters/crowd/npc_%02d_" % look
		npc_idle = load_npc_texture(prefix + "idle.png", Vector2(128,128))
		npc_walk = load_npc_texture(prefix + "walk.png", Vector2(512,256))
		npc_run = load_npc_texture(prefix + "run.png", Vector2(512,256))
		npc_down = load_npc_texture(prefix + "down.png", Vector2(512,256))
		npc_down_back = load_npc_texture(prefix + "down_back.png", Vector2(512,256))
		npc_down_side = load_npc_texture(prefix + "down_side.png", Vector2(512,256))
		npc_reactions = load_npc_texture(
			"res://assets/characters/reactions/npc_%02d.png" % look,
			Vector2(REACTION_TILE * REACTION_COLUMNS, REACTION_TILE * 2 * (STUMBLE + 1))
		)
		cosmetic_accessory = load_npc_texture("res://assets/characters/accessories/backpack.png", Vector2(128,128))
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if hero:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		material = preload("res://assets/ui/inventory/green_screen.tres")

func start_defeat() -> void:
	gesture_time = 0.0
	defeat_elapsed = 0.0
	defeat_heading = gear_heading
	queue_redraw()

func advance_defeat(delta: float) -> void:
	defeat_elapsed = minf(DEFEAT_DURATION, defeat_elapsed + delta)
	queue_redraw()

func set_gear_pose(row: int, frame: int, heading: float) -> void:
	gear_row = row
	gear_frame = frame
	gear_heading = heading
	if hero:
		queue_redraw()

func play_gesture(art: Texture2D, duration: float, heading: float, hold_pistol := false) -> void:
	gesture_holds_pistol = hold_pistol
	action_atlas = art
	gesture_time = duration
	gesture_duration = duration
	gesture_heading = heading
	queue_redraw()

func draw_hero() -> void:
	if gesture_time > 0.0:
		draw_action(1.0 - gesture_time / gesture_duration, gesture_heading)
		return
	var blend := smoothstep(0.0, 0.12, defeat_elapsed)
	if blend < 1.0:
		draw_hero_standing(1.0 - blend)
	if blend > 0.0:
		var frame := mini(COUNT - 1, floori(defeat_elapsed * COUNT / DEFEAT_DURATION))
		var tile := float(DEFEAT_TILE)
		var cell := Rect2((frame % 4) * tile, floori(frame / 4.0) * tile, tile, tile)
		draw_gait_layer(HERO_DEFEAT, cell, defeat_heading, Vector2.ONE * (DISPLAY_SIZE * tile / TILE), blend)

func draw_hero_standing(opacity: float) -> void:
	if can_show_prerender_idle():
		draw_prerender_idle(opacity)
		return
	var size := Vector2.ONE * DISPLAY_SIZE
	var lower := HERO_LOWER_IDLE
	if gait_moving:
		lower = HERO_LOWER_RUN if gait_running else HERO_LOWER_WALK
	if crouched:
		lower = CROUCH_WALK if gait_moving else CROUCH_IDLE
	draw_gait_layer(lower, gait_cell(sprite_frame()), travel if gait_moving else gear_heading, size, opacity)
	var upper := Rect2(gear_frame * Art.CELL, gear_row * Art.CELL, Art.CELL, Art.CELL)
	var sidearm := Art.LEFT_SIDEARMS.find(gear_row)
	var pistol := sidearm >= 0
	if accessory_main or (pistol and not accessory.is_empty() and gear_frame < 2):
		var row := 2 if accessory_main else (3 if sidearm == 2 else sidearm)
		var column := int(accessory.is_empty()) if accessory_main else gear_frame
		var cell := Rect2(column * Art.CELL, row * Art.CELL, Art.CELL, Art.CELL)
		draw_gait_layer(RIGHT_OFFHAND_CROUCH if crouched else RIGHT_OFFHAND, cell, gear_heading, size, opacity)
		if not accessory.is_empty():
			draw_accessory(opacity)
		return
	var pose := CROUCH_UPPER if crouched else HERO_UPPER
	if pistol:
		upper.position.y = sidearm * Art.CELL
		pose = LEFT_PISTOL_CROUCH if crouched else LEFT_PISTOL
	draw_gait_layer(pose, upper, gear_heading, size, opacity)

# The original atlas contains separate camera renders: never rotate/mirror one cell
# to fake a bearing. South/front is index 0, then SW, W, NW, N, NE, E, SE.
func prerender_bearing(angle: float) -> int:
	return posmod(roundi((angle - PI * 0.5) / (PI * 0.25)), 8)

func can_show_prerender_idle() -> bool:
	return hero and prerender_idle and not gait_moving and not crouched \
		and not accessory_main and accessory.is_empty() and gear_row == 0 \
		and gear_frame == 0 and PRERENDER_IDLE_SHEET.get_size() == Vector2(512, 256)

func draw_prerender_idle(opacity: float) -> void:
	var bearing := prerender_bearing(gear_heading)
	var cell := Rect2((bearing % 4) * TILE, (bearing / 4) * TILE, TILE, TILE)
	draw_texture_rect_region(PRERENDER_IDLE_SHEET,
		Rect2(-Vector2.ONE * DISPLAY_SIZE * 0.5, Vector2.ONE * DISPLAY_SIZE),
		cell, Color(1, 1, 1, opacity), false, true)

func draw_accessory(opacity: float) -> void:
	var prop := BOWIE_HELD
	if accessory == "knife":
		prop = KNIFE_ICON
	elif accessory == "torch":
		prop = TORCH_ICON
	elif accessory == "crowbar":
		prop = CROWBAR_ICON
	var hand := Vector2(5, 6.45) if accessory_main else Vector2(5.75, 3.65)
	if crouched:
		hand.y += 1.67
	var mount := hand.rotated(gear_heading - PI / 2.0)
	draw_set_transform(mount, gear_heading - PI / 2.0)
	var area := Rect2(-5, -5, 10, 10)
	if accessory == "stiletto":
		# The projected grip lies just above center in the rendered prop cell.
		area = Rect2(-7, -4.6, 14, 14)
	draw_texture_rect(prop, area, false, Color(1, 1, 1, opacity))
	draw_set_transform(Vector2.ZERO)

func draw_action(progress: float, heading: float) -> void:
	var frame := clampi(roundi(progress * 11.0), 0, 11)
	var tile := float(REACTION_TILE)
	draw_gait_layer(action_atlas, Rect2((frame % 4) * tile, floori(frame / 4.0) * tile, tile, tile),
		heading, Vector2.ONE * DISPLAY_SIZE * tile / TILE)

func load_npc_texture(path: String, expected_size: Vector2) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var atlas := ResourceLoader.load(path) as Texture2D
	if atlas == null or atlas.get_size() != expected_size:
		push_warning("Invalid crowd asset: " + path)
		return null
	return atlas

func has_npc_atlases() -> bool:
	return npc_idle != null and npc_walk != null and npc_run != null

func sprite_frame() -> int:
	return int(floor(gait_phase * COUNT)) % COUNT if gait_moving else 0

func has_hero_atlases() -> bool:
	return hero and HERO_LOWER_IDLE.get_size() == Vector2(TILE, TILE) \
		and HERO_LOWER_WALK.get_size() == Vector2.ONE * TILE * 4 \
		and HERO_LOWER_RUN.get_size() == Vector2.ONE * TILE * 4 \
		and HERO_UPPER.get_size() == Vector2(Art.POSE_COLUMNS, Art.CATALOGUE.size()) * TILE \
		and HERO_DEFEAT.get_size() == Vector2.ONE * DEFEAT_TILE * 4

func draw_gait_layer(atlas: Texture2D, source: Rect2, angle: float, size: Vector2, opacity: float = 1.0) -> void:
	draw_set_transform(Vector2.ZERO, angle - PI / 2.0)
	draw_texture_rect_region(atlas, Rect2(-size / 2.0, size), source, Color(1, 1, 1, opacity), false, true)
	draw_set_transform(Vector2.ZERO)

func npc_gait_frame() -> int:
	return floori(gait_phase * 8.0) % 8 if gait_moving else 0

func npc_gait_atlas() -> Texture2D:
	return (npc_run if gait_running else npc_walk) if gait_moving else npc_idle

func gait_cell(frame: int) -> Rect2:
	return Rect2((frame % 4) * TILE, floori(float(frame) / 4.0) * TILE, TILE, TILE)

func reaction_frame(phase: float) -> int:
	return clampi(floori(phase * REACTION_FRAMES), 0, REACTION_FRAMES - 1)

func reaction_cell(style: int, frame: int) -> Rect2:
	return Rect2((frame % REACTION_COLUMNS) * REACTION_TILE,
		(style * 2 + floori(float(frame) / float(REACTION_COLUMNS))) * REACTION_TILE, REACTION_TILE, REACTION_TILE)

func reaction_opacity() -> float:
	if reaction_phase < 0.0:
		return 0.0
	return smoothstep(0.0, 0.24, reaction_phase) * (1.0 - smoothstep(0.67, 1.0, reaction_phase))

func start_reaction(duration: float) -> void:
	if npc_reactions != null and down_phase < 0.0:
		reaction_phase = 0.0
		reaction_duration = duration

func start_collapse(style: int) -> void:
	collapse_style = posmod(style, COLLAPSE_NAMES.size())
	collapse_facing = travel if gait_moving else facing
	entry_atlas = npc_gait_atlas()
	entry_frame = npc_gait_frame()
	entry_reaction = reaction_frame(reaction_phase) if reaction_phase >= 0.0 else -1
	entry_reaction_weight = reaction_opacity()
	reaction_phase = -1.0
	down_phase = 0.0
	queue_redraw()

func set_down_progress(value: float) -> void:
	var next := clampf(value, 0.0, 1.0) if value >= 0.0 else -1.0
	if not is_equal_approx(down_phase, next):
		down_phase = next
		queue_redraw()

func draw_reaction(style: int, frame: int, angle: float, opacity: float = 1.0) -> void:
	var sprite_size := DISPLAY_SIZE * float(REACTION_TILE) / float(TILE)
	draw_gait_layer(npc_reactions, reaction_cell(style, frame), angle, Vector2.ONE * sprite_size, opacity)

func draw_collapse() -> bool:
	if npc_reactions != null:
		var blend := smoothstep(0.0, 0.18, down_phase)
		if blend < 1.0:
			var remaining := 1.0 - blend
			if entry_atlas != null and entry_reaction_weight < 1.0:
				draw_gait_layer(entry_atlas, gait_cell(entry_frame), collapse_facing,
					Vector2.ONE * DISPLAY_SIZE, remaining * (1.0 - entry_reaction_weight))
			if entry_reaction_weight > 0.0:
				draw_reaction(STUMBLE, entry_reaction, collapse_facing, remaining * entry_reaction_weight)
		if blend > 0.0:
			draw_reaction(collapse_style, reaction_frame(down_phase), collapse_facing, blend)
		return true
	var legacy := npc_down
	if collapse_style == 1 or collapse_style == 5:
		legacy = npc_down_back if npc_down_back != null else legacy
	elif collapse_style == 2 or collapse_style == 3:
		legacy = npc_down_side if npc_down_side != null else legacy
	if legacy != null:
		draw_gait_layer(legacy, gait_cell(mini(7, floori(down_phase * 8.0))), collapse_facing, Vector2.ONE * DISPLAY_SIZE)
		return true
	return false

func animate(delta: float, displacement: Vector2, aim_angle: float, low: bool = false, running: bool = false) -> void:
	gesture_time = maxf(0.0, gesture_time - delta)
	if reaction_phase >= 0.0:
		reaction_phase += delta / reaction_duration
		if reaction_phase >= 1.0:
			reaction_phase = -1.0
	var dist := displacement.length()
	gait_running = running and not low
	gait_moving = dist > 0.01
	if gait_moving:
		var cycle_distance := RUN_DISTANCE if gait_running else WALK_DISTANCE
		gait_phase = fposmod(gait_phase + dist / cycle_distance, 1.0)
	motion = move_toward(motion, 1.0 if dist > 0.01 else 0.0, delta * 8.0)
	if dist > 0.01:
		travel = lerp_angle(travel, displacement.angle(), 1.0-exp(-delta*18.0))
		stride = fmod(stride + dist * 0.23, TAU)
	facing = lerp_angle(facing,aim_angle,1.0-exp(-delta*17.0))
	crouched = low
	queue_redraw()

func _draw() -> void:
	if hero and accessory_lit and defeat_elapsed < 0.0:
		var side := -5.0 if accessory_main else -5.75
		var beam := PackedVector2Array([Vector2(7, side), Vector2(102, side - 21), Vector2(107, side), Vector2(102, side + 21)])
		for i in range(beam.size()):
			beam[i] = beam[i].rotated(gear_heading)
		draw_polygon(beam, PackedColorArray([Color(1,.90,.68,.28), Color(1,.88,.62,.04), Color(1,.90,.68,.09), Color(1,.88,.62,.04)]))
	draw_circle(Vector2(2,3),10,Color(0.09,0.07,0.12,0.27),true,-1,true)
	if road_pose >= 0.0:
		if hero:
			var frame := clampi(floori(road_pose * 15.0),0,15)
			var cell := Rect2((frame % 4) * DEFEAT_TILE, (frame / 4) * DEFEAT_TILE, DEFEAT_TILE, DEFEAT_TILE)
			draw_gait_layer(HERO_DEFEAT, cell, facing, Vector2.ONE * (DISPLAY_SIZE * DEFEAT_TILE / TILE))
			return
		if npc_reactions != null:
			draw_reaction(0, reaction_frame(road_pose), facing)
			return
	if hero:
		draw_hero()
		return
	if wardrobe_index >= 0 and down_phase >= 0.0 and draw_collapse():
		return
	if action_atlas != null and action_phase >= 0.0:
		draw_action(action_phase, facing)
		return
	if wardrobe_index >= 0 and has_npc_atlases():
		var angle := travel if gait_moving else facing
		var blend := reaction_opacity()
		draw_gait_layer(npc_gait_atlas(), gait_cell(npc_gait_frame()), angle, Vector2.ONE * DISPLAY_SIZE, 1.0 - blend)
		if blend > 0.0:
			draw_reaction(STUMBLE, reaction_frame(reaction_phase), angle, blend)
		if show_accessory and cosmetic_accessory != null:
			draw_set_transform(Vector2.ZERO, angle - PI / 2.0)
			draw_texture_rect(cosmetic_accessory, Rect2(-5,-8,10,10),false)
			draw_set_transform(Vector2.ZERO)
		return
	if wardrobe_index >= 0:
		Wardrobe.render(self, wardrobe_index, travel, facing, stride, motion, gait_running)
		return
	draw_set_transform(Vector2.ZERO,travel)
	for side in [-1,1]:
		var swing := sin(stride + (PI if side > 0 else 0.0))*motion*5.0
		var hip := Vector2(-2,side*3.2)
		var foot := Vector2(-4+swing,side*4.0)
		draw_line(hip,foot,Color("#34303d"),4,true)
		draw_line(foot-Vector2(1.4,0),foot+Vector2(3,0),Color("#211d29"),4,true)
	draw_set_transform(Vector2.ZERO,facing)
	var scale_y := 0.82 if crouched else 1.0
	draw_set_transform(Vector2.ZERO,facing,Vector2(scale_y,1))
	var cloth := jacket
	draw_circle(Vector2(-1,0),6.9,cloth.darkened(0.28),true,-1,true)
	draw_circle(Vector2(-1,0),6.0,cloth,true,-1,true)
	for side in [-1,1]:
		var shoulder := Vector2(-1,side*5.2)
		var hand := Vector2(3.7+sin(stride+side*PI*0.5)*motion*1.3,side*6.3)
		draw_line(shoulder,hand,cloth.lightened(0.10),3.8,true)
		draw_circle(hand,1.65,skin,true,-1,true)
	draw_circle(Vector2(2.5,0),4.5,skin,true,-1,true)
	draw_circle(Vector2(1,0),4.6,hair,true,-1,true)
	draw_set_transform(Vector2.ZERO)
