extends Node2D

signal contact(dog: Node2D)
enum Breed { GERMAN_SHEPHERD, ROTTWEILER, PITBULL, BOERBOEL, DOBERMAN, FOX_TERRIER, JACK_RUSSELL, MINIATURE_PINSCHER }
const BREEDS := ["German Shepherd", "Rottweiler", "Pitbull", "Boerboel", "Doberman", "Fox Terrier", "Jack Russell Terrier", "Miniature Pinscher"]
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
var pace := 0.0
var facing := 0.0
var clock := 0.0
var noise := 0.0
var bite := 0.0
var caption := 0.0
var frames: Array[Texture2D] = []
var voice: AudioStreamPlayer2D

func _ready() -> void:
	for i in range(3):
		frames.append(load("res://assets/characters/dogs/dog_%d_%d.png" % [breed,i]))
	voice = AudioStreamPlayer2D.new()
	voice.stream = BARK_RECORDINGS.get(breed, DEFAULT_BARK)
	voice.max_distance = 250.0
	voice.volume_db = -17.0
	if not BARK_RECORDINGS.has(breed):
		voice.pitch_scale = 1.18 if breed >= 5 else .88 + breed * .05
	add_child(voice)
	z_index = 2

func alert() -> void:
	if not deceased:
		noise = 2.4

func advance(delta: float) -> void:
	if deceased:
		return
	noise = maxf(0.0, noise - delta)
	bite = maxf(0.0, bite - delta)
	caption = maxf(0.0, caption - delta)
	var near := absf(target.position.y - fence_y) < 124.0 and target.position.x >= enclosure.position.x - 34.0 and target.position.x <= enclosure.end.x + 34.0
	var chasing := working or near or noise > 0.0
	var goal := home
	if working:
		goal = target.position
	elif chasing:
		goal = Vector2(clampf(target.position.x,enclosure.position.x+7.0,enclosure.end.x-7.0), fence_y)
	var start := position
	var step := start.move_toward(goal, (119.0 if chasing else 36.0)*delta)
	if working:
		if not barrier.call(Vector2(step.x, start.y),3.0): position.x = step.x
		if not barrier.call(Vector2(position.x,step.y),3.0): position.y = step.y
	else:
		position = step.clamp(enclosure.position + Vector2.ONE * 4.0,enclosure.end - Vector2.ONE * 4.0)
	var moved := position - start
	pace = moved.length()
	if pace > .01:
		facing = moved.angle()
		clock += delta * 13.0
	elif chasing:
		facing = (target.position-position).angle()
	if chasing and not voice.playing and caption <= 0.0:
		voice.play()
		caption = 1.25
	if working and bite <= 0.0 and position.distance_to(target.position) < 14.0:
		bite = 1.35
		contact.emit(self)
	queue_redraw()

func _draw() -> void:
	if frames.is_empty():
		return
	var w := 27.0 if breed >= 5 else 39.0
	if deceased:
		draw_texture_rect(DEBRIS_ART, Rect2(-Vector2.ONE * 25.0, Vector2.ONE * 50.0), false)
		draw_circle(Vector2(2, 4), w * .29, Color("#54282c"))
		draw_set_transform(Vector2.ZERO, .95)
		draw_texture_rect(frames[0], Rect2(-Vector2.ONE * w * .5, Vector2.ONE * w), false, Color(.64, .61, .61))
		draw_set_transform(Vector2.ZERO)
		return
	var image := frames[1 + int(clock) % 2] if pace > .01 else frames[0]
	draw_circle(Vector2(1,3),5.0,Color(.08,.08,.1,.3),true,-1,true)
	draw_set_transform(Vector2.ZERO,facing + PI * .5)
	draw_texture_rect(image,Rect2(-Vector2.ONE*w*.5,Vector2.ONE*w),false)
	draw_set_transform(Vector2.ZERO)
	if caption > .92 and not working:
		draw_string(ThemeDB.fallback_font, Vector2(-14,-14), "WOOF!",HORIZONTAL_ALIGNMENT_LEFT,-1,8,Color("#efdab9"))
