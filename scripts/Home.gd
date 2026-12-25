extends Control

## Home: out-of-run main menu. Persistent character, talent tree, gear, maps.

const UI := preload("res://scripts/Ui.gd")
const SKIN := preload("res://scripts/Skin.gd")
const SAVE := preload("res://scripts/Save.gd")
const ITEMS := preload("res://scripts/Items.gd")
const GEMS := preload("res://scripts/Gems.gd")
const PROFILE_SCRIPT := preload("res://scripts/Profile.gd")
const BAG_SCRIPT := preload("res://scripts/BagPanel.gd")
const CUR_SCRIPT := preload("res://scripts/CurrencyPanel.gd")
const TREE_SCRIPT := preload("res://scripts/TalentTree.gd")
const PANTHEON_SCRIPT := preload("res://scripts/PantheonPanel.gd")
const ATLAS_SCRIPT := preload("res://scripts/AtlasPanel.gd")
const ATREE := preload("res://scripts/AtlasTree.gd")
const CARDPANEL_SCRIPT := preload("res://scripts/CardPanel.gd")
const ASCEND_SCRIPT := preload("res://scripts/AscendPanel.gd")
const BENCH_SCRIPT := preload("res://scripts/CraftBenchPanel.gd")
const ASCEND := preload("res://scripts/Ascend.gd")
const MAPS := preload("res://scripts/Maps.gd")
const GEMSHOP_SCRIPT := preload("res://scripts/GemShopPanel.gd")
const GEMBAG_SCRIPT := preload("res://scripts/GemBagPanel.gd")
const CLASSPICK_SCRIPT := preload("res://scripts/ClassPickPanel.gd")
const CLASSES := preload("res://scripts/Classes.gd")
const TALENT := preload("res://scripts/Talent.gd")

const BTN_X := 776.0
const BTN_W := 448.0
const BTN_H := 62.0
const BTN_Y0 := 118.0
const BTN_GAP := 45.0
const BTN_H_USE := 43.0
const BTN_COUNT := 13

const CARD := Rect2(60, 160, 660, 450)
const TITLE := Rect2(60, 60, 900, 72)
const STATS_PANEL := Rect2(60, 160, 1160, 478)

var data: Dictionary = {}
var profile = null
var mode := ""
var hint_text := ""
var hint_timer := 0.0
var hover_btn := -1

var panel_layer: CanvasLayer = null
var bag = null
var cur_layer: CanvasLayer = null
var cur = null
var tree_layer: CanvasLayer = null
var tree = null
var pan_layer: CanvasLayer = null
var pan = null
var atlas_layer: CanvasLayer = null
var card_layer: CanvasLayer = null
var card = null
var atlas = null
var asc_layer: CanvasLayer = null
var asc = null
var bench_layer: CanvasLayer = null
var bench = null
var gem_layer: CanvasLayer = null
var gem = null
var gebag_layer: CanvasLayer = null
var gebag = null
var class_layer: CanvasLayer = null
var classpick = null

var card_clip := ""

func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	data = SAVE.load_data()
	_build_profile()
	_build_layers()
	# v13：没有职业的老存档，先选出身
	if str(data.get("class_id", "")) == "":
		open_class_pick()
	queue_redraw()

func _build_profile() -> void:
	profile = PROFILE_SCRIPT.new()
	profile.name = "Profile"
	add_child(profile)
	profile.position = Vector2.ZERO
	var eq = data.get("equipment", {})
	if typeof(eq) == TYPE_DICTIONARY:
		profile.equipment = eq
	var st = data.get("stash", [])
	if typeof(st) == TYPE_ARRAY:
		profile.stash = st
	var cur = data.get("currency", {})
	if typeof(cur) == TYPE_DICTIONARY:
		profile.currency = cur
	var ps = data.get("passives", {})
	if typeof(ps) == TYPE_DICTIONARY:
		profile.passives = ps
	profile.passive_points = int(data.get("talent_points", 0))
	# v13 迁移：旧 17 节点天赋盘的 id 已不存在，清掉并把点数退回
	var stale_pass: Array = []
	for pid in profile.passives.keys():
		if not TALENT.has(str(pid)):
			stale_pass.append(str(pid))
	for pid in stale_pass:
		profile.passives.erase(pid)
		profile.passive_points += 1
	# v15 迁移：旧 12 节点图鉴换成 29 节点图鉴天赋盘，不存在的 id 清掉并退点
	var atlas_owned = data.get("atlas", {})
	if typeof(atlas_owned) == TYPE_DICTIONARY:
		var refund := ATREE.migrate(atlas_owned)
		atlas_owned["core"] = true
		data["atlas"] = atlas_owned
		if refund > 0:
			data["atlas_points"] = int(data.get("atlas_points", 0)) + refund
	profile.host = self
	profile.active_skill = str(data.get("active_skill", GEMS.START_SKILL))
	var sup = data.get("supports", [])
	if typeof(sup) == TYPE_ARRAY:
		profile.supports = sup
	var slv = data.get("support_levels", {})
	if typeof(slv) == TYPE_DICTIONARY:
		profile.support_levels = slv
	for sid in profile.supports:
		if int(profile.support_levels.get(str(sid), 0)) <= 0:
			profile.support_levels[str(sid)] = 1
	var oa2 = data.get("owned_actives", ["bolt"])
	if typeof(oa2) == TYPE_ARRAY:
		profile.owned_actives = oa2
	var osup = data.get("owned_supports", [])
	if typeof(osup) == TYPE_ARRAY:
		profile.owned_supports = osup
	var au = data.get("auras", [])
	if typeof(au) == TYPE_ARRAY:
		profile.auras = au
	var oa = data.get("owned_auras", [])
	if typeof(oa) == TYPE_ARRAY:
		profile.owned_auras = oa
	var oc = data.get("owned_curses", [])
	if typeof(oc) == TYPE_ARRAY:
		profile.owned_curses = oc
	var ec = data.get("equipped_curses", [])
	if typeof(ec) == TYPE_ARRAY:
		profile.equipped_curses = ec
	var os2 = data.get("owned_summons", [])
	if typeof(os2) == TYPE_ARRAY:
		profile.owned_summons = os2
	var es = data.get("equipped_summons", [])
	if typeof(es) == TYPE_ARRAY:
		profile.equipped_summons = es
	profile.gem_level = int(data.get("gem_level", 1))
	profile.gem_quality = clampi(int(data.get("gem_quality", 0)), 0, 20)
	profile.pantheon_main = str(data.get("pantheon_main", ""))
	profile.pantheon_sub = str(data.get("pantheon_sub", ""))
	profile.ascend_ids = ASCEND.owned_ids(data)
	profile.class_id = str(data.get("class_id", ""))
	profile.recalc_equipment()

	if profile.equipment.is_empty():
		var starter: Dictionary = ITEMS.make_item("weapon", 0, 5)
		profile.equipment["weapon"] = starter
		profile.recalc_equipment()

func _build_layers() -> void:
	tree_layer = CanvasLayer.new()
	tree_layer.layer = 5
	tree_layer.visible = false
	add_child(tree_layer)
	tree = TREE_SCRIPT.new()
	tree.game = self
	tree_layer.add_child(tree)

	panel_layer = CanvasLayer.new()
	panel_layer.layer = 6
	panel_layer.visible = false
	add_child(panel_layer)
	bag = BAG_SCRIPT.new()
	bag.game = self
	panel_layer.add_child(bag)

	cur_layer = CanvasLayer.new()
	cur_layer.layer = 6
	cur_layer.visible = false
	add_child(cur_layer)
	cur = CUR_SCRIPT.new()
	cur.game = self
	cur_layer.add_child(cur)

	pan_layer = CanvasLayer.new()
	pan_layer.layer = 6
	pan_layer.visible = false
	add_child(pan_layer)
	pan = PANTHEON_SCRIPT.new()
	pan.game = self
	pan_layer.add_child(pan)

	atlas_layer = CanvasLayer.new()
	atlas_layer.layer = 6
	atlas_layer.visible = false
	add_child(atlas_layer)
	atlas = ATLAS_SCRIPT.new()
	atlas.game = self
	atlas_layer.add_child(atlas)

	card_layer = CanvasLayer.new()
	card_layer.layer = 6
	card_layer.visible = false
	add_child(card_layer)
	card = CARDPANEL_SCRIPT.new()
	card.game = self
	card.profile = profile
	card_layer.add_child(card)

	asc_layer = CanvasLayer.new()
	asc_layer.layer = 6
	asc_layer.visible = false
	add_child(asc_layer)
	asc = ASCEND_SCRIPT.new()
	asc.game = self
	asc_layer.add_child(asc)

	bench_layer = CanvasLayer.new()
	bench_layer.layer = 6
	bench_layer.visible = false
	add_child(bench_layer)
	bench = BENCH_SCRIPT.new()
	bench.game = self
	bench.player = profile
	bench_layer.add_child(bench)

	gem_layer = CanvasLayer.new()
	gem_layer.layer = 6
	gem_layer.visible = false
	add_child(gem_layer)
	gem = GEMSHOP_SCRIPT.new()
	gem.game = self
	gem.player = profile
	gem_layer.add_child(gem)

	class_layer = CanvasLayer.new()
	class_layer.layer = 8
	class_layer.visible = false
	add_child(class_layer)
	classpick = CLASSPICK_SCRIPT.new()
	classpick.game = self
	class_layer.add_child(classpick)

	gebag_layer = CanvasLayer.new()
	gebag_layer.layer = 6
	gebag_layer.visible = false
	add_child(gebag_layer)
	gebag = GEMBAG_SCRIPT.new()
	gebag.game = self
	gebag.player = profile
	gebag_layer.add_child(gebag)

# ---------------------------------------------------------------- persistence

func collect_data() -> Dictionary:
	var d := data
	d["equipment"] = profile.equipment
	d["stash"] = profile.stash
	d["currency"] = profile.currency
	d["passives"] = profile.passives
	d["talent_points"] = profile.passive_points
	d["class_id"] = profile.class_id
	d["active_skill"] = str(profile.active_skill)
	d["owned_actives"] = profile.owned_actives
	d["owned_supports"] = profile.owned_supports
	d["auras"] = profile.auras
	d["owned_auras"] = profile.owned_auras
	d["equipped_curses"] = profile.equipped_curses
	d["owned_curses"] = profile.owned_curses
	d["equipped_summons"] = profile.equipped_summons
	d["owned_summons"] = profile.owned_summons
	d["supports"] = profile.supports
	d["support_levels"] = profile.support_levels
	d["gem_level"] = profile.gem_level
	d["gem_quality"] = profile.gem_quality
	d["pantheon_main"] = str(d.get("pantheon_main", ""))
	d["pantheon_sub"] = str(d.get("pantheon_sub", ""))
	d["ascend"] = ASCEND.owned_ids(d)
	d["ascend_points"] = int(d.get("ascend_points", 0))
	return d

func save_now() -> void:
	data = collect_data()
	SAVE.write_data(data)

# ---------------------------------------------------------------- popups (shared api)

func spawn_popup(text: String, _pos: Vector2, _tint: Color, _size: int = 24) -> void:
	hint_text = text
	hint_timer = 1.6
	queue_redraw()

func open_bag() -> void:
	bag.player = profile
	mode = ""
	tree_layer.visible = false
	cur_layer.visible = false
	pan_layer.visible = false
	atlas_layer.visible = false
	asc_layer.visible = false
	bench_layer.visible = false
	asc_layer.visible = false
	bench_layer.visible = false
	panel_layer.visible = true
	bag.refresh()

func open_currency() -> void:
	cur.player = profile
	mode = ""
	tree_layer.visible = false
	panel_layer.visible = false
	pan_layer.visible = false
	atlas_layer.visible = false
	cur_layer.visible = true
	cur.refresh()

func close_panel() -> void:
	panel_layer.visible = false
	cur_layer.visible = false
	pan_layer.visible = false
	atlas_layer.visible = false
	save_now()
	queue_redraw()

func open_panel() -> void:
	open_bag()

func add_coin(amount: int) -> void:
	data["gold"] = int(data.get("gold", 0)) + maxi(0, amount)
	queue_redraw()

func open_tree() -> void:
	tree.player = profile
	mode = ""
	panel_layer.visible = false
	cur_layer.visible = false
	pan_layer.visible = false
	atlas_layer.visible = false
	tree_layer.visible = true
	tree.refresh()

func open_pantheon() -> void:
	mode = ""
	panel_layer.visible = false
	cur_layer.visible = false
	tree_layer.visible = false
	atlas_layer.visible = false
	pan_layer.visible = true
	pan.refresh()

func close_pantheon() -> void:
	pan_layer.visible = false
	save_now()
	queue_redraw()

func open_atlas() -> void:
	mode = ""
	panel_layer.visible = false
	cur_layer.visible = false
	tree_layer.visible = false
	pan_layer.visible = false
	atlas_layer.visible = true
	atlas.refresh()

func open_ascend() -> void:
	mode = ""
	_hide_all_panels()
	asc_layer.visible = true
	asc.refresh()

func close_ascend() -> void:
	asc_layer.visible = false
	save_now()
	queue_redraw()

func open_gem_shop() -> void:
	mode = ""
	_hide_all_panels()
	gem.player = profile
	gem.refresh()
	gem_layer.visible = true

func close_gem_shop() -> void:
	gem_layer.visible = false
	save_now()
	queue_redraw()

func open_class_pick() -> void:
	mode = ""
	_hide_all_panels()
	class_layer.visible = true

func pick_class(cid: String) -> void:
	var cls: Dictionary = CLASSES.get_def(cid)
	if cls.is_empty():
		return
	data["class_id"] = cid
	profile.class_id = cid
	profile.choose_class(cid)
	# 起手技能石
	var skill := str(cls["skill"])
	if not profile.owned_actives.has(skill):
		profile.owned_actives.append(skill)
	var keep: Array = []
	for s2 in profile.supports:
		if GEMS.fits(skill, str(s2)):
			keep.append(s2)
	profile.supports = keep
	profile.active_skill = skill
	data["active_skill"] = skill
	data["owned_actives"] = profile.owned_actives
	data["supports"] = profile.supports
	data["passives"] = profile.passives
	class_layer.visible = false
	save_now()
	queue_redraw()

func open_gem_bag() -> void:
	mode = ""
	_hide_all_panels()
	gebag.player = profile
	gebag.refresh()
	gebag_layer.visible = true

func close_gem_bag() -> void:
	gebag_layer.visible = false
	save_now()
	queue_redraw()

func _map_card_rect(i: int) -> Rect2:
	var col := i % 4
	var row := i / 4
	return Rect2(Vector2(100.0 + float(col) * 285.0, 234.0 + float(row) * 92.0), Vector2(268, 84))

const MAP_ACT := {
	"alchemy": Rect2(100, 528, 250, 48),
	"chaos": Rect2(370, 528, 250, 48),
	"chisel": Rect2(640, 528, 250, 48),
	"sextant": Rect2(910, 528, 250, 48),
}
const MAP_ENTER := Rect2(866, 192, 176, 40)

func open_bench() -> void:
	mode = ""
	_hide_all_panels()
	bench.player = profile
	bench_layer.visible = true
	bench.refresh()

func close_bench() -> void:
	bench_layer.visible = false
	save_now()
	queue_redraw()

func start_trial() -> void:
	save_now()
	data["run_mode"] = "trial"
	SAVE.write_data(data)
	get_tree().change_scene_to_file("res://Main.tscn")

func _hide_all_panels() -> void:
	panel_layer.visible = false
	cur_layer.visible = false
	tree_layer.visible = false
	pan_layer.visible = false
	atlas_layer.visible = false
	if asc_layer != null:
		asc_layer.visible = false
	if bench_layer != null:
		bench_layer.visible = false
	if gem_layer != null:
		gem_layer.visible = false
	if gebag_layer != null:
		gebag_layer.visible = false
	if card_layer != null:
		card_layer.visible = false
	if class_layer != null and str(data.get("class_id", "")) != "":
		class_layer.visible = false

func open_cards() -> void:
	mode = ""
	_hide_all_panels()
	if card != null:
		card.profile = profile
	card_layer.visible = true
	card.refresh()

func close_cards() -> void:
	card_layer.visible = false
	save_now()
	queue_redraw()

func close_atlas() -> void:
	atlas_layer.visible = false
	save_now()
	queue_redraw()

func close_tree() -> void:
	tree_layer.visible = false
	save_now()
	queue_redraw()

# ---------------------------------------------------------------- input

func _btn_rect(i: int) -> Rect2:
	return Rect2(Vector2(BTN_X, BTN_Y0 + float(i) * BTN_GAP), Vector2(BTN_W, BTN_H_USE))

func _gui_input(event: InputEvent) -> void:

	# 手机上一次手指点击会同时产生“触摸事件”和一颗系统合成的鼠标事件，两者都送到这里。
	# 辅助石 / 战术石是“切换”语义，处理两次就会装上又立刻卸下，所以要严格只吃一份：
	# 统一只认鼠标事件（桌面鼠标 + 系统为触摸合成的鼠标），丢弃原生触摸事件。
	if event is InputEventScreenTouch:
		return
	if event is InputEventMouseMotion:
		var m: Vector2 = make_input_local(event).position
		var found := -1
		for i in range(BTN_COUNT):
			if _btn_rect(i).has_point(m):
				found = i
		if found != hover_btn:
			hover_btn = found
			queue_redraw()
		return

	var pressed := false
	var pos := Vector2.ZERO
	if event is InputEventScreenTouch:
		pressed = event.pressed
		pos = make_input_local(event).position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		pos = make_input_local(event).position
	if not pressed:
		return

	if mode == "stats" or mode == "maps" or mode == "wipe":
		_handle_panel_click(pos)
		return

	for i in range(BTN_COUNT):
		if _btn_rect(i).has_point(pos):
			_press(i)
			return

func _press(index: int) -> void:
	if index != 9:
		gem_layer.visible = false
	if index != 8:
		gebag_layer.visible = false
	match index:
		0:
			_start_run()
		1:
			mode = "stats"
		2:
			open_tree()
		3:
			open_pantheon()
		4:
			open_atlas()
		5:
			open_ascend()
		6:
			open_bag()
		7:
			open_currency()
		8:
			open_gem_bag()
		9:
			open_gem_shop()
		10:
			open_cards()
		11:
			mode = "maps"
		12:
			mode = "wipe"
	queue_redraw()

func _handle_panel_click(pos: Vector2) -> void:
	var close_rect := Rect2(1080, 176, 124, 46)
	if close_rect.has_point(pos):
		mode = ""
		queue_redraw()
		return

	if mode == "maps":
		var best := maxi(1, int(data.get("map_best", 1)))
		var ids: Array = MAPS.ids()
		var cur_id := str(data.get("selected_map", "ford"))
		for i in range(ids.size()):
			if _map_card_rect(i).has_point(pos):
				var mid: String = str(ids[i])
				if not MAPS.unlocked(mid, best):
					spawn_popup("先通关 T%d 才能进这里" % (MAPS.tier_of(mid) - 1), Vector2.ZERO, UI.C_RED, 18)
					return
				if mid == cur_id:
					_start_run()
				else:
					data["selected_map"] = mid
					save_now()
					queue_redraw()
				return
		if MAP_ENTER.has_point(pos):
			_start_run()
			return
		if MAP_ACT["alchemy"].has_point(pos):
			_map_use("alchemy")
			return
		if MAP_ACT["chaos"].has_point(pos):
			_map_use("chaos")
			return
		if MAP_ACT["chisel"].has_point(pos):
			_map_use("chisel")
			return
		if MAP_ACT["sextant"].has_point(pos):
			_map_use("sextant")
			return
		return

	if mode == "wipe":
		var yes := Rect2(430, 430, 200, 62)
		var no := Rect2(660, 430, 200, 62)
		if yes.has_point(pos):
			SAVE.wipe()
			data = SAVE.default_data()
			profile.equipment.clear()
			profile.stash.clear()
			profile.currency.clear()
			profile.passives.clear()
			profile.passive_points = 0
			profile.pantheon_main = ""
			profile.pantheon_sub = ""
			profile.ascend_ids = []
			profile.class_id = ""
			_build_profile()
			mode = ""
			hint_text = "存档已清空"
			hint_timer = 2.0
			open_class_pick()
			queue_redraw()
		elif no.has_point(pos):
			mode = ""
			queue_redraw()

func _start_run() -> void:
	save_now()
	data["run_mode"] = "normal"
	if not MAPS.ids().has(str(data.get("selected_map", ""))):
		data["selected_map"] = "ford"
	SAVE.write_data(data)
	get_tree().change_scene_to_file("res://Main.tscn")

# ---------------------------------------------------------------- draw

func _process(delta: float) -> void:
	if hint_timer > 0.0:
		hint_timer = maxf(0.0, hint_timer - delta)
		queue_redraw()

func _draw() -> void:
	var view := Rect2(Vector2.ZERO, Vector2(1280, 720))
	SKIN.backdrop(self, view)
	SKIN.grid(self, view, 56.0, Color(0.10, 0.16, 0.27, 0.26))
	SKIN.glow(self, Vector2(1310, -90), 420.0, Color(0.16, 0.46, 0.92))
	SKIN.glow(self, Vector2(30, 740), 380.0, Color(0.46, 0.20, 0.66))
	SKIN.glow(self, Vector2(640, 380), 520.0, Color(0.10, 0.22, 0.44))

	SKIN.slab(self, Rect2(TITLE.position.x, TITLE.position.y + 8, 6, 44), 3.0, UI.C_GOLD)
	SKIN.title(self, Vector2(TITLE.position.x + 20, TITLE.position.y + 46), "EMBER DUNGEON", 46, UI.C_GOLD)
	SKIN.title(self, Vector2(TITLE.position.x + 560, TITLE.position.y + 42), "余烬地牢", 30, UI.C_BLUE)
	draw_string(UI.FONT, Vector2(TITLE.position.x + 22, TITLE.position.y + 80), "永久人物 · 局内成长 · 天赋独立", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.C_DIM)
	SKIN.divider(self, Vector2(60, 151), Vector2(1220, 151), Color(0.42, 0.70, 1.0, 0.55))

	_draw_char_card()
	_draw_buttons()

	var foot := "自选地图进入 · 技能全靠宝石与辅助石组合 · 永久等级与装备通货天赋都保留"
	if hint_timer > 0.0 and hint_text != "":
		foot = hint_text
	SKIN.divider(self, Vector2(60, 648), Vector2(1220, 648), Color(0.35, 0.55, 0.80, 0.40))
	draw_string(UI.FONT, Vector2(60, 676), foot, HORIZONTAL_ALIGNMENT_LEFT, 1160, 18, Color(0.58, 0.72, 0.90))

	if mode != "":
		_draw_sub_panel()

func _draw_char_card() -> void:
	SKIN.shadow(self, CARD, 14.0, 0.9)
	SKIN.panel(self, CARD, 14.0, Color(0.30, 0.54, 0.86, 0.70), 1.8)
	SKIN.slab(self, Rect2(CARD.position.x + 16, CARD.position.y + 14, CARD.size.x - 32, 2), 1.0, Color(0.50, 0.78, 1.0, 0.32))

	var lv := int(data.get("char_level", 1))
	var xp := int(data.get("char_xp", 0))
	var need := int(data.get("char_xp_next", 20))
	var gold := int(data.get("gold", 0))
	var best := int(data.get("best_tier", 1))
	var kills := int(data.get("kills", 0))
	var runs := int(data.get("runs", 0))

	var cname := CLASSES.class_name_of(profile.class_id)
	draw_string(UI.FONT, Vector2(CARD.position.x + 28, CARD.position.y + 42), "永久角色 · %s" % cname, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UI.C_DIM)
	draw_string(UI.FONT, Vector2(CARD.position.x + 300, CARD.position.y + 42), "力 %d　敏 %d　智 %d" % [14 + profile.pas_str, 14 + profile.pas_dex, 14 + profile.pas_int], HORIZONTAL_ALIGNMENT_LEFT, 340, 16, Color(0.62, 0.80, 1.0))
	draw_string(UI.FONT, Vector2(CARD.position.x + 28, CARD.position.y + 106), "Lv %d" % lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 52, UI.C_TEXT)

	var add_hp := SAVE.char_hp_bonus(lv)
	var add_dmg := SAVE.char_damage_bonus(lv) * 100.0
	draw_string(UI.FONT, Vector2(CARD.position.x + 220, CARD.position.y + 78), "生命 +%d" % int(round(add_hp)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UI.C_GREEN)
	draw_string(UI.FONT, Vector2(CARD.position.x + 220, CARD.position.y + 108), "伤害 +%d%%" % int(round(add_dmg)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.7, 0.45))

	var bar_x := CARD.position.x + 28
	var bar_y := CARD.position.y + 132
	var bar_w := 400.0
	var ratio := clampf(float(xp) / float(maxi(1, need)), 0.0, 1.0)
	SKIN.bar(self, Rect2(bar_x, bar_y, bar_w, 14), ratio, Color(0.30, 0.72, 1.0), Color(0.09, 0.12, 0.19, 0.95), 7.0)
	draw_string(UI.FONT, Vector2(bar_x, bar_y + 40), "经验 %d / %d" % [xp, need], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UI.C_DIM)

	var rows := [
		["金币", "%d" % gold],
		["最高通关", "T%d" % maxi(best, int(data.get("map_best", 1)))],
		["总击杀", "%d" % kills],
		["出战次数", "%d" % runs],
	]
	for i in range(rows.size()):
		var row: Array = rows[i]
		var ry := CARD.position.y + 216.0 + float(i / 2) * 78.0
		var rx := CARD.position.x + 28.0 + float(i % 2) * 300.0
		var cell := Rect2(rx - 12, ry - 26, 280, 66)
		SKIN.slab(self, cell, 9.0, Color(0.10, 0.15, 0.24, 0.70), Color(0.24, 0.38, 0.56, 0.45), 1.0)
		draw_string(UI.FONT, Vector2(rx, ry), str(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UI.C_DIM)
		draw_string(UI.FONT, Vector2(rx, ry + 34), str(row[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, UI.C_TEXT)

	var sup_text := "无"
	if not profile.supports.is_empty():
		var bits: Array = []
		for s in profile.supports:
			bits.append("%s%d" % [GEMS.support_name(str(s)), int(profile.support_lv(str(s)))])
		sup_text = "·".join(bits)
	var act_id := str(data.get("active_skill", "bolt"))
	var q_now := int(data.get("gem_quality", 0))
	var qinfo := GEMS.quality_info(act_id, q_now)
	draw_string(UI.FONT, Vector2(CARD.position.x + 28, CARD.position.y + 380), "主技能 %s Lv%d 品质%d%%　辅助 %s" % [
		GEMS.active_name(act_id), int(data.get("gem_level", 1)), q_now, sup_text,
	], HORIZONTAL_ALIGNMENT_LEFT, 600, 17, Color(0.6, 0.85, 1.0))
	if q_now > 0:
		draw_string(UI.FONT, Vector2(CARD.position.x + 28, CARD.position.y + 404), "品质词条：%s" % str(qinfo["text"]), HORIZONTAL_ALIGNMENT_LEFT, 620, 16, UI.C_GOLD)
	draw_string(UI.FONT, Vector2(CARD.position.x + 28, CARD.position.y + 428), "天赋点 %d · 装备 %d · 光环 %d 诅咒 %d 随从 %d · 背包 %d/%d" % [
		int(data.get("talent_points", 0)), profile.equipment.size(), profile.auras.size(),
		profile.equipped_curses.size(), profile.equipped_summons.size(), profile.stash.size(), ITEMS.STASH_CAP,
	], HORIZONTAL_ALIGNMENT_LEFT, 620, 17, UI.C_DIM)

func _draw_buttons() -> void:
	var labels := ["开始冒险", "人物属性", "天赋树", "万神殿", "图鉴天赋", "升华", "背包", "通货与做装", "宝石背包", "宝石商人", "命运卡", "选择地图", "清空存档"]
	var colors := [UI.C_GOLD, UI.C_BLUE, Color(0.75, 0.55, 1.0), Color(0.92, 0.78, 0.45), Color(0.55, 0.90, 1.0), Color(1.0, 0.60, 0.36), Color(0.55, 0.9, 1.0), Color(1.0, 0.86, 0.4), Color(0.65, 0.82, 1.0), Color(0.60, 1.0, 0.85), Color(1.0, 0.75, 0.40), Color(0.75, 0.88, 1.0), Color(0.95, 0.40, 0.40)]
	for i in range(BTN_COUNT):
		var rect := _btn_rect(i)
		var col: Color = colors[i]
		SKIN.list_item(self, rect, col, hover_btn == i)
		draw_string(UI.FONT, Vector2(rect.position.x + 34, rect.position.y + 33), labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UI.C_TEXT if hover_btn != i else col)
		var right := ""
		match i:
			2:
				right = "%d 点" % int(data.get("talent_points", 0))
			3:
				if str(data.get("pantheon_main", "")) == "" and str(data.get("pantheon_sub", "")) == "":
					right = "未选"
				else:
					right = "已选"
			4:
				right = "%d 点" % int(data.get("atlas_points", 0))
			5:
				right = "升华 %d 点" % int(data.get("ascend_points", 0))
			6:
				right = "%d/%d" % [profile.stash.size(), ITEMS.STASH_CAP]
			7:
				right = "%d 种" % profile.currency.size()
			8:
				right = "%d 颗" % (profile.owned_actives.size() + profile.owned_supports.size() + profile.owned_auras.size() + profile.owned_curses.size() + profile.owned_summons.size())
			9:
				var all_gem: int = profile.owned_actives.size() + profile.owned_supports.size() + profile.owned_auras.size() + profile.owned_curses.size() + profile.owned_summons.size()
				right = "%d 颗" % all_gem
			10:
				var cm = data.get("cards", {})
				var kinds := 0
				if typeof(cm) == TYPE_DICTIONARY:
					for cid in cm.keys():
						if int(cm[cid]) > 0:
							kinds += 1
				right = "%d 种" % kinds
			11:
				right = "T%d %s" % [int(MAPS.tier_of(str(data.get("selected_map", "ford")))), MAPS.name_of(str(data.get("selected_map", "ford")))]
		if right != "":
			draw_string(UI.FONT, Vector2(rect.position.x + rect.size.x - 130, rect.position.y + 31), right, HORIZONTAL_ALIGNMENT_RIGHT, 110, 17, Color(col.r, col.g, col.b, 0.85))

func _draw_sub_panel() -> void:
	draw_rect(STATS_PANEL, Color(0.02, 0.035, 0.06, 1.0))
	draw_rect(STATS_PANEL, Color(0.30, 0.55, 0.85, 0.8), false, 2.0)

	draw_rect(Rect2(1080, 176, 124, 46), Color(0.10, 0.16, 0.28, 0.95))
	draw_rect(Rect2(1080, 176, 124, 46), Color(0.35, 0.65, 1.0, 0.6), false, 2.0)
	draw_string(UI.FONT, Vector2(1080, 208), "关闭", HORIZONTAL_ALIGNMENT_CENTER, 124, 20, UI.C_TEXT)

	if mode == "stats":
		_draw_stats()
	elif mode == "maps":
		_draw_map_panel()
	elif mode == "wipe":
		_draw_wipe()

func _draw_stats() -> void:
	var lv := int(data.get("char_level", 1))
	draw_string(UI.FONT, Vector2(100, 216), "人物属性", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, UI.C_GOLD)

	var bonus: Dictionary = profile.equip_bonus
	var left := [
		["永久等级", "Lv %d" % lv],
		["生命加成", "+%d" % int(round(SAVE.char_hp_bonus(lv)))],
		["伤害加成", "+%d%%" % int(round(SAVE.char_damage_bonus(lv) * 100.0))],
		["已点亮天赋", "%d 个" % profile.passives.size()],
		["可用天赋点", "%d 点" % profile.passive_points],
		["升华", ASCEND.summary(data)],
	]
	for i in range(left.size()):
		var row: Array = left[i]
		var y := 274.0 + float(i) * 50.0
		draw_string(UI.FONT, Vector2(100, y), str(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UI.C_DIM)
		draw_string(UI.FONT, Vector2(330, y), str(row[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, UI.C_TEXT)

	var gear := [
		["装备伤害", "+%d%%" % int(round(float(bonus.get("damage_pct", 0.0))))],
		["装备生命", "+%d" % int(round(float(bonus.get("life_add", 0.0))))],
		["攻击速度", "+%d%%" % int(round(float(bonus.get("cast_pct", 0.0))))],
		["暴击率", "+%d%%" % int(round(float(bonus.get("crit_add", 0.0))))],
		["暴击伤害", "+%d%%" % int(round(float(bonus.get("critmult_add", 0.0))))],
		["减伤", "-%d%%" % int(round(float(bonus.get("armour_add", 0.0)) + float(bonus.get("res_add", 0.0)) / 3.0))],
	]
	for i in range(gear.size()):
		var row2: Array = gear[i]
		var y2 := 274.0 + float(i) * 50.0
		draw_string(UI.FONT, Vector2(640, y2), str(row2[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UI.C_DIM)
		draw_string(UI.FONT, Vector2(880, y2), str(row2[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, UI.C_TEXT)

	draw_string(UI.FONT, Vector2(100, 560), "没有局内等级和三选一：变强靠技能宝石、辅助石和装备；永久等级仍靠出战结算累积。", HORIZONTAL_ALIGNMENT_LEFT, 1040, 17, UI.C_DIM)

# ---------------------------------------------------------------- map items (v14)

func _map_state(id: String) -> Dictionary:
	var states = data.get("map_states", {})
	if typeof(states) != TYPE_DICTIONARY:
		states = {}
		data["map_states"] = states
	var st: Dictionary = MAPS.state_of(states, id)
	states[id] = st
	return st

func _have(cid: String) -> int:
	return int(profile.currency.get(cid, 0))

func _spend(cid: String) -> bool:
	var n := _have(cid)
	if n <= 0:
		return false
	profile.currency[cid] = n - 1
	return true

func _sextants() -> Array:
	var sx = data.get("sextants", [])
	if typeof(sx) != TYPE_ARRAY:
		sx = []
		data["sextants"] = sx
	return sx

func _map_use(kind: String) -> void:
	var id := str(data.get("selected_map", "ford"))
	var st := _map_state(id)
	var tier := MAPS.tier_of(id)
	var rarity := str(st.get("rarity", "normal"))
	var q := int(st.get("quality", 0))
	match kind:
		"alchemy":
			if _have("alchemy") <= 0:
				spawn_popup("没有点金石了", Vector2.ZERO, UI.C_RED, 18)
				return
			if rarity == "rare":
				spawn_popup("已经是黄图，要用混沌石重铸", Vector2.ZERO, UI.C_GOLD, 18)
				return
			_spend("alchemy")
			st["rarity"] = "rare"
			st["mods"] = MAPS.roll_mods(tier, 4)
			spawn_popup("点金成图：4 条词缀", Vector2.ZERO, UI.C_GOLD, 18)
		"chaos":
			if _have("chaos") <= 0:
				spawn_popup("没有混沌石了", Vector2.ZERO, UI.C_RED, 18)
				return
			if rarity != "rare":
				spawn_popup("先用点金石做成黄图", Vector2.ZERO, UI.C_GOLD, 18)
				return
			_spend("chaos")
			st["mods"] = MAPS.roll_mods(tier, 4)
			spawn_popup("混沌重铸：词缀已换", Vector2.ZERO, UI.C_GOLD, 18)
		"chisel":
			if _have("chisel") <= 0:
				spawn_popup("没有制图钉了", Vector2.ZERO, UI.C_RED, 18)
				return
			if q >= MAPS.MAX_QUALITY:
				spawn_popup("品质已满 20%", Vector2.ZERO, UI.C_GOLD, 18)
				return
			_spend("chisel")
			st["quality"] = mini(MAPS.MAX_QUALITY, q + 5)
			spawn_popup("地图品质 %d%%" % int(st["quality"]), Vector2.ZERO, UI.C_GREEN, 18)
		"sextant":
			if _have("sextant") <= 0:
				spawn_popup("没有六分仪了", Vector2.ZERO, UI.C_RED, 18)
				return
			var sx := _sextants()
			if sx.size() >= MAPS.MAX_SEXTANTS:
				spawn_popup("区域词缀已满 %d 条" % MAPS.MAX_SEXTANTS, Vector2.ZERO, UI.C_GOLD, 18)
				return
			_spend("sextant")
			var rolled := MAPS.roll_mods(tier, 1)
			if not rolled.is_empty():
				sx.append(rolled[0])
			spawn_popup("区域词缀 +1（对所有图生效）", Vector2.ZERO, Color(0.85, 0.70, 1.0), 18)
	data["map_states"] = data.get("map_states", {})
	save_now()
	queue_redraw()

func _draw_map_panel() -> void:
	draw_string(UI.FONT, Vector2(100, 216), "地图装置", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(1.0, 0.72, 0.35))
	var best := maxi(1, int(data.get("map_best", 1)))
	draw_string(UI.FONT, Vector2(300, 212), "最高已通关 T%d　·　点卡片选图，再点同一张进入" % best, HORIZONTAL_ALIGNMENT_LEFT, 550, 17, UI.C_DIM)

	# 进入按钮
	draw_rect(MAP_ENTER, Color(0.10, 0.20, 0.16, 0.95))
	draw_rect(MAP_ENTER, Color(0.45, 0.85, 0.60, 0.85), false, 2.0)
	draw_string(UI.FONT, Vector2(MAP_ENTER.position.x, MAP_ENTER.position.y + 27), "进入此图", HORIZONTAL_ALIGNMENT_CENTER, MAP_ENTER.size.x, 19, Color(0.75, 1.0, 0.85))

	var ids: Array = MAPS.ids()
	var cur_id := str(data.get("selected_map", "ford"))
	var states = data.get("map_states", {})
	if typeof(states) != TYPE_DICTIONARY:
		states = {}
	for i in range(ids.size()):
		var id: String = str(ids[i])
		var m: Dictionary = MAPS.get_map(id)
		var rect := _map_card_rect(i)
		var ok: bool = MAPS.unlocked(id, best)
		var st: Dictionary = MAPS.state_of(states, id)
		var rarity := str(st.get("rarity", "normal"))
		var rcol := MAPS.rarity_color(rarity)
		var theme: Color = m["theme"]
		draw_rect(rect, Color(theme.r + 0.04, theme.g + 0.05, theme.b + 0.09, 0.96))
		var edge := Color(0.55, 0.88, 1.0, 0.85) if ok else Color(0.35, 0.38, 0.45, 0.6)
		if rarity != "normal":
			edge = rcol
		if id == cur_id:
			edge = Color(1.0, 0.95, 0.70, 0.98)
		draw_rect(rect, edge, false, 2.5 if id == cur_id else 1.8)
		draw_rect(Rect2(rect.position, Vector2(5, rect.size.y)), rcol if rarity != "normal" else edge)

		var tier_col := Color(1.0, 0.82, 0.32) if ok else Color(0.55, 0.58, 0.65)
		draw_string(UI.FONT, Vector2(rect.position.x + 14, rect.position.y + 26), "T%d" % int(m["tier"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, tier_col)
		draw_string(UI.FONT, Vector2(rect.position.x + 60, rect.position.y + 26), str(m["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UI.C_TEXT if ok else UI.C_DIM)
		draw_string(UI.FONT, Vector2(rect.position.x + 176, rect.position.y + 26), MAPS.rarity_name(rarity), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, rcol)
		var q := int(st.get("quality", 0))
		var mods: Array = st.get("mods", [])
		var line2 := "品质 %d%%　·　词缀 %d 条" % [q, mods.size()]
		draw_string(UI.FONT, Vector2(rect.position.x + 14, rect.position.y + 48), line2, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.66, 0.80, 0.94))
		var tail := MAPS.mods_text(mods) if not mods.is_empty() else "白图无词缀 · 点金石成图"
		if mods.size() > 2:
			tail = MAPS.mods_text(mods.slice(0, 2)) + " …"
		if not ok:
			tail = "未解锁　先通关 T%d" % (int(m["tier"]) - 1)
		draw_string(UI.FONT, Vector2(rect.position.x + 14, rect.position.y + 70), tail, HORIZONTAL_ALIGNMENT_LEFT, 246, 12, UI.C_DIM if ok else Color(0.85, 0.45, 0.48))

	# 四个通货按钮
	var defs := [
		["alchemy", "点金石成图", "alchemy"],
		["chaos", "混沌石重铸", "chaos"],
		["chisel", "制图钉 +5% 品质", "chisel"],
		["sextant", "六分仪 区域词缀", "sextant"],
	]
	for d in defs:
		var key: String = str(d[0])
		var rect2: Rect2 = MAP_ACT[key]
		var cid: String = str(d[2])
		var have := _have(cid)
		var cc: Dictionary = ITEMS.CURRENCY.get(cid, {})
		var col: Color = cc.get("color", UI.C_BLUE)
		draw_rect(rect2, Color(0.07, 0.12, 0.20, 0.95))
		draw_rect(rect2, Color(col.r, col.g, col.b, 0.85 if have > 0 else 0.30), false, 2.0)
		draw_string(UI.FONT, Vector2(rect2.position.x + 12, rect2.position.y + 30), str(d[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UI.C_TEXT if have > 0 else UI.C_DIM)
		draw_string(UI.FONT, Vector2(rect2.position.x + rect2.size.x - 74, rect2.position.y + 30), "×%d" % have, HORIZONTAL_ALIGNMENT_RIGHT, 62, 16, col if have > 0 else Color(0.5, 0.52, 0.58))

	# 选中地图的完整词缀
	var sel_st: Dictionary = MAPS.state_of(states, cur_id)
	var sel_mods: Array = sel_st.get("mods", [])
	var sel_name := str(MAPS.get_map(cur_id)["name"])
	var sel_q := int(sel_st.get("quality", 0))
	var head := "%s　·　%s　·　品质 %d%%　·　" % [sel_name, MAPS.rarity_name(str(sel_st.get("rarity", "normal"))), sel_q]
	draw_string(UI.FONT, Vector2(100, 600), head + MAPS.mods_text(sel_mods), HORIZONTAL_ALIGNMENT_LEFT, 1080, 14, Color(0.72, 0.86, 1.0))
	var sx := _sextants()
	var sx_txt := "六分仪区域词缀 %d/%d（所有图都吃）" % [sx.size(), MAPS.MAX_SEXTANTS]
	if not sx.is_empty():
		sx_txt += "：" + MAPS.mods_text(sx)
	draw_string(UI.FONT, Vector2(100, 624), sx_txt, HORIZONTAL_ALIGNMENT_LEFT, 1080, 13, Color(0.82, 0.72, 1.0))

func _draw_wipe() -> void:
	draw_string(UI.FONT, Vector2(100, 240), "清空存档", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(1.0, 0.5, 0.5))
	draw_string(UI.FONT, Vector2(100, 300), "永久等级、金币、装备、通货、天赋全部重置，无法恢复。", HORIZONTAL_ALIGNMENT_LEFT, 1000, 20, UI.C_TEXT)

	draw_rect(Rect2(430, 430, 200, 62), Color(0.24, 0.08, 0.10, 0.98))
	draw_rect(Rect2(430, 430, 200, 62), Color(1.0, 0.45, 0.45, 0.9), false, 2.0)
	draw_string(UI.FONT, Vector2(430, 471), "确认清空", HORIZONTAL_ALIGNMENT_CENTER, 200, 24, Color(1.0, 0.75, 0.75))

	draw_rect(Rect2(660, 430, 200, 62), Color(0.08, 0.14, 0.22, 0.98))
	draw_rect(Rect2(660, 430, 200, 62), Color(0.5, 0.7, 1.0, 0.8), false, 2.0)
	draw_string(UI.FONT, Vector2(660, 471), "取消", HORIZONTAL_ALIGNMENT_CENTER, 200, 24, UI.C_TEXT)
