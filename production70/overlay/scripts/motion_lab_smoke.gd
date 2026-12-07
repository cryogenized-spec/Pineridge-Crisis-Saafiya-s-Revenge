extends SceneTree
const State = preload("res://scripts/motion_lab_state.gd")
var failures := 0
func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
func _initialize() -> void:
	call_deferred("run_checks")
func run_checks() -> void:
	var s := State.new()
	check(not s.fire(),"Cannot fire stowed")
	check(not s.reload(),"Cannot reload stowed")
	check(s.equip(),"Equip accepted")
	s.advance(0.1)
	check(not s.fire(),"Cannot fire during draw")
	for i in range(30):
		s.advance(1.0/60.0)
	check(s.fire() and s.shot_count==1,"Draw complete; visual fire accepted")
	check(s.reload(),"Reload accepted")
	check(not s.equip() and not s.fire(),"Reload gates match reference")
	for i in range(65):
		s.advance(1.0/60.0)
	check(s.fire() and s.shot_count==2,"Reload completed")
	s.focus_held = true
	for i in range(120):
		s.advance(1.0/60.0,PI,true)
	check(absf(s.torso)<=s.AIM_LIMIT and s.focus_gap<10.0,"Focus state bounded and reticle converges")
	s.clear_focus()
	check(not s.focused(),"Focus releases")
	check(s.equip(),"Stow accepted")
	check(not s.fire(),"Stow immediately inhibits firing")
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	check(scene.ready_ok,"Production scene initializes")
	check(scene.get("motion_lab")!=null,"Motion Lab adapter active in production scene")
	check(scene.atlas.size()==5 and scene.obstacles.size()==98,"Approved environment remains loaded")
	print("Motion Lab smoke test: ","PASS" if failures==0 else "FAIL")
	quit(0 if failures==0 else 1)
