extends SceneTree
## Exercise a real eight-camera Blender sprite atlas in an isolated Godot QA scene.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var path := "res://scenes/saafiya_prerender_preview.tscn"
	assert(change_scene_to_file(path) == OK)
	for unused in range(8):
		await process_frame
	assert(current_scene != null and current_scene.scene_file_path == path)
	var view: Control = current_scene
	var sheet: Texture2D = load("res://art_prototypes/saafiya/blender_eight_way/saafiya-turn-eight.png")
	assert(sheet != null and sheet.get_size() == Vector2(512, 256))
	var tile: AtlasTexture = view.get("tile")
	assert(view.get("bearing_index") == 0 and tile.region == Rect2(0,0,128,128))
	view.call("turn", 1)
	assert(view.get("bearing_index") == 1)
	view.call("select_bearing", 4)
	assert(view.get("bearing_index") == 4 and tile.region == Rect2(0,128,128,128))
	view.call("select_bearing", 7)
	assert(view.get("bearing_index") == 7 and tile.region == Rect2(384,128,128,128))
	view.turn(1)
	assert(view.get("bearing_index") == 0)
	var Actor = load("res://scripts/actor.gd")
	var hero: Node2D = Actor.new()
	hero.set("hero", true)
	hero.set("prerender_idle", true)
	assert(hero.call("prerender_bearing", PI * .5) == 0)
	assert(hero.call("prerender_bearing", PI) == 2)
	assert(hero.call("prerender_bearing", PI * 1.5) == 4)
	assert(hero.call("prerender_bearing", 0.0) == 6)
	assert(hero.call("can_show_prerender_idle"))
	hero.set("gait_moving", true)
	assert(not hero.call("can_show_prerender_idle"))
	hero.free()
	print("Saafiya pre-render QA: eight true 3D views, atlas orientation and wrapping verified.")
	quit()
