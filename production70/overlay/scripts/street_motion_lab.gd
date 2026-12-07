extends "res://scripts/street_lab.gd"
## Native adapter; leaves the approved full-body locomotion art intact.
const MotionState = preload("res://scripts/motion_lab_state.gd")
var motion_lab := MotionState.new()
var pointer := Vector2.ZERO
var pointer_active := false
var body_heading := 0.0
var view: MotionReticle
var lab_panel: PanelContainer

class MotionReticle extends Control:
	var state: RefCounted
	var point := Vector2.ZERO
	var active := false
	func _draw() -> void:
		if not active or not state.target or state.focus_blend < 0.025:
			return
		var width := 7.0 if state.style == 0 else 3.0
		var length := 10.0 if state.style == 0 else 11.0
		var gap: float = state.focus_gap
		var alpha: float = state.focus_blend
		for i in range(4):
			var a := float(i)*PI/2.0
			var corners := PackedVector2Array([Vector2(-width/2,-gap-2),Vector2(-width/2,-gap-length),Vector2(width/2,-gap-length),Vector2(width/2,-gap-2)])
			for j in range(corners.size()):
				corners[j] = point+corners[j].rotated(a)
			draw_polyline(corners,Color(0.09,0.08,0.11,alpha),3.5,true)
			draw_polyline(corners,Color(0.95,0.91,0.93,alpha),1.3,true)
		if state.flash > 0.0:
			draw_circle(point,3.0,Color(1.0,0.78,0.42,state.flash/0.16))

func _ready() -> void:
	super._ready()
	if not ready_ok:
		return
	var overlay := CanvasLayer.new()
	overlay.layer = 4
	add_child(overlay)
	view = MotionReticle.new()
	view.state = motion_lab
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lab_panel = PanelContainer.new()
	overlay.add_child(lab_panel)
	lab_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	lab_panel.offset_left = 16.0
	lab_panel.offset_bottom = -16.0
	lab_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var row := HBoxContainer.new()
	lab_panel.add_child(row)
	_add_button(row,"Equip / Q",func(): motion_lab.equip())
	_add_button(row,"Reload / R",func(): motion_lab.reload())
	var focus_button := _add_button(row,"Hold focus",func(): pass)
	focus_button.button_down.connect(func():
		motion_lab.focus_touch = motion_lab.target
		if not pointer_active:
			pointer = get_viewport_rect().size/2.0-Vector2(0,70)
			pointer_active = true
	)
	focus_button.button_up.connect(func(): motion_lab.focus_touch = false)
	_add_button(row,"Fire",func(): motion_lab.fire())
	_add_button(row,"Reticle style",func(): motion_lab.style = 1-motion_lab.style)

func _add_button(row: HBoxContainer, title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(90,44)
	row.add_child(button)
	button.pressed.connect(action)
	return button

func _physics_process(dt: float) -> void:
	super._physics_process(dt)
	if not ready_ok:
		return
	var screen_transform := get_canvas_transform()
	var world_cursor := screen_transform.affine_inverse()*pointer
	world_cursor.y /= S
	var offset: Vector2 = world_cursor-Vector2(player.p)
	var relative := 0.0
	if actual_speed > 2.0:
		body_heading = float(player.dir)*PI/4.0
	if offset.length() > 2.0:
		var absolute := atan2(offset.x,-offset.y)
		relative = wrapf(absolute-body_heading,-PI,PI)
		if actual_speed < 7.0 and motion_lab.focused() and absf(relative)>motion_lab.AIM_LIMIT:
			body_heading += clampf(relative,-dt*2.4,dt*2.4)
			player.dir = direction_index(Vector2(sin(body_heading),-cos(body_heading)))
			relative = wrapf(absolute-body_heading,-PI,PI)
	motion_lab.advance(dt,relative,pointer_active)
	view.point = pointer
	view.active = pointer_active
	view.queue_redraw()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if motion_lab.focused() and pointer_active and not lab_panel.get_global_rect().has_point(get_viewport().get_mouse_position()) else Input.MOUSE_MODE_VISIBLE
	hud.text = hud.text.replace("R reset","Backspace reset")
	hud.text += "\nMOTION LAB v0.8  |  %s  |  visual shots %d  |  pose %.0f°" % [motion_lab.state_name(),motion_lab.shot_count,rad_to_deg(motion_lab.torso)]

func _input(event: InputEvent) -> void:
	if not ready_ok:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed:
		motion_lab.focus_held = false

func _unhandled_input(event: InputEvent) -> void:
	if not ready_ok:
		return
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		pointer = event.position
		pointer_active = true
	elif event is InputEventMouseButton:
		pointer = event.position
		pointer_active = true
		if event.button_index == MOUSE_BUTTON_RIGHT:
			motion_lab.focus_held = event.pressed and motion_lab.target
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			motion_lab.fire()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and event.pressed:
		pointer = event.position
		pointer_active = true

func _unhandled_key_input(event: InputEvent) -> void:
	if not ready_ok or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_Q:
			motion_lab.equip()
		KEY_R:
			motion_lab.reload()
		KEY_BACKSPACE:
			player.p = Vector2(3100,1160)
			player.phase = 0.0
			velocity = Vector2.ZERO
			walked = 0.0
			camera.reset_smoothing()
			motion_lab = MotionState.new()
			view.state = motion_lab
			pointer_active = false
			body_heading = float(player.dir)*PI/4.0
		_:
			super._unhandled_key_input(event)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and motion_lab != null:
		motion_lab.clear_focus()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
