extends Control

## Home: out-of-run main menu. Persistent character, talent tree, gear, maps.

const UI := preload("res://scripts/Ui.gd")
const SAVE := preload("res://scripts/Save.gd")
const ITEMS := preload("res://scripts/Items.gd")
const GEMS := preload("res://scripts/Gems.gd")
const PROFILE_SCRIPT := preload("res://scripts/Profile.gd")
const BAG_SCRIPT := preload("res://scripts/BagPanel.gd")
const CUR_SCRIPT := preload("res://scripts/CurrencyPanel.gd")
const TREE_SCRIPT := preload("res://scripts/TalentTree.gd")

const BTN_X := 776.0
const BTN_W := 448.0
const BTN_H := 62.0
const BTN_Y0 := 150.0
const BTN_GAP := 66.0
const BTN_COUNT := 7

const CARD := Rect2(60, 160, 660, 420)
const TITLE := Rect2(60, 60, 900, 72)
const STATS_PANEL := Rect2(60, 160, 1160, 430)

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

var card_clip := ""

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	data = SAVE.load_data()
	_build_profile()
	_build_layers()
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
	profile.host = self
	profile.active_skill = GEMS.START_SKILL
	var sup = data.get("supports", [])
	if typeof(sup) == TYPE_ARRAY:
		profile.supports = sup
	var slv = data.get("support_levels", {})
	if typeof(slv) == TYPE_DICTIONARY:
		profile.support_levels = slv
	for sid in profile.supports:
		if int(profile.support_levels.get(str(sid), 0)) <= 0:
			profile.support_levels[str(sid)] = 1
	profile.gem_level = int(data.get("gem_level", 1))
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

# ---------------------------------------------------------------- persistence

func collect_data() -> Dictionary:
	var d := data
	d["equipment"] = profile.equipment
	d["stash"] = profile.stash
	d["currency"] = profile.currency
	d["passives"] = profile.passives
	d["talent_points"] = profile.passive_points
	d["active_skill"] = GEMS.START_SKILL
	d["supports"] = profile.supports
	d["support_levels"] = profile.support_levels
	d["gem_level"] = profile.gem_level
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
	panel_layer.visible = true
	bag.refresh()

func open_currency() -> void:
	cur.player = profile
	mode = ""
	tree_layer.visible = false
	panel_layer.visible = false
	cur_layer.visible = true
	cur.refresh()

func close_panel() -> void:
	panel_layer.visible = false
	cur_layer.visible = false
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
	tree_layer.visible = true
	tree.queue_redraw()

func close_tree() -> void:
	tree_layer.visible = false
	save_now()
	queue_redraw()

func close_cards(_name: String = "") -> void:
	pass

# ---------------------------------------------------------------- input

func _btn_rect(i: int) -> Rect2:
	return Rect2(Vector2(BTN_X, BTN_Y0 + float(i) * BTN_GAP), Vector2(BTN_W, BTN_H))

func _gui_input(event: InputEvent) -> void:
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
		pos = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		pos = make_input_local(event).position
	if not pressed:
		return

	if mode == "stats" or mode == "map" or mode == "wipe":
		_handle_panel_click(pos)
		return

	for i in range(BTN_COUNT):
		if _btn_rect(i).has_point(pos):
			_press(i)
			return

func _press(index: int) -> void:
	match index:
		0:
			_start_run()
		1:
			mode = "stats"
		2:
			open_tree()
		3:
			open_bag()
		4:
			open_currency()
		5:
			mode = "map"
		6:
			mode = "wipe"
	queue_redraw()

func _handle_panel_click(pos: Vector2) -> void:
	var close_rect := Rect2(1080, 176, 124, 46)
	if close_rect.has_point(pos):
		mode = ""
		queue_redraw()
		return

	if mode == "map":
		var minus := Rect2(300, 452, 70, 56)
		var plus := Rect2(470, 452, 70, 56)
		var start := Rect2(700, 448, 300, 64)
		if minus.has_point(pos):
			data["start_tier"] = maxi(1, int(data.get("start_tier", 1)) - 1)
			queue_redraw()
			return
		if plus.has_point(pos):
			var cap := maxi(1, int(data.get("best_tier", 1)))
			data["start_tier"] = mini(cap, int(data.get("start_tier", 1)) + 1)
			queue_redraw()
			return
		if start.has_point(pos):
			_start_run()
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
			_build_profile()
			mode = ""
			hint_text = "存档已清空"
			hint_timer = 2.0
			queue_redraw()
		elif no.has_point(pos):
			mode = ""
			queue_redraw()

func _start_run() -> void:
	save_now()
	get_tree().change_scene_to_file("res://Main.tscn")

# ---------------------------------------------------------------- draw

func _process(delta: float) -> void:
	if hint_timer > 0.0:
		hint_timer = maxf(0.0, hint_timer - delta)
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.033, 0.065))
	for i in range(14):
		var y := 40.0 + float(i) * 56.0
		draw_line(Vector2(0, y), Vector2(1280, y), Color(0.09, 0.13, 0.22, 0.55), 1.0)
	for i in range(24):
		var x := 20.0 + float(i) * 56.0
		draw_line(Vector2(x, 0), Vector2(x, 720), Color(0.09, 0.13, 0.22, 0.45), 1.0)

	draw_circle(Vector2(1180, 60), 200.0, Color(0.12, 0.28, 0.55, 0.18))
	draw_circle(Vector2(80, 700), 240.0, Color(0.30, 0.12, 0.40, 0.16))

	draw_string(UI.FONT, Vector2(TITLE.position.x, TITLE.position.y + 44), "EMBER DUNGEON", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, UI.C_GOLD)
	draw_string(UI.FONT, Vector2(TITLE.position.x + 545, TITLE.position.y + 38), "余烬地牢", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, UI.C_BLUE)
	draw_string(UI.FONT, Vector2(TITLE.position.x, TITLE.position.y + 78), "永久人物 · 局内成长 · 天赋独立", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.C_DIM)

	_draw_char_card()
	_draw_buttons()

	var foot := "局内等级每局重置，永久等级与装备、通货、天赋都保留"
	if hint_timer > 0.0 and hint_text != "":
		foot = hint_text
	draw_string(UI.FONT, Vector2(60, 672), foot, HORIZONTAL_ALIGNMENT_LEFT, 1160, 18, Color(0.55, 0.68, 0.86))

	if mode != "":
		_draw_sub_panel()

func _draw_char_card() -> void:
	draw_rect(CARD, Color(0.04, 0.07, 0.12, 0.95))
	draw_rect(CARD, Color(0.25, 0.45, 0.72, 0.75), false, 2.0)

	var lv := int(data.get("char_level", 1))
	var xp := int(data.get("char_xp", 0))
	var need := int(data.get("char_xp_next", 20))
	var gold := int(data.get("gold", 0))
	var best := int(data.get("best_tier", 1))
	var kills := int(data.get("kills", 0))
	var runs := int(data.get("runs", 0))

	draw_string(UI.FONT, Vector2(CARD.position.x + 28, CARD.position.y + 42), "永久角色", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UI.C_DIM)
	draw_string(UI.FONT, Vector2(CARD.position.x + 28, CARD.position.y + 106), "Lv %d" % lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 52, UI.C_TEXT)

	var add_hp := SAVE.char_hp_bonus(lv)
	var add_dmg := SAVE.char_damage_bonus(lv) * 100.0
	draw_string(UI.FONT, Vector2(CARD.position.x + 220, CARD.position.y + 78), "生命 +%d" % int(round(add_hp)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UI.C_GREEN)
	draw_string(UI.FONT, Vector2(CARD.position.x + 220, CARD.position.y + 108), "伤害 +%d%%" % int(round(add_dmg)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.7, 0.45))

	var bar_x := CARD.position.x + 28
	var bar_y := CARD.position.y + 132
	var bar_w := 400.0
	draw_rect(Rect2(bar_x, bar_y, bar_w, 14), Color(0.10, 0.12, 0.18))
	var ratio := clampf(float(xp) / float(maxi(1, need)), 0.0, 1.0)
	draw_rect(Rect2(bar_x, bar_y, bar_w * ratio, 14), Color(0.35, 0.78, 1.0))
	draw_rect(Rect2(bar_x, bar_y, bar_w, 14), Color(0.30, 0.42, 0.60), false, 1.0)
	draw_string(UI.FONT, Vector2(bar_x, bar_y + 40), "经验 %d / %d" % [xp, need], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UI.C_DIM)

	var rows := [
		["金币", "%d" % gold],
		["最高地图", "T%d" % best],
		["总击杀", "%d" % kills],
		["出战次数", "%d" % runs],
	]
	for i in range(rows.size()):
		var row: Array = rows[i]
		var ry := CARD.position.y + 216.0 + float(i / 2) * 78.0
		var rx := CARD.position.x + 28.0 + float(i % 2) * 300.0
		draw_string(UI.FONT, Vector2(rx, ry), str(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UI.C_DIM)
		draw_string(UI.FONT, Vector2(rx, ry + 34), str(row[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, UI.C_TEXT)

	var sup_text := "无"
	if not profile.supports.is_empty():
		var bits: Array = []
		for s in profile.supports:
			bits.append("%s%d" % [GEMS.support_name(str(s)), int(profile.support_lv(str(s)))])
		sup_text = "·".join(bits)
	draw_string(UI.FONT, Vector2(CARD.position.x + 28, CARD.position.y + 380), "主技能 %s　辅助 %s" % [
		GEMS.active_name(str(data.get("active_skill", "bolt"))), sup_text,
	], HORIZONTAL_ALIGNMENT_LEFT, 600, 17, Color(0.6, 0.85, 1.0))
	draw_string(UI.FONT, Vector2(CARD.position.x + 28, CARD.position.y + 404), "天赋点 %d · 已装备 %d · 背包 %d/%d" % [
		int(data.get("talent_points", 0)), profile.equipment.size(), profile.stash.size(), ITEMS.STASH_CAP,
	], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UI.C_DIM)

func _draw_buttons() -> void:
	var labels := ["开始冒险", "人物属性", "天赋树", "背包", "通货与做装", "起始地图", "清空存档"]
	var colors := [UI.C_GOLD, UI.C_BLUE, Color(0.75, 0.55, 1.0), Color(0.55, 0.9, 1.0), Color(1.0, 0.86, 0.4), Color(1.0, 0.68, 0.35), Color(0.95, 0.45, 0.48)]
	for i in range(BTN_COUNT):
		var rect := _btn_rect(i)
		var col: Color = colors[i]
		draw_rect(rect, Color(0.06, 0.10, 0.17, 0.95))
		draw_rect(rect, col if hover_btn == i else Color(col.r, col.g, col.b, 0.5), false, 2.0)
		draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), col)
		draw_string(UI.FONT, Vector2(rect.position.x + 34, rect.position.y + 41), labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, UI.C_TEXT if hover_btn != i else col)
		var right := ""
		match i:
			2:
				right = "%d 点" % int(data.get("talent_points", 0))
			3:
				right = "%d/%d" % [profile.stash.size(), ITEMS.STASH_CAP]
			4:
				right = "%d 种" % profile.currency.size()
			5:
				right = "T%d" % int(data.get("start_tier", 1))
		if right != "":
			draw_string(UI.FONT, Vector2(rect.position.x + rect.size.x - 130, rect.position.y + 41), right, HORIZONTAL_ALIGNMENT_RIGHT, 110, 20, Color(col.r, col.g, col.b, 0.85))

func _draw_sub_panel() -> void:
	draw_rect(STATS_PANEL, Color(0.02, 0.035, 0.06, 1.0))
	draw_rect(STATS_PANEL, Color(0.30, 0.55, 0.85, 0.8), false, 2.0)

	draw_rect(Rect2(1080, 176, 124, 46), Color(0.10, 0.16, 0.28, 0.95))
	draw_rect(Rect2(1080, 176, 124, 46), Color(0.35, 0.65, 1.0, 0.6), false, 2.0)
	draw_string(UI.FONT, Vector2(1080, 208), "关闭", HORIZONTAL_ALIGNMENT_CENTER, 124, 20, UI.C_TEXT)

	if mode == "stats":
		_draw_stats()
	elif mode == "map":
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
	]
	for i in range(left.size()):
		var row: Array = left[i]
		var y := 274.0 + float(i) * 56.0
		draw_string(UI.FONT, Vector2(100, y), str(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UI.C_DIM)
		draw_string(UI.FONT, Vector2(330, y), str(row[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, UI.C_TEXT)

	var gear := [
		["装备伤害", "+%d%%" % int(round(float(bonus.get("damage_pct", 0.0))))],
		["装备生命", "+%d" % int(round(float(bonus.get("life_add", 0.0))))],
		["攻击速度", "+%d%%" % int(round(float(bonus.get("cast_pct", 0.0))))],
		["暴击率", "+%d%%" % int(round(float(bonus.get("crit_add", 0.0))))],
		["减伤", "-%d%%" % int(round(float(bonus.get("armour_add", 0.0)) + float(bonus.get("res_add", 0.0)) / 3.0))],
	]
	for i in range(gear.size()):
		var row2: Array = gear[i]
		var y2 := 274.0 + float(i) * 56.0
		draw_string(UI.FONT, Vector2(640, y2), str(row2[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UI.C_DIM)
		draw_string(UI.FONT, Vector2(880, y2), str(row2[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, UI.C_TEXT)

	draw_string(UI.FONT, Vector2(100, 560), "局内等级只在本局有效，升级从 1 开始；永久等级靠出战结算累积，每 3 级给 1 点天赋。", HORIZONTAL_ALIGNMENT_LEFT, 1000, 17, UI.C_DIM)

func _draw_map_panel() -> void:
	draw_string(UI.FONT, Vector2(100, 216), "起始地图", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(1.0, 0.72, 0.35))
	var tier := int(data.get("start_tier", 1))
	var best := maxi(1, int(data.get("best_tier", 1)))
	draw_string(UI.FONT, Vector2(100, 292), "已解锁最高阶级：T%d　　起始阶级决定开局怪物强度与掉落加成" % best, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UI.C_TEXT)

	draw_rect(Rect2(300, 452, 70, 56), Color(0.10, 0.16, 0.26, 0.95))
	draw_rect(Rect2(300, 452, 70, 56), Color(0.5, 0.75, 1.0, 0.7), false, 2.0)
	draw_string(UI.FONT, Vector2(300, 490), "-", HORIZONTAL_ALIGNMENT_CENTER, 70, 30, UI.C_TEXT)

	draw_string(UI.FONT, Vector2(380, 492), "T%d" % tier, HORIZONTAL_ALIGNMENT_CENTER, 80, 36, UI.C_GOLD)

	draw_rect(Rect2(470, 452, 70, 56), Color(0.10, 0.16, 0.26, 0.95))
	draw_rect(Rect2(470, 452, 70, 56), Color(0.5, 0.75, 1.0, 0.7), false, 2.0)
	draw_string(UI.FONT, Vector2(470, 490), "+", HORIZONTAL_ALIGNMENT_CENTER, 70, 30, UI.C_TEXT)

	draw_rect(Rect2(700, 448, 300, 64), Color(0.16, 0.10, 0.06, 0.98))
	draw_rect(Rect2(700, 448, 300, 64), Color(1.0, 0.7, 0.35, 0.9), false, 3.0)
	draw_string(UI.FONT, Vector2(700, 490), "以 T%d 开始冒险" % tier, HORIZONTAL_ALIGNMENT_CENTER, 300, 26, Color(1.0, 0.85, 0.5))

	draw_string(UI.FONT, Vector2(100, 372), "局内每击杀首领还会掉地图，点右上「开启地图」可以继续往上推。", HORIZONTAL_ALIGNMENT_LEFT, 1000, 18, UI.C_DIM)

func _draw_wipe() -> void:
	draw_string(UI.FONT, Vector2(100, 240), "清空存档", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(1.0, 0.5, 0.5))
	draw_string(UI.FONT, Vector2(100, 300), "永久等级、金币、装备、通货、天赋全部重置，无法恢复。", HORIZONTAL_ALIGNMENT_LEFT, 1000, 20, UI.C_TEXT)

	draw_rect(Rect2(430, 430, 200, 62), Color(0.24, 0.08, 0.10, 0.98))
	draw_rect(Rect2(430, 430, 200, 62), Color(1.0, 0.45, 0.45, 0.9), false, 2.0)
	draw_string(UI.FONT, Vector2(430, 471), "确认清空", HORIZONTAL_ALIGNMENT_CENTER, 200, 24, Color(1.0, 0.75, 0.75))

	draw_rect(Rect2(660, 430, 200, 62), Color(0.08, 0.14, 0.22, 0.98))
	draw_rect(Rect2(660, 430, 200, 62), Color(0.5, 0.7, 1.0, 0.8), false, 2.0)
	draw_string(UI.FONT, Vector2(660, 471), "取消", HORIZONTAL_ALIGNMENT_CENTER, 200, 24, UI.C_TEXT)
