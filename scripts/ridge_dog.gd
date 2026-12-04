extends Node2D

signal contact(dog: Node2D)
enum Breed { GERMAN_SHEPHERD, ROTTWEILER, PITBULL, BOERBOEL, DOBERMAN, FOX_TERRIER, JACK_RUSSELL, MINIATURE_PINSCHER }
const BREEDS := ["German Shepherd", "Rottweiler", "Pitbull", "Boerboel", "Doberman", "Fox Terrier", "Jack Russell Terrier", "Miniature Pinscher"]
enum Intent { REST, WANDER, SNIFF, WATCH, INVESTIGATE, FOLLOW, STARTLE }
const Actor := preload("res://scripts/actor.gd")
const CELL := 56
const DIRECTION_STEP := TAU / 8.0
const DEFAULT_BARK := preload("res://assets/audio/yard_bark.wav")
const BARK_RECORDINGS := {
	Breed.GERMAN_SHEPHERD: preload("res://assets/audio/dog_bark_shepherd.ogg"),
	Breed.PITBULL: preload("res://assets/audio/dog_bark_pitbull.ogg"),
	Breed.FOX_TERRIER: preload("res://assets/audio/dog_bark_fox_terrier.ogg"),
	Breed.JACK_RUSSELL: preload("res://assets/audio/dog_bark_jack_russell.ogg"),
}
var breed := 0
var working := false
var deceased := false
const DEBRIS_ART := preload("res://assets/ui/stefan_house/debris.svg")
var enclosure := Rect2()
var fence_y := 0.0
var home := Vector2.ZERO
var target: Node2D
var barrier: Callable
var speed := 0.0
var moving := false
var facing := 0.0
var direction_row := 0
var clock := 0.0
var noise := 0.0
var bite := 0.0
var caption := 0.0
var intent := Intent.REST
var rethink := 0.0
var goal := Vector2.ZERO
var interest := Vector2.INF
var lateral_offset := 0.0
var was_near_fence := false
var dog_rng := RandomNumberGenerator.new()
var atlas: Texture2D
var voice: AudioStreamPlayer2D

func _ready() -> void:
	atlas = load("res://assets/characters/dogs/dog_%d_directions.png" % breed)
	dog_rng.seed = hash(Vector3(home.x, home.y, breed))
	facing = dog_rng.randf_range(-PI, PI)
	direction_row = posmod(roundi(facing / DIRECTION_STEP), 8)
	lateral_offset = dog_rng.randf_range(-18.0, 18.0)
	goal = home
	rethink = dog_rng.randf_range(0.35, 2.4)
	voice = AudioStreamPlayer2D.new()
	voice.stream = BARK_RECORDINGS.get(breed, DEFAULT_BARK)
	voice.max_distance = 250.0
	voice.volume_db = -17.0
	if not BARK_RECORDINGS.has(breed):
		voice.pitch_scale = 1.18 if breed >= 5 else .88 + breed * .05
	add_child(voice)
	z_index = 2

func alert(point := Vector2.INF) -> void:
	if deceased or not is_instance_valid(target):
		return
	interest = point if point.is_finite() else target.position
	if noise <= 0.0:
		intent = Intent.STARTLE
		rethink = dog_rng.randf_range(0.15, 0.45)
		goal = position
	noise = 2.4

func choose_goal(near_fence: bool) -> void:
	if working:
		choose_follow_goal()
		return
	if noise > 0.0 or near_fence:
		var point := interest if noise > 0.0 else target.position
		goal = inside_yard(Vector2(point.x + lateral_offset, fence_y + (-12.0 if home.y < fence_y else 12.0)))
		intent = Intent.INVESTIGATE if position.distance_to(goal) > 12.0 else Intent.WATCH
		rethink = dog_rng.randf_range(0.45, 1.1)
		return
	if intent == Intent.WANDER:
		intent = Intent.SNIFF
	elif intent == Intent.SNIFF:
		intent = Intent.REST
	else:
		intent = Intent.WANDER
		goal = inside_yard(home + Vector2(dog_rng.randf_range(-67, 67), dog_rng.randf_range(-40, 40)))
	rethink = dog_rng.randf_range(1.1, 3.3)

func choose_follow_goal() -> void:
	var gap := position.distance_to(target.position)
	var draw := dog_rng.randf()
	rethink = dog_rng.randf_range(.28, .75)
	if gap < 60.0 and noise <= 0.0 and draw < .20:
		intent = Intent.SNIFF
		rethink += .48
		return
	intent = Intent.FOLLOW
	var heading := Vector2.from_angle(target.facing) if target is Actor else Vector2.RIGHT
	var offset := heading * dog_rng.randf_range(-21.0, 17.0)
	offset += heading.orthogonal() * dog_rng.randf_range(-16.0, 16.0)
	goal = target.position + offset
	if gap < 42.0:
		goal = target.position + offset * .38
	if barrier.is_valid() and barrier.call(goal, 3.0):
		goal = target.position

func inside_yard(point: Vector2) -> Vector2:
	if not enclosure.has_area():
		return point
	return point.clamp(enclosure.position + Vector2.ONE * 8.0, enclosure.end - Vector2.ONE * 8.0)

func advance(delta: float) -> void:
	if deceased or not is_instance_valid(target):
		return
	noise = maxf(0.0, noise - delta)
	bite = maxf(0.0, bite - delta)
	caption = maxf(0.0, caption - delta)
	rethink -= delta
	var offset := target.position - position
	var near_fence := absf(target.position.y - fence_y) < 104.0 \
		and target.position.x >= enclosure.position.x - 30.0 and target.position.x <= enclosure.end.x + 30.0
	if rethink <= 0.0 or (near_fence and not was_near_fence and not working):
		choose_goal(near_fence)
	was_near_fence = near_fence
	var desired := 0.0
	match intent:
		Intent.WANDER: desired = 38.0
		Intent.INVESTIGATE: desired = 76.0
		Intent.FOLLOW: desired = 122.0 if offset.length_squared() > 62.0 * 62.0 else 70.0
	speed = move_toward(speed, desired, 280.0 * delta)
	var before := position
	if desired > 0.0 and position.distance_to(goal) > 3.0:
		var step := position.move_toward(goal, speed * delta)
		if not working:
			step = inside_yard(step)
		# Split the step so an obstruction can block one axis without flipping the sprite.
		if not barrier.is_valid() or not barrier.call(Vector2(step.x, position.y), 3.0):
			position.x = step.x
		if not barrier.is_valid() or not barrier.call(Vector2(position.x, step.y), 3.0):
			position.y = step.y
	var travelled := position - before
	var actual_speed := travelled.length() / maxf(delta, 0.001)
	moving = actual_speed > (4.0 if moving else 9.0)
	if moving:
		update_direction(travelled.angle(), delta)
		clock = fposmod(clock + travelled.length() / (7.4 if actual_speed > 85.0 else 6.2), 4.0)
	elif intent in [Intent.WATCH, Intent.STARTLE] and offset.length_squared() > 36.0:
		update_direction(offset.angle(), delta)
	if (near_fence or intent == Intent.INVESTIGATE or (working and moving and offset.length_squared() < 145.0 * 145.0)) \
			and not voice.playing and caption <= 0.0:
		voice.play()
		caption = dog_rng.randf_range(1.3, 2.2)
	if working and intent == Intent.FOLLOW and bite <= 0.0 and offset.length_squared() < 14.0 * 14.0:
		bite = 1.35
		contact.emit(self)
	queue_redraw()

func update_direction(heading: float, delta: float) -> void:
	facing = rotate_toward(facing, heading, 6.3 * delta)
	# Wider than half a direction sector so steering jitter cannot toggle two rows.
	if absf(angle_difference(direction_row * DIRECTION_STEP, facing)) > deg_to_rad(29.0):
		direction_row = posmod(roundi(facing / DIRECTION_STEP), 8)

func _draw() -> void:
	if atlas == null:
		return
	var width := 27.0 if breed >= 5 else 39.0
	var target_rect := Rect2(-Vector2.ONE * width * .5, Vector2.ONE * width)
	if deceased:
		draw_texture_rect(DEBRIS_ART, Rect2(-Vector2.ONE * 25.0, Vector2.ONE * 50.0), false)
		draw_circle(Vector2(2, 4), width * .29, Color("#54282c"))
		draw_texture_rect_region(atlas, target_rect, Rect2(0, CELL, CELL, CELL), Color(.64, .61, .61))
		return
	var frame := 1 + int(clock) if moving else 0
	draw_circle(Vector2(1,3),5.0,Color(.08,.08,.1,.3),true,-1,true)
	draw_texture_rect_region(atlas, target_rect,
		Rect2(frame * CELL, direction_row * CELL, CELL, CELL), Color.WHITE, false, true)
	if caption > 1.2 and voice.playing and not working:
		draw_string(ThemeDB.fallback_font, Vector2(-14,-14), "WOOF!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#efdab9"))
