extends Control
## Independent preparation overlay; scene routing and game data are supplied by its host.
signal start_requested
signal settings_requested
signal exit_requested
signal page_changed(page: String)
signal allocate_requested(index: int)
signal journal_category_changed(index: int)

const ROOT := "res://assets/ui/before_the_storm/"
const REVOLVER_ICON := preload("res://assets/weapons/Saafiya_Revolver.webp")
const REVOLVER_AMMO := preload("res://assets/ui/inventory/357_MAG.jpeg")
const BERETTA_ICON := preload("res://assets/ui/icons/beretta_84fs.png")
const BERETTA_AMMO := preload("res://assets/ui/inventory/beretta_mag.tres")
const ROSE := preload("res://assets/ui/before_the_storm/rose_cursor.svg")
const LABELS := ["Start Mission", "Loadout", "Attributes", "Journal", "Settings", "Exit"]
const STATS := ["Strength","Endurance","Agility","Perception","Composure","Marksmanship","Dexterity","Stealth","Persuasion","Intimidation"]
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
var stats: Array[int] = [25,32,28,30,35,30,28,22,20,18]
var points := 5
var dossier := ["—","KwaZulu-Natal, RSA","Civilian","Left","01","0 / 60","Unknown"]
var journal_entries := {}
var buttons: Array[Button] = []
var category_buttons: Array[Button] = []
var stat_buttons: Array[Button] = []
var panel := Rect2()
var current_art := false
var font: Font
var missing := false
var use_revolver := false
var sidearm_button: Button

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	font = ThemeDB.fallback_font
	background = load_art("garage_background.png")
	for key in PAGES:
		textures[key] = load_art(PAGES[key].file)
	for i in range(LABELS.size()):
		var button := make_hit()
		button.mouse_entered.connect(select.bind(i))
		button.pressed.connect(activate.bind(i))
		buttons.append(button)
	for i in range(CATEGORIES.size()):
		var button := make_hit()
		button.pressed.connect(choose_category.bind(i))
		category_buttons.append(button)
	for i in range(STATS.size()):
		var button := make_hit()
		button.pressed.connect(request_allocation.bind(i))
		stat_buttons.append(button)
	sidearm_button = make_hit()
	sidearm_button.tooltip_text = "Switch starting sidearm · Click or use ← / →"
	sidearm_button.pressed.connect(toggle_sidearm)
	resized.connect(relayout)
	relayout()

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
		stat_buttons[i].visible = page == "attributes"
		place(stat_buttons[i], box_at(.955,.405+i*.0305,.042,.025))
	sidearm_button.visible = page == "loadout"
	place(sidearm_button, sidearm_rect())
	queue_redraw()

func sidearm_rect() -> Rect2:
	return box_at(.598,.177,.159,.048)

func toggle_sidearm() -> void:
	if page != "loadout":
		return
	use_revolver = not use_revolver
	queue_redraw()

func select(index: int) -> void:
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
	page = next
	relayout()
	page_changed.emit(page)

func choose_category(index: int) -> void:
	category = clampi(index,0,CATEGORIES.size()-1)
	journal_category_changed.emit(category)
	queue_redraw()

func request_allocation(index: int) -> void:
	if points > 0 and stats[index] < 100:
		allocate_requested.emit(index)

func set_character(values: Array[int], remaining: int, fields: Array) -> void:
	if values.size() == STATS.size():
		stats.assign(values)
	points = maxi(0,remaining)
	if fields.size() == dossier.size():
		dossier.assign(fields)
	queue_redraw()

func set_journal_entry(index: int, entry: String) -> void:
	journal_entries[index] = entry
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_UP: select(selection-1)
		KEY_DOWN: select(selection+1)
		KEY_LEFT, KEY_RIGHT:
			if page != "loadout":
				return
			toggle_sidearm()
		KEY_ENTER, KEY_KP_ENTER: activate(selection)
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
	var row := menu_rect(selection)
	draw_rect(row,Color(1,.03,.15,.065+.025*sin(clock*2.0)))
	var rose_size := Vector2(panel.size.x*.068,panel.size.x*.068*40.0/96.0)
	var center := Vector2(row.position.x+rose_size.x*.30,row.get_center().y)
	var glow := .5+.12*sin(clock*2.4)
	for offset in [Vector2(-2,0),Vector2(2,0),Vector2(0,-2),Vector2(0,2)]:
		draw_texture_rect(ROSE,Rect2(center-rose_size*.5+offset,rose_size),false,Color(1,.12,.23,glow*.32))
	draw_texture_rect(ROSE,Rect2(center-rose_size*.5,rose_size),false)
	if missing:
		draw_string(font,Vector2(12,size.y-12),"Preparation preview: install approved PNGs to enable artwork.",-1,-1,13,Color("#e8c9aa"))

func menu_rect(index: int) -> Rect2:
	var spec: Dictionary = PAGES[page]
	var height := .027 if page == "loadout" else .031
	return box_at(spec.x,float(spec.rows[index])-height*.5,spec.right-spec.x,height)

func draw_attributes() -> void:
	var text_size := maxi(10,int(panel.size.y*.013))
	for i in range(stats.size()):
		var y := .409+i*.0305
		var bar := box_at(.555,y,.394,.012)
		draw_rect(bar,Color("#301b25"))
		draw_rect(Rect2(bar.position,Vector2(bar.size.x*clampf(stats[i]/100.0,0,1),bar.size.y)),Color("#ad2943"))
		if not current_art:
			draw_string(font,box_at(.25,y,.01,.01).position,STATS[i],-1,-1,text_size,Color("#e8d0ba"))
		draw_string(font,Vector2(bar.end.x-28,bar.position.y+bar.size.y),str(stats[i]),-1,-1,text_size,Color("#f4e0cf"))
		if points > 0 and stats[i] < 100:
			draw_string(font,Vector2(bar.end.x+4,bar.end.y),"+",-1,-1,text_size,Color("#ff657e"))
	for i in range(dossier.size()):
		draw_string(font,box_at(.719,.178+i*.0226,0,0).position,str(dossier[i]),-1,panel.size.x*.23,text_size,Color("#ead1bb"))
	draw_string(font,box_at(.885,.734,0,0).position,str(points),-1,-1,text_size,Color("#ead1bb"))

func draw_journal() -> void:
	var row := box_at(.23,.195+category*.065,.24,.054)
	draw_rect(row,Color(1,.02,.16,.1))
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
