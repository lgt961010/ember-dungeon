extends Control

## CraftBenchPanel: pick an item from the stash, then pay chaos to add a chosen affix.
## This is the targeted counterpart to random currency crafting.

const UI := preload("res://scripts/Ui.gd")
const SKIN := preload("res://scripts/Skin.gd")
const ITEMS := preload("res://scripts/Items.gd")

const CLOSE_RECT := Rect2(1108, 26, 140, 46)
const LIST_X := 40.0
const LIST_Y := 170.0
const LIST_W := 400.0
const LIST_H := 74.0
const LIST_GAP := 6.0
const LIST_ROWS := 6
const OPT_X := 480.0
const OPT_Y := 196.0
const OPT_W := 380.0
const OPT_H := 70.0
const OPT_GAP_X := 0.0
const OPT_GAP_Y := 8.0
const OPT_MAX := 6
const DET := Rect2(884, 158, 356, 460)
const COST := 1

var game = null
var player = null
var page := 0
var selected := -1
var flash := ""
var flash_t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	queue_redraw()

func refresh() -> void:
	queue_redraw()

func _process(delta: float) -> void:
	if flash_t > 0.0:
		flash_t = maxf(0.0, flash_t - delta)
		queue_redraw()

func _stash() -> Array:
	if player == null:
		return []
	return player.stash

func _selected_item():
	var st := _stash()
	if selected < 0 or selected >= st.size():
		return null
	return st[selected]

func _item_rect(i: int) -> Rect2:
	return Rect2(Vector2(LIST_X, LIST_Y + float(i) * (LIST_H + LIST_GAP)), Vector2(LIST_W, LIST_H))

func _opt_rect(i: int) -> Rect2:
	return Rect2(Vector2(OPT_X, OPT_Y + float(i) * (OPT_H + OPT_GAP_Y)), Vector2(OPT_W, OPT_H))

func _chaos() -> int:
	if player == null:
		return 0
	return int(player.currency.get("chaos", 0))

func _gui_input(event: InputEvent) -> void:

	# 手机上一次手指点击会同时产生“触摸事件”和一颗系统合成的鼠标事件，两者都送到这里。
	# 辅助石 / 战术石是“切换”语义，处理两次就会装上又立刻卸下，所以要严格只吃一份：
	# 统一只认鼠标事件（桌面鼠标 + 系统为触摸合成的鼠标），丢弃原生触摸事件。
	if event is InputEventScreenTouch:
		return
	var pressed := false
	var pos := Vector2.ZERO
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		pos = make_input_local(event).position
	elif event is InputEventScreenTouch:
		pressed = event.pressed
		pos = make_input_local(event).position
	if not pressed:
		return

	if CLOSE_RECT.has_point(pos):
		if game != null:
			game.close_bench()
		return

	var page_rect := Rect2(LIST_X, LIST_Y + float(LIST_ROWS) * (LIST_H + LIST_GAP) + 4.0, LIST_W, 40.0)
	if page_rect.has_point(pos):
		var pages: int = int(ceil(float(_stash().size()) / float(LIST_ROWS)))
		page = (page + 1) % maxi(1, pages)
		selected = -1
		queue_redraw()
		return

	for i in range(LIST_ROWS):
		if _item_rect(i).has_point(pos):
			var idx: int = page * LIST_ROWS + i
			if idx < _stash().size():
				selected = idx
				queue_redraw()
			return

	var item = _selected_item()
	if item == null:
		return
	var opts: Array = ITEMS.craft_options(item)
	for i in range(opts.size()):
		if _opt_rect(i).has_point(pos):
			_try_craft(str(opts[i]["id"]))
			return

func _try_craft(aid: String) -> void:
	var item = _selected_item()
	if item == null:
		_set_flash("先选一件装备", Color(1.0, 0.6, 0.4))
		return
	if _chaos() < COST:
		_set_flash("混沌石不足（需要 %d 颗）" % COST, Color(1.0, 0.6, 0.4))
		return
	var ok: bool = ITEMS.craft_affix(item, aid)
	if not ok:
		_set_flash("这条词缀加不上去：类型已满或已存在", Color(1.0, 0.6, 0.4))
		return
	player.currency["chaos"] = _chaos() - COST
	if int(player.currency["chaos"]) <= 0:
		player.currency.erase("chaos")
	if player != null:
		player.recalc_equipment()
	if game != null:
		game.save_now()
	_set_flash("工艺成功：%s" % str(ITEMS.AFFIXES[aid].get("name", aid)), Color(0.60, 0.95, 0.80))
	queue_redraw()

func _set_flash(text: String, col: Color) -> void:
	flash = text
	flash_t = 2.0
	queue_redraw()

func _draw() -> void:
	SKIN.backdrop(self, Rect2(Vector2.ZERO, Vector2(1280, 720)))
	SKIN.grid(self, Rect2(Vector2.ZERO, Vector2(1280, 720)), 64.0, Color(0.09, 0.14, 0.24, 0.20))
	SKIN.glow(self, Vector2(1180, 20), 320.0, Color(0.16, 0.44, 0.90))
	SKIN.glow(self, Vector2(50, 710), 320.0, Color(0.44, 0.20, 0.62))
	draw_string(UI.FONT, Vector2(40, 58), "工 艺 台", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, UI.C_GOLD)
	draw_string(UI.FONT, Vector2(40, 96), "选一件背包里的装备，付 %d 颗混沌石，指定附加一条前缀或后缀" % COST, HORIZONTAL_ALIGNMENT_LEFT, 1050, 19, UI.C_TEXT)
	draw_string(UI.FONT, Vector2(40, 124), "只能补空位，不能超过稀有度上限，也不会顶掉已有词条　·　混沌石：%d" % _chaos(), HORIZONTAL_ALIGNMENT_LEFT, 1050, 16, Color(0.62, 0.80, 1.0))

	SKIN.slab(self, CLOSE_RECT, 9.0, Color(0.10, 0.16, 0.28, 0.95), Color(0.35, 0.65, 1.0, 0.6), 2.0)
	draw_string(UI.FONT, Vector2(CLOSE_RECT.position.x, CLOSE_RECT.position.y + 31), "关闭", HORIZONTAL_ALIGNMENT_CENTER, CLOSE_RECT.size.x, 20, UI.C_TEXT)

	draw_string(UI.FONT, Vector2(LIST_X, LIST_Y - 12), "背包（%d）" % _stash().size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UI.C_DIM)
	for i in range(LIST_ROWS):
		var idx: int = page * LIST_ROWS + i
		var rect := _item_rect(i)
		if idx >= _stash().size():
			SKIN.slab(self, rect, 9.0, Color(0.05, 0.06, 0.10, 0.7), Color(0.14, 0.17, 0.24), 1.0)
			continue
		var item: Dictionary = _stash()[idx]
		var rarity: int = int(item.get("rarity", 0))
		var col: Color = ITEMS.RARITY_COLORS[clampi(rarity, 0, 3)]
		var on := idx == selected
		draw_rect(rect, Color(0.10, 0.16, 0.26) if on else Color(0.06, 0.08, 0.13))
		draw_rect(rect, col if on else Color(col.r * 0.5, col.g * 0.5, col.b * 0.5, 0.7), false, 2.0 if on else 1.0)
		draw_string(UI.FONT, rect.position + Vector2(14, 28), ITEMS.item_name(item), HORIZONTAL_ALIGNMENT_LEFT, LIST_W - 28, 18, col)
		draw_string(UI.FONT, rect.position + Vector2(14, 52), "%s · ilvl %d · 前%d/后%d" % [
			str(ITEMS.SLOT_NAMES.get(str(item.get("slot", "")), "")), int(item.get("ilvl", 1)),
			ITEMS.prefix_count(item), ITEMS.suffix_count(item)], HORIZONTAL_ALIGNMENT_LEFT, LIST_W - 28, 14, Color(0.60, 0.68, 0.80))
		var tag := ""
		if ITEMS.is_unique(item):
			tag = "暗金不可工艺"
		draw_string(UI.FONT, rect.position + Vector2(14, 70), tag, HORIZONTAL_ALIGNMENT_LEFT, LIST_W - 28, 13, Color(1.0, 0.62, 0.4))

	var pages: int = maxi(1, int(ceil(float(_stash().size()) / float(LIST_ROWS))))
	var page_rect := Rect2(LIST_X, LIST_Y + float(LIST_ROWS) * (LIST_H + LIST_GAP) + 4.0, LIST_W, 40.0)
	SKIN.slab(self, page_rect, 9.0, Color(0.08, 0.12, 0.20), Color(0.30, 0.45, 0.65), 1.0)
	draw_string(UI.FONT, page_rect.position + Vector2(0, 27), "翻页  %d / %d" % [page + 1, pages], HORIZONTAL_ALIGNMENT_CENTER, page_rect.size.x, 17, Color(0.72, 0.86, 1.0))

	# detail
	var item = _selected_item()
	var det := DET
	SKIN.slab(self, det, 9.0, Color(0.05, 0.07, 0.12), Color(0.22, 0.30, 0.44), 1.5)
	if item == null:
		draw_string(UI.FONT, det.position + Vector2(0, 40), "未选择装备", HORIZONTAL_ALIGNMENT_CENTER, det.size.x, 18, UI.C_DIM)
	else:
		var rarity: int = int(item.get("rarity", 0))
		var col: Color = ITEMS.RARITY_COLORS[clampi(rarity, 0, 3)]
		draw_string(UI.FONT, det.position + Vector2(16, 32), ITEMS.item_name(item), HORIZONTAL_ALIGNMENT_LEFT, det.size.x - 32, 18, col)
		draw_string(UI.FONT, det.position + Vector2(16, 56), "%s · %s · ilvl %d" % [
			str(ITEMS.SLOT_NAMES.get(str(item.get("slot", "")), "")), str(ITEMS.RARITY_NAMES[clampi(rarity, 0, 3)]), int(item.get("ilvl", 1))], HORIZONTAL_ALIGNMENT_LEFT, det.size.x - 32, 13, Color(0.58, 0.66, 0.78))
		var y := 86.0
		var affixes: Array = ITEMS.all_affixes(item)
		if not ITEMS.is_identified(item):
			draw_string(UI.FONT, det.position + Vector2(16, y), "未鉴定 · 先鉴定再来做装", HORIZONTAL_ALIGNMENT_LEFT, det.size.x - 32, 15, Color(0.95, 0.85, 0.55))
			y += 22.0
		for a in affixes:
			if not ITEMS.is_identified(item):
				break
			draw_string(UI.FONT, det.position + Vector2(16, y), ITEMS.affix_text_tagged(a), HORIZONTAL_ALIGNMENT_LEFT, det.size.x - 32, 14, Color(0.86, 0.92, 1.0))
			y += 22.0
		draw_string(UI.FONT, det.position + Vector2(16, det.size.y - 18), "空位　前缀 %d/%d　后缀 %d/%d" % [
			ITEMS.prefix_count(item), ITEMS.max_prefix(item), ITEMS.suffix_count(item), ITEMS.max_suffix(item)], HORIZONTAL_ALIGNMENT_LEFT, det.size.x - 32, 14, Color(0.62, 0.80, 1.0))

	# options
	draw_string(UI.FONT, Vector2(OPT_X, OPT_Y - 14), "可附加的词缀", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UI.C_DIM)
	if item == null:
		return
	var opts: Array = ITEMS.craft_options(item)
	if opts.is_empty():
		draw_string(UI.FONT, Vector2(OPT_X, OPT_Y + 30), "这件装备没有空位可以补了", HORIZONTAL_ALIGNMENT_LEFT, 780, 17, Color(1.0, 0.65, 0.45))
		return
	var capped: int = mini(opts.size(), OPT_MAX)
	for i in range(capped):
		var o: Dictionary = opts[i]
		var rect := _opt_rect(i)
		var is_pre := str(o["type"]) == "prefix"
		var col := Color(0.95, 0.72, 0.38) if is_pre else Color(0.45, 0.82, 1.0)
		SKIN.slab(self, rect, 9.0, Color(0.08, 0.12, 0.19), Color(col.r, col.g, col.b, 0.75), 1.5)
		draw_rect(Rect2(rect.position, Vector2(5, rect.size.y)), Color(col.r, col.g, col.b, 0.9))
		draw_string(UI.FONT, rect.position + Vector2(16, 26), "%s　%s" % ["前缀" if is_pre else "后缀", str(o["name"])], HORIZONTAL_ALIGNMENT_LEFT, OPT_W - 120, 18, col)
		var fmt: String = str(o["fmt"])
		var lo_txt := fmt % float(o["lo"])
		var hi_txt := fmt % float(o["hi"])
		draw_string(UI.FONT, rect.position + Vector2(16, 50), "%s ~ %s" % [lo_txt, hi_txt], HORIZONTAL_ALIGNMENT_LEFT, OPT_W - 130, 14, Color(0.80, 0.86, 0.96))
		draw_string(UI.FONT, rect.position + Vector2(OPT_W - 110, 42), "%d 混沌石" % COST, HORIZONTAL_ALIGNMENT_RIGHT, 96, 14, Color(1.0, 0.86, 0.45))
	if opts.size() > capped:
		var ty := OPT_Y + float(OPT_MAX) * (OPT_H + OPT_GAP_Y) + 16.0
		draw_string(UI.FONT, Vector2(OPT_X, ty), "还有 %d 条可加，先用掉前面的空位" % (opts.size() - capped), HORIZONTAL_ALIGNMENT_LEFT, 780, 14, Color(0.55, 0.64, 0.78))

	if flash_t > 0.0 and flash != "":
		draw_string(UI.FONT, Vector2(40, 712), flash, HORIZONTAL_ALIGNMENT_LEFT, 1180, 18, Color(0.62, 0.90, 1.0))
