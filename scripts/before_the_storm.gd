extends Control
## Independent preparation overlay; scene routing and game data are supplied by its host.
signal start_requested
signal settings_requested
signal exit_requested
signal page_changed(page: String)
signal allocate_requested(index: int)
signal refund_requested(index: int)
signal journal_category_changed(index: int)

const ROOT := "res://assets/ui/before_the_storm/"
const REVOLVER_ICON := preload("res://assets/weapons/Saafiya_Revolver.webp")
const REVOLVER_AMMO := preload("res://assets/ui/inventory/357_MAG.jpeg")
const BERETTA_ICON := preload("res://assets/ui/icons/beretta_84fs.png")
const BERETTA_AMMO := preload("res://assets/ui/inventory/beretta_mag.tres")
const ROSE := preload("res://assets/ui/before_the_storm/rose_cursor.svg")
const MenuRows := preload("res://scripts/menu_rows.gd")
const Profile := preload("res://scripts/rpg_profile.gd")
const TURNAROUND := preload("res://scripts/saafiya_turnaround.gd")
const LABELS := ["Start Mission", "Loadout", "Attributes", "Journal", "Settings", "Exit"]
const STAT_ROWS := [638.0, 686.0, 733.0, 779.0, 823.0, 868.0, 913.0, 960.0, 1006.0, 1052.0]
const PIP_COLOR := Color("#8756a7")
const PIP_OUTLINE := Color("#b895ce")
const PIP_EMPTY := Color("#544263")
const CATEGORIES := ["Objectives","Diary","People","Locations","Evidence","Chronology","Memories"]
const PAGES := {
	"attributes": {"file":"attributes_panel.png","size":Vector2(1024,1536),"x":.23,"right":.98,"rows":[.785,.816,.846,.877,.908,.939]},
	"loadout": {"file":"loadout_panel.png","size":Vector2(1086,1448),"x":.334,"right":.977,"rows":[.795,.822,.850,.878,.905,.932]},
	"journal": {"file":"journal_panel.png","size":Vector2(1024,1536),"x":.22,"right":.98,"rows":[.766,.797,.827,.858,.889,.919]}
}
var page := "attributes"
var selection := 0
var category := 0
var clock := 0.0
var background: Texture2D
var textures := {}
var stats: Array[int] = []
var points := Profile.START_POINTS
var dossier := ["—","KwaZulu-Natal, RSA","Civilian","Left","01","0 / 60","Unknown"]
var journal_entries := {}
var buttons: Array[Button] = []
var category_buttons: Array[Button] = []
var stat_buttons: Array[Button] = []
var refund_buttons: Array[Button] = []
var panel := Rect2()
var current_art := false
var font: Font
var missing := false
var use_revolver := false
var sidearm_button: Button
var detail_selection: Button
var turnaround_button: Button
var turnaround: Control
var prerender_button: Button
var use_prerender_idle := false
var stat_stepper_style := StyleBoxFlat.new()

func _init() -> void:
	stats.assign(Profile.BASE)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	font = ThemeDB.fallback_font
	stat_stepper_style.bg_color = Color("#211629")
	stat_stepper_style.border_color = PIP_EMPTY
	stat_stepper_style.set_border_width_all(1)
	stat_stepper_style.set_corner_radius_all(4)
	background = load_art("garage_background.png")
	for key in PAGES:
		textures[key] = load_art(PAGES[key].file)
	for i in range(LABELS.size()):
		var button := make_hit()
		button.pressed.connect(activate.bind(i))
		buttons.append(button)
	for i in range(CATEGORIES.size()):
		var button := make_hit()
		button.pressed.connect(choose_category.bind(i))
		category_buttons.append(button)
	for i in range(Profile.NAMES.size()):
		stat_buttons.append(make_stat_button("+", "Add a point to " + Profile.NAMES[i], request_allocation.bind(i)))
		refund_buttons.append(make_stat_button("−", "Undo a point spent on " + Profile.NAMES[i], request_refund.bind(i)))
	sidearm_button = make_hit()
	sidearm_button.tooltip_text = "Switch starting sidearm · Click or use ← / →"
	sidearm_button.pressed.connect(toggle_sidearm)
	turnaround_button = Button.new()
	turnaround_button.text = "View Saafiya  ↻"
	turnaround_button.tooltip_text = "Inspect and rotate the current painted gameplay sprite"
	turnaround_button.focus_mode = Control.FOCUS_NONE
	turnaround_button.add_theme_font_size_override("font_size", 18)
	var turnaround_style := StyleBoxFlat.new()
	turnaround_style.bg_color = Color("#27162f")
	turnaround_style.border_color = Color("#9b638d")
	turnaround_style.set_border_width_all(1)
	turnaround_style.set_corner_radius_all(6)
	turnaround_button.add_theme_stylebox_override("normal", turnaround_style)
	var hover_style := turnaround_style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color("#4e2a56")
	turnaround_button.add_theme_stylebox_override("hover", hover_style)
	turnaround_button.add_theme_color_override("font_color", Color("#f1d9eb"))
	turnaround_button.pressed.connect(open_turnaround)
	add_child(turnaround_button)
	prerender_button = Button.new()
	prerender_button.focus_mode = Control.FOCUS_NONE
	prerender_button.tooltip_text = "Experimental Blender 3D static idle; animated actions stay with the painted sprites"
	prerender_button.add_theme_font_size_override("font_size", 15)
	prerender_button.add_theme_stylebox_override("normal", turnaround_style.duplicate())
	prerender_button.add_theme_stylebox_override("hover", hover_style.duplicate())
	prerender_button.add_theme_color_override("font_color", Color("#f1d9eb"))
	prerender_button.pressed.connect(toggle_prerender_idle)
	add_child(prerender_button)
	refresh_prerender_button()
	resized.connect(relayout)
	relayout()

func is_turnaround_open() -> bool:
	return is_instance_valid(turnaround)

func open_turnaround() -> void:
	if is_turnaround_open():
		return
	turnaround = TURNAROUND.new()
	add_child(turnaround)
	turnaround.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	turnaround.closed.connect(on_turnaround_closed)

func on_turnaround_closed() -> void:
	turnaround = null

func toggle_prerender_idle() -> void:
	use_prerender_idle = not use_prerender_idle
	refresh_prerender_button()

func refresh_prerender_button() -> void:
	prerender_button.text = "3D idle test: ON" if use_prerender_idle else "3D idle test: OFF"

func load_art(file: String) -> Texture2D:
	var path := ROOT + file
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	# Standalone scene can still open without the separately supplied artwork.
	missing = true
	return null

func make_hit() -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal","hover","pressed","disabled","focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_child(b)
	return b

func make_stat_button(mark: String, hint: String, action: Callable) -> Button:
	var button := make_hit()
	button.text = mark
	button.tooltip_text = hint
	button.add_theme_color_override("font_color", Color("#ebd9f5"))
	button.add_theme_color_override("font_disabled_color", Color("#928398"))
	button.pressed.connect(action)
	return button

func box_at(x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(panel.position + Vector2(x,y)*panel.size, Vector2(w,h)*panel.size)

func place(b: Button, rect: Rect2) -> void:
	b.position = rect.position
	b.size = rect.size

func relayout() -> void:
	var spec: Dictionary = PAGES[page]
	var source: Vector2 = spec.size
	var h := size.y
	var w := minf(size.x, h * source.x / source.y)
	panel = Rect2(size.x-w, 0, w, h)
	current_art = textures.get(page) != null
	for i in range(buttons.size()):
		place(buttons[i], menu_rect(i))
	for i in range(category_buttons.size()):
		category_buttons[i].visible = page == "journal"
		place(category_buttons[i], box_at(.23,.195 + i*.065,.24,.054))
	for i in range(stat_buttons.size()):
		var minus := refund_buttons[i]
		var plus := stat_buttons[i]
		for button in [minus, plus]:
			button.visible = page == "attributes"
			button.add_theme_font_size_override("font_size", maxi(11, roundi(panel.size.y * .017)))
		var half := box_at(.881, stat_row(i), .040, .023)
		half.size.y = maxf(half.size.y, maxf(minus.get_combined_minimum_size().y, plus.get_combined_minimum_size().y))
		half.position.y -= half.size.y * .5
		place(minus, half)
		half.position.x = half.end.x
		place(plus, half)
	refresh_stat_buttons()
	sidearm_button.visible = page == "loadout"
	place(sidearm_button, sidearm_rect())
	turnaround_button.position = Vector2(maxf(18.0, panel.position.x * .10), size.y * .82)
	turnaround_button.size = Vector2(minf(234.0, maxf(170.0, panel.position.x * .70)), maxf(38.0, size.y * .065))
	prerender_button.position = Vector2(turnaround_button.position.x, size.y * .90)
	prerender_button.size = turnaround_button.size
	queue_redraw()

func sidearm_rect() -> Rect2:
	return box_at(.598,.177,.159,.048)

func stat_row(index: int) -> float:
	return STAT_ROWS[index] / PAGES.attributes.size.y

func toggle_sidearm() -> void:
	if page != "loadout":
		return
	use_revolver = not use_revolver
	queue_redraw()

func select(index: int) -> void:
	detail_selection = null
	selection = posmod(index,LABELS.size())
	queue_redraw()

func activate(index: int) -> void:
	select(index)
	match index:
		0: start_requested.emit()
		1: show_page("loadout")
		2: show_page("attributes")
		3: show_page("journal")
		4: settings_requested.emit()
		5: exit_requested.emit()

func show_page(next: String) -> void:
	if not PAGES.has(next):
		return
	detail_selection = null
	page = next
	relayout()
	page_changed.emit(page)

func choose_category(index: int) -> void:
	category = clampi(index,0,CATEGORIES.size()-1)
	journal_category_changed.emit(category)
	queue_redraw()

func request_allocation(index: int) -> void:
	if points > 0 and stats[index] < Profile.MAX_STAT:
		allocate_requested.emit(index)

func request_refund(index: int) -> void:
	if stats[index] > Profile.BASE[index]:
		refund_requested.emit(index)

func set_character(values: Array[int], remaining: int, fields: Array) -> void:
	if values.size() == Profile.NAMES.size():
		stats.assign(values)
	points = maxi(0,remaining)
	if fields.size() == dossier.size():
		dossier.assign(fields)
	refresh_stat_buttons()
	queue_redraw()

func refresh_stat_buttons() -> void:
	for i in range(stat_buttons.size()):
		stat_buttons[i].disabled = points == 0 or stats[i] >= Profile.MAX_STAT
		refund_buttons[i].disabled = stats[i] <= Profile.BASE[i]

func set_journal_entry(index: int, entry: String) -> void:
	journal_entries[index] = entry
	queue_redraw()

func _input(event: InputEvent) -> void:
	if is_turnaround_open():
		return
	if not event is InputEventMouseMotion:
		return
	var index := MenuRows.button_at(event.position.y, buttons)
	if index >= 0:
		select(index)
		return
	detail_selection = null
	if not panel.has_point(get_global_transform_with_canvas().affine_inverse() * event.position):
		return
	if page == "journal":
		index = MenuRows.button_at(event.position.y, category_buttons)
		if index >= 0:
			detail_selection = category_buttons[index]
	elif page == "attributes":
		index = MenuRows.button_at(event.position.y, stat_buttons, true)
		if index >= 0:
			var minus := refund_buttons[index]
			detail_selection = minus if minus.get_global_rect().has_point(event.position) else stat_buttons[index]

func _unhandled_key_input(event: InputEvent) -> void:
	if is_turnaround_open():
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_UP: select(selection-1)
		KEY_DOWN: select(selection+1)
		KEY_LEFT, KEY_RIGHT:
			if page != "loadout":
				return
			toggle_sidearm()
		KEY_ENTER, KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			if detail_selection != null:
				if not detail_selection.disabled:
					detail_selection.pressed.emit()
			else:
				activate(selection)
			return
		_: return
	get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	clock = fposmod(clock + delta, TAU * 100.0)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#100d14"))
	if background != null:
		# Preserve the artwork ratio; crop the quiet right side on narrower displays.
		var scale_factor := maxf(size.x/background.get_width(),size.y/background.get_height())
		draw_texture_rect(background,Rect2(Vector2.ZERO,background.get_size()*scale_factor),false)
	var art: Texture2D = textures.get(page)
	if art != null:
		draw_texture_rect(art,panel,false)
	else:
		draw_rect(box_at(.20,0,.80,1),Color("#150e16"))
		draw_string(font,panel.position+Vector2(panel.size.x*.24,panel.size.y*.07),"Saafiya's Revenge",-1,-1,22,Color("#e14352"))
		draw_string(font,panel.position+Vector2(panel.size.x*.24,panel.size.y*.11),"Before the Storm",-1,-1,16,Color("#e8d0ba"))
		draw_string(font,panel.position+Vector2(panel.size.x*.24,panel.size.y*.16),page.capitalize(),-1,-1,18,Color("#e8d0ba"))
		for i in range(LABELS.size()):
			var row: Rect2 = menu_rect(i)
			draw_string(font,row.position+Vector2(panel.size.x*.09,row.size.y*.75),LABELS[i],-1,-1,16,Color("#e8d0ba"))
	if page == "attributes":
		draw_attributes()
	elif page == "journal":
		draw_journal()
	elif page == "loadout":
		draw_loadout()
	if detail_selection == null:
		draw_menu_selection()
	if missing:
		draw_string(font,Vector2(12,size.y-12),"Preparation preview: install approved PNGs to enable artwork.",-1,-1,13,Color("#e8c9aa"))

func draw_menu_selection() -> void:
	var row := menu_rect(selection)
	draw_rect(row,Color(1,.03,.15,.065+.025*sin(clock*2.0)))
	var rose_size := Vector2(panel.size.x*.068,panel.size.x*.068*40.0/96.0)
	var center := Vector2(row.position.x+rose_size.x*.30,row.get_center().y)
	var glow := .5+.12*sin(clock*2.4)
	for offset in [Vector2(-2,0),Vector2(2,0),Vector2(0,-2),Vector2(0,2)]:
		draw_texture_rect(ROSE,Rect2(center-rose_size*.5+offset,rose_size),false,Color(1,.12,.23,glow*.32))
	draw_texture_rect(ROSE,Rect2(center-rose_size*.5,rose_size),false)

func menu_rect(index: int) -> Rect2:
	var spec: Dictionary = PAGES[page]
	var height := .027 if page == "loadout" else .031
	return box_at(spec.x,float(spec.rows[index])-height*.5,spec.right-spec.x,height)

func draw_attributes() -> void:
	var text_size := maxi(10,int(panel.size.y*.013))
	var number_size := maxi(13, roundi(panel.size.y * .018))
	# Cover the meter outlines baked into the original artwork.
	draw_rect(box_at(.548, .402, .416, .294), Color("#0a0910"))
	for i in range(stats.size()):
		var y := stat_row(i)
		if not current_art:
			draw_string(font,box_at(.25,y,.01,.01).position,Profile.NAMES[i],-1,-1,text_size,Color("#e8d0ba"))
		var radius := panel.size.x * .009
		for segment in range(10):
			var fill := clampf(float(stats[i]) / 10.0 - segment, 0.0, 1.0)
			draw_stat_pip(box_at(.552 + segment * .025, y, 0, 0).position, radius, fill)
		draw_stat_number(stats[i], box_at(.831, y, 0, 0).position, number_size)
		draw_stat_stepper(i)
	for i in range(dossier.size()):
		draw_string(font,box_at(.719,.178+i*.0226,0,0).position,str(dossier[i]),-1,panel.size.x*.23,text_size,Color("#ead1bb"))
	draw_stat_number(points, box_at(.909, .731, 0, 0).position, number_size)

func draw_stat_stepper(index: int) -> void:
	var minus := refund_buttons[index].get_rect()
	var plus := stat_buttons[index].get_rect()
	var bounds := minus.merge(plus)
	draw_style_box(stat_stepper_style, bounds)
	if detail_selection != null and not detail_selection.disabled and detail_selection in [stat_buttons[index], refund_buttons[index]]:
		draw_rect(detail_selection.get_rect().grow(-2), Color("#54336b"))
	var divider := plus.position.x
	draw_line(Vector2(divider, bounds.position.y + 3), Vector2(divider, bounds.end.y - 3), PIP_EMPTY)

func draw_stat_pip(center: Vector2, radius: float, fill: float) -> void:
	if fill >= 1.0:
		draw_circle(center, radius, PIP_COLOR, true, -1, true)
	elif fill > 0.0:
		var segments := ceili(24 * fill)
		var fan := PackedVector2Array([center])
		for step in range(segments + 1):
			var angle := -PI * .5 + TAU * fill * float(step) / segments
			fan.append(center + Vector2.from_angle(angle) * radius)
		draw_colored_polygon(fan, PIP_COLOR)
	draw_arc(center, radius, 0.0, TAU, 24, PIP_OUTLINE if fill > 0.0 else PIP_EMPTY, 1.0, true)

func draw_stat_number(value: int, center: Vector2, text_size: int) -> void:
	var label := str(value)
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
	var baseline := (font.get_ascent(text_size) - font.get_descent(text_size)) * .5
	draw_string(font, center + Vector2(-width * .5, baseline), label, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, Color("#f4e0cf"))

func draw_journal() -> void:
	var row := box_at(.23,.195+category*.065,.24,.054)
	draw_rect(row,Color(1,.02,.16,.1))
	if detail_selection in category_buttons:
		draw_rect(detail_selection.get_rect(), Color("#ff657e"), false, 1.0)
	if not current_art:
		for i in range(CATEGORIES.size()):
			draw_string(font,box_at(.25,.226+i*.065,0,0).position,CATEGORIES[i],-1,-1,14,Color("#ead1bb"))
	var entry: String = journal_entries.get(category,"")
	if not entry.is_empty():
		var bounds := box_at(.51,.23,.44,.46)
		draw_multiline_string(font,bounds.position,entry,HORIZONTAL_ALIGNMENT_LEFT,bounds.size.x,maxi(12,int(panel.size.y*.016)),20,Color("#ead1bb"))

func draw_loadout() -> void:
	var sidearm := sidearm_rect()
	var icon: Texture2D = REVOLVER_ICON if use_revolver else BERETTA_ICON
	var ammo: Texture2D = REVOLVER_AMMO if use_revolver else BERETTA_AMMO
	# Frame the uploaded art inside its equipment tile.
	if use_revolver:
		var preview := Vector2(1.62, 1.0) * sidearm.size.y * .87
		draw_texture_rect_region(icon, Rect2(sidearm.get_center() - preview * .5, preview),
			Rect2(72, 248, 890, 550))
	else:
		var preview := Rect2(sidearm.get_center() - Vector2.ONE * sidearm.size.y * .44,
			Vector2.ONE * sidearm.size.y * .88)
		draw_texture_rect(icon, preview, false)
	if sidearm.has_point(get_local_mouse_position()):
		draw_rect(sidearm, Color("#ff385f"), false, 1.0, true)
	var ammo_slots := 1 if use_revolver else 3
	for index in range(ammo_slots):
		var bounds := box_at(.355 + index * .067, .375, .054, .034)
		draw_texture_rect(ammo, bounds.grow(-2), false)
	var font_size := maxi(11, int(panel.size.y * .016))
	var description := "Engraved .357  •  15 loose rounds" if use_revolver else "Beretta 84FS  •  3 spare magazines"
	draw_string(font, box_at(.355,.576,0,0).position, description, -1, -1, font_size, Color("#efccad"))
