extends RefCounted
# Preserve arcade health and inventory across chapter scene changes.
const SAVE_KEY := "pineridge_chapter_state"
const PREP_KEY := "pineridge_prepared_run"
const CONTINUE_SCENE_KEY := "pineridge_continue_scene"
const RUN_START_KEY := "pineridge_run_start"
const FIRST_SCREEN := "res://scenes/upper_ridge.tscn"
const TITLE_SCENE := "res://scenes/title_screen.tscn"
const DECAL_KEY := "pineridge_chapter_decals"
const OUTCOME_KEY := "pineridge_optional_outcomes"

static func snapshot(battle: Node) -> Dictionary:
	return {
		"hp":int(battle.player_hp),
		"exertion":float(battle.exertion),
		"profile":battle.profile.snapshot(),
		"rounds":battle.rounds.duplicate(),
		"spares":battle.spares.duplicate(),
		"unlocked":battle.unlocked.duplicate(),
		"slot":int(battle.slot),
		"missing_guns":battle.missing_guns.duplicate(),
		"looter_takedowns":int(battle.looter_takedowns),
		"inventory":battle.inventory.snapshot(),
		"optional_outcomes": optional_outcomes(battle.get_tree()),
		"prerender_idle":bool(battle.avatar.get("prerender_idle")) if is_instance_valid(battle.avatar) else false
	}

static func optional_outcomes(tree: SceneTree) -> Dictionary:
	if tree == null:
		return {}
	var records: Dictionary = tree.root.get_meta(OUTCOME_KEY, {})
	return records.duplicate(true)

static func restore_outcomes(tree: SceneTree, data: Dictionary) -> void:
	var records: Dictionary = data.get("optional_outcomes", {})
	if records.is_empty():
		if tree.root.has_meta(OUTCOME_KEY):
			tree.root.remove_meta(OUTCOME_KEY)
	else:
		tree.root.set_meta(OUTCOME_KEY, records.duplicate(true))

static func store(tree: SceneTree, battle: Node) -> void:
	tree.root.set_meta(SAVE_KEY, snapshot(battle))

static func restore(tree: SceneTree, battle: Node) -> void:
	if not tree.root.has_meta(SAVE_KEY):
		return
	var saved: Dictionary=tree.root.get_meta(SAVE_KEY)
	if saved.has("optional_outcomes"):
		restore_outcomes(tree, saved)
	battle.profile.restore(saved.get("profile", {}))
	battle.player_hp=clampi(int(saved.get("hp",3)),0,3)
	if is_instance_valid(battle.avatar):
		battle.avatar.set("prerender_idle", bool(saved.get("prerender_idle", false)))
		battle.avatar.queue_redraw()
	battle.exertion = clampf(float(saved.get("exertion", 0.0)), 0.0, 1.0)
	battle.looter_takedowns = maxi(0, int(saved.get("looter_takedowns", 0)))
	var ammo: Array=saved.get("rounds",[])
	var unlocked: Array=saved.get("unlocked",[])
	for i in range(battle.KIT.size()):
		if ammo.size()>i:
			battle.rounds[i]=clampi(int(ammo[i]),0,int(battle.KIT[i]["size"]))
		if unlocked.size()>i:
			battle.unlocked[i]=bool(unlocked[i])
	battle.slot=clampi(int(saved.get("slot",0)),0,battle.KIT.size()-1)
	battle.missing_guns.assign(saved.get("missing_guns", []))
	if not bool(battle.unlocked[battle.slot]):
		battle.slot=0
	if saved.has("inventory"):
		battle.inventory.restore(saved["inventory"])
		if not saved["inventory"].get("magazines_in_grid", false):
			battle.inventory.import_legacy_reserves(saved.get("spares", []), battle.unlocked)
	for i in range(battle.unlocked.size()):
		if battle.unlocked[i]:
			battle.inventory.unlock_quick(i)
	if is_instance_valid(battle.held_visual):
		battle.held_visual.choose_slot(battle.slot)
		battle.held_visual.sync_ammo(battle.rounds[battle.slot])
	battle.update_hud()

static func stage_decals(tree: SceneTree, chapter: String) -> Array[Dictionary]:
	var by_chapter: Dictionary = tree.root.get_meta(DECAL_KEY, {})
	if not by_chapter.has(chapter):
		var decals: Array[Dictionary] = []
		by_chapter[chapter] = decals
		tree.root.set_meta(DECAL_KEY, by_chapter)
	return by_chapter[chapter]

static func clear_stage_decals(tree: SceneTree, chapter: String) -> void:
	if tree.root.has_meta(DECAL_KEY):
		var by_chapter: Dictionary = tree.root.get_meta(DECAL_KEY)
		by_chapter.erase(chapter)

static func reset(tree: SceneTree) -> void:
	for key in [SAVE_KEY, DECAL_KEY, PREP_KEY, CONTINUE_SCENE_KEY, RUN_START_KEY, OUTCOME_KEY]:
		if tree.root.has_meta(key):
			tree.root.remove_meta(key)

static func apply_preparation(tree: SceneTree, battle: Node) -> void:
	if not tree.root.has_meta(PREP_KEY):
		return
	var prepared: Dictionary = tree.root.get_meta(PREP_KEY)
	tree.root.remove_meta(PREP_KEY)
	battle.profile.restore(prepared.profile)
	if is_instance_valid(battle.avatar):
		battle.avatar.set("prerender_idle", bool(prepared.get("prerender_idle", false)))
		battle.avatar.queue_redraw()
	if prepared.revolver:
		battle.start_with_revolver()
	tree.root.set_meta(CONTINUE_SCENE_KEY, FIRST_SCREEN)
	store(tree, battle)

static func preserve_run_start(tree: SceneTree, entry: Dictionary) -> void:
	if not tree.root.has_meta(RUN_START_KEY):
		tree.root.set_meta(RUN_START_KEY, entry.duplicate(true))

static func set_screen_entry(tree: SceneTree, path: String, entry: Dictionary) -> void:
	tree.root.set_meta(CONTINUE_SCENE_KEY, path)
	tree.root.set_meta(SAVE_KEY, entry.duplicate(true))
	restore_outcomes(tree, entry)
