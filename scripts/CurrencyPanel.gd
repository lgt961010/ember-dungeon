extends Control

## CurrencyPanel: currency lives in its own screen. Pick a currency, tap an item
## (equipped or in the bag) and it is applied immediately with a loud result line.

const UI := preload("res://scripts/Ui.gd")
const SKIN := preload("res://scripts/Skin.gd")
const ITEMS := preload("res://scripts/Items.gd")

const CLOSE_RECT := Rect2(1108, 22, 140, 46)
const BENCH_RECT := Rect2(826, 22, 262, 46)
const CUR_COLS := 4
const CUR_CELL := Vector2(122, 64)
const CUR_ORIGIN := Vector2(34, 108)
const CUR_GAP := 6.0

const ITEM_COLS := 4
const ITEM_CELL := Vector2(164, 92)
const ITEM_ORIGIN := Vector2(552, 112)
const ITEM_GAP := 6.0
const ITEM_PER_PAGE := 12

const PREV_RECT := Rect2(552, 506, 48, 40)
const PAGE_BOX := Rect2(606, 506, 140, 40)
const NEXT_RECT := Rect2(752, 506, 48, 40)

const DETAIL := Rect2(36, 556, 1208, 146)

var player = null
var game = null
var selected_currency := ""
var sel_mode := "none"
var sel_slot := ""
var sel_index := -1
var page := 0
var hint_text := "先点左侧通货，再点右侧物品；也可以先点物品再点通货"
var result_text := ""
var result_ok := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	queue_redraw()

func refresh() -> void:
	queue_redraw()

func _currency_rect(i: int) -> Rect2:
	var col: int = i % CUR_COLS
	var row: int = int(i / CUR_COLS)
	return Rect2(Vector2(CUR_ORIGIN.x + float(col) * (CUR_CELL.x + CUR_GAP), CUR_ORIGIN.y + float(row) * (CUR_CELL.y + CUR_GAP)), CUR_CELL)

func _item_rect(i: int) -> Rect2:
	var col: int = i % ITEM_COLS
	var row: int = int(i / ITEM_COLS)
	return Rect2(Vector2(ITEM_ORIGIN.x + float(col) * (ITEM_CELL.x + ITEM_GAP), ITEM_ORIGIN.y + float(row) * (ITEM_CELL.y + ITEM_GAP)), ITEM_CELL)

func _pages() -> int:
	if player == null:
		return 1
	return maxi(1, int(ceil(float(player.stash.size()) / float(ITEM_PER_PAGE))))

func _stash_index_at(i: int) -> int:
	return page * ITEM_PER_PAGE + i

func selected_item() -> Dictionary:
	if player == null:
		return {}
	if sel_mode == "stash" and sel_index >= 0 and sel_index < player.stash.size():
		return player.stash[sel_index]
	if sel_mode == "equip" and player.equipment.has(sel_slot):
		return player.equipment[sel_slot]
	return {}

func _clear_sel() -> void:
	sel_mode = "none"
	sel_slot = ""
	sel_index = -1

func _gui_input(event: InputEvent) -> void:

	# 手机上一次手指点击会同时产生“触摸事件”和一颗系统合成的鼠标事件，两者都送到这里。
	# 辅助石 / 战术石是“切换”语义，处理两次就会装上又立刻卸下，所以要严格只吃一份：
	# 统一只认鼠标事件（桌面鼠标 + 系统为触摸合成的鼠标），丢弃原生触摸事件。
	if event is InputEventScreenTouch:
		return
	var pressed := false
	var pos := Vector2.ZERO
	if event is InputEventScreenTouch:
		pressed = event.pressed
		pos = make_input_local(event).position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		pos = make_input_local(event).position
	if not pressed or player == null:
		return
	_handle_click(pos)

func _handle_click(pos: Vector2) -> void:
	if CLOSE_RECT.has_point(pos):
		if game != null:
			game.close_panel()
		return

	if BENCH_RECT.has_point(pos):
		if game != null and game.has_method("open_bench"):
			game.open_bench()
		return

	if PREV_RECT.has_point(pos):
		page = maxi(0, page - 1)
		_clear_sel()
		queue_redraw()
		return
	if NEXT_RECT.has_point(pos):
		page = mini(_pages() - 1, page + 1)
		_clear_sel()
		queue_redraw()
		return

	for i in range(ITEMS.CURRENCY_ORDER.size()):
		if _currency_rect(i).has_point(pos):
			var cid := str(ITEMS.CURRENCY_ORDER[i])
			var have: int = int(player.currency.get(cid, 0))
			if have <= 0:
				hint_text = "%s 数量不足，分解装备或打怪可以获得" % str(ITEMS.CURRENCY[cid]["name"])
				result_text = ""
				queue_redraw()
				return
			if selected_currency == cid:
				selected_currency = ""
				hint_text = "已取消选择"
			else:
				selected_currency = cid
				hint_text = "已选中 %s，点一件物品施加（剩 %d）" % [str(ITEMS.CURRENCY[cid]["name"]), have]
				if sel_mode != "none":
					_apply()
			queue_redraw()
			return

	# equipped items
	for slot in ITEMS.SLOTS:
		var idx: int = ITEMS.SLOTS.find(str(slot))
		if _item_rect(idx).has_point(pos):
			if not player.equipment.has(str(slot)):
				hint_text = "%s 位置没有装备" % str(ITEMS.SLOT_NAMES[str(slot)])
				queue_redraw()
				return
			sel_mode = "equip"
			sel_slot = str(slot)
			sel_index = -1
			if selected_currency != "":
				_apply()
			else:
				hint_text = "已选中装备，再点左侧通货施加"
			queue_redraw()
			return

	# bag items (4 equipped rows first, then 12 bag slots)
	for i in range(ITEM_PER_PAGE):
		var cell := ITEM_COLS + i
		if _item_rect(cell).has_point(pos):
			var idx2 := _stash_index_at(i)
			if idx2 >= player.stash.size():
				hint_text = "空格子"
				queue_redraw()
				return
			sel_mode = "stash"
			sel_index = idx2
			sel_slot = ""
			if selected_currency != "":
				_apply()
			else:
				hint_text = "已选中背包装备，再点左侧通货施加"
			queue_redraw()
			return

func _persist() -> void:
	if game == null:
		return
	if game.has_method("save_now"):
		game.save_now()
	elif game.has_method("flush_save"):
		game.flush_save()

func _apply() -> void:
	var item := selected_item()
	if item.is_empty():
		result_text = "没有选中物品"
		result_ok = false
		return
	var cid := selected_currency
	if cid == "":
		return
	if int(player.currency.get(cid, 0)) <= 0:
		result_text = "%s 数量不足" % str(ITEMS.CURRENCY[cid]["name"])
		result_ok = false
		selected_currency = ""
		return

	var before := ITEMS.item_name(item)
	var res: Dictionary = ITEMS.apply_currency(cid, item)
	var cur_name := str(ITEMS.CURRENCY[cid]["name"])
	if bool(res["ok"]):
		var have: int = int(player.currency.get(cid, 1)) - 1
		if have <= 0:
			player.currency.erase(cid)
			selected_currency = ""
		else:
			player.currency[cid] = have
		player.recalc_equipment()
		result_text = "%s → %s：%s" % [cur_name, str(res["msg"]), ITEMS.item_name(item)]
		if ITEMS.item_name(item) == before and ITEMS.item_name(item) != "":
			pass
		result_ok = true
		hint_text = "施加成功"
	else:
		result_text = "%s 无法使用：%s" % [cur_name, str(res["msg"])]
		result_ok = false
		hint_text = "换一种通货，或换一件物品试试"
		if int(player.currency.get(cid, 0)) <= 0:
			selected_currency = ""
	_persist()
	queue_redraw()

func _draw() -> void:
	SKIN.backdrop(self, Rect2(Vector2.ZERO, Vector2(1280, 720)))
	SKIN.grid(self, Rect2(Vector2.ZERO, Vector2(1280, 720)), 64.0, Color(0.09, 0.14, 0.24, 0.20))
	SKIN.glow(self, Vector2(1180, 20), 320.0, Color(0.16, 0.44, 0.90))
	SKIN.glow(self, Vector2(50, 710), 320.0, Color(0.44, 0.20, 0.62))
	draw_string(UI.FONT, Vector2(36, 54), "通 货 与 做 装", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, UI.C_GOLD)
	draw_string(UI.FONT, Vector2(36, 82), "通货和背包是分开的两套东西；选通货 → 点物品立即生效，结果会写在下面", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.C_DIM)

	SKIN.slab(self, CLOSE_RECT, 9.0, Color(0.10, 0.16, 0.28, 0.95), Color(0.35, 0.65, 1.0, 0.6), 2.0)
	draw_string(UI.FONT, Vector2(CLOSE_RECT.position.x, CLOSE_RECT.position.y + 31), "关闭", HORIZONTAL_ALIGNMENT_CENTER, CLOSE_RECT.size.x, 20, UI.C_TEXT)

	SKIN.slab(self, BENCH_RECT, 9.0, Color(0.12, 0.20, 0.28, 0.95), Color(1.0, 0.84, 0.42, 0.9), 2.0)
	draw_string(UI.FONT, Vector2(BENCH_RECT.position.x, BENCH_RECT.position.y + 30), "工艺台 · 指定词缀", HORIZONTAL_ALIGNMENT_CENTER, BENCH_RECT.size.x, 18, Color(1.0, 0.88, 0.55))

	if player == null:
		return

	for i in range(ITEMS.CURRENCY_ORDER.size()):
		var cid := str(ITEMS.CURRENCY_ORDER[i])
		var rect := _currency_rect(i)
		var count: int = int(player.currency.get(cid, 0))
		var data: Dictionary = ITEMS.CURRENCY[cid]
		var col: Color = data["color"]
		draw_rect(rect, Color(0.06, 0.09, 0.14, 0.95))
		var border := Color(0.20, 0.26, 0.36)
		if selected_currency == cid:
			border = Color(1.0, 0.90, 0.45)
		elif count > 0:
			border = col
		draw_rect(rect, border, false, 3.0 if selected_currency == cid else 2.0)
		draw_circle(rect.position + Vector2(12, 16), 6.0, col if count > 0 else Color(0.26, 0.30, 0.38))
		draw_string(UI.FONT, Vector2(rect.position.x + 24, rect.position.y + 20), str(data["name"]), HORIZONTAL_ALIGNMENT_LEFT, 92, 13, UI.C_TEXT if count > 0 else Color(0.42, 0.46, 0.55))
		draw_string(UI.FONT, Vector2(rect.position.x + 8, rect.position.y + 44), "x %d" % count, HORIZONTAL_ALIGNMENT_LEFT, 60, 16, UI.C_GOLD if count > 0 else Color(0.38, 0.42, 0.50))

	# item list: 4 equipped + 12 bag slots per page
	for i in range(ITEMS.SLOTS.size()):
		var slot := str(ITEMS.SLOTS[i])
		var r := _item_rect(i)
		var item = player.equipment.get(slot, null)
		if item == null:
			SKIN.slab(self, r, 9.0, Color(0.05, 0.07, 0.11, 0.9), Color(0.18, 0.22, 0.30), 1.0)
			draw_string(UI.FONT, Vector2(r.position.x, r.position.y + 44), "%s · 空" % str(ITEMS.SLOT_NAMES[slot]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, Color(0.38, 0.44, 0.54))
		else:
			_draw_item_card(r, item, str(ITEMS.SLOT_NAMES[slot]), sel_mode == "equip" and sel_slot == slot)

	for i in range(ITEM_PER_PAGE):
		var r2 := _item_rect(ITEM_COLS + i)
		var idx := _stash_index_at(i)
		if idx < player.stash.size():
			_draw_item_card(r2, player.stash[idx], "", sel_mode == "stash" and sel_index == idx)
		else:
			SKIN.slab(self, r2, 9.0, Color(0.035, 0.05, 0.08, 0.8), Color(0.12, 0.16, 0.22), 1.0)

			SKIN.slab(self, PREV_RECT, 9.0, Color(0.07, 0.11, 0.18, 0.95), Color(0.30, 0.52, 0.85, 0.55), 2.0)
	draw_string(UI.FONT, Vector2(PREV_RECT.position.x, PREV_RECT.position.y + 28), "◀", HORIZONTAL_ALIGNMENT_CENTER, PREV_RECT.size.x, 18, UI.C_TEXT)
	SKIN.slab(self, PAGE_BOX, 9.0, Color(0.07, 0.11, 0.18, 0.95), Color(0.30, 0.52, 0.85, 0.7), 2.0)
	draw_string(UI.FONT, Vector2(PAGE_BOX.position.x, PAGE_BOX.position.y + 28), "背包 %d/%d 页" % [page + 1, _pages()], HORIZONTAL_ALIGNMENT_CENTER, PAGE_BOX.size.x, 17, UI.C_TEXT)
	SKIN.slab(self, NEXT_RECT, 9.0, Color(0.07, 0.11, 0.18, 0.95), Color(0.30, 0.52, 0.85, 0.55), 2.0)
	draw_string(UI.FONT, Vector2(NEXT_RECT.position.x, NEXT_RECT.position.y + 28), "▶", HORIZONTAL_ALIGNMENT_CENTER, NEXT_RECT.size.x, 18, UI.C_TEXT)

	# detail + result
	SKIN.slab(self, DETAIL, 9.0, Color(0.035, 0.055, 0.095, 1.0), Color(0.24, 0.40, 0.62, 0.8), 2.0)

	var item_sel := selected_item()
	if item_sel.is_empty():
		draw_string(UI.FONT, Vector2(DETAIL.position.x + 20, DETAIL.position.y + 38), "未选中物品", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.45, 0.52, 0.62))
	else:
		var rarity: int = int(item_sel["rarity"])
		var col2: Color = ITEMS.RARITY_COLORS[clampi(rarity, 0, 3)]
		draw_string(UI.FONT, Vector2(DETAIL.position.x + 20, DETAIL.position.y + 36), ITEMS.item_name(item_sel), HORIZONTAL_ALIGNMENT_LEFT, 720, 21, col2)
		var list: Array = ITEMS.all_affixes(item_sel)
		if list.is_empty():
			draw_string(UI.FONT, Vector2(DETAIL.position.x + 20, DETAIL.position.y + 64), "无词缀 · %s" % ITEMS.RARITY_NAMES[clampi(rarity, 0, 3)], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UI.C_DIM)
		else:
			for i in range(list.size()):
				var a: Dictionary = list[i]
				var cx := DETAIL.position.x + 20.0 + float(int(i / 3)) * 380.0
				var cy := DETAIL.position.y + 64.0 + float(i % 3) * 20.0
				draw_string(UI.FONT, Vector2(cx, cy), ITEMS.affix_text_tagged(a), HORIZONTAL_ALIGNMENT_LEFT, 360, 15, Color(0.82, 0.86, 0.92))

	if ITEMS.is_unique(item_sel):
		draw_string(UI.FONT, Vector2(DETAIL.position.x + 700, DETAIL.position.y + 36), "暗金 · 仅神圣石/品质石可用", HORIZONTAL_ALIGNMENT_LEFT, 460, 15, Color(1.0, 0.66, 0.32))

	if result_text != "":
		var rc := Color(0.55, 1.0, 0.72) if result_ok else Color(1.0, 0.55, 0.5)
		draw_string(UI.FONT, Vector2(DETAIL.position.x + 20, DETAIL.position.y + 128), result_text, HORIZONTAL_ALIGNMENT_LEFT, 1160, 20, rc)
	else:
		draw_string(UI.FONT, Vector2(DETAIL.position.x + 20, DETAIL.position.y + 128), hint_text, HORIZONTAL_ALIGNMENT_LEFT, 1160, 18, Color(0.62, 0.78, 0.95))

func _draw_item_card(rect: Rect2, item: Dictionary, tag: String, selected: bool) -> void:
	var rarity: int = int(item["rarity"])
	var col: Color = ITEMS.RARITY_COLORS[clampi(rarity, 0, 3)]
	SKIN.slab(self, rect, 9.0, Color(0.05, 0.07, 0.11, 0.95), Color(1.0, 0.90, 0.45) if selected else col, 3.0 if selected else 2.0)
	var title: String = "未鉴定" if not ITEMS.is_identified(item) else ITEMS.short_name(item, 7 if tag != "" else 9)
	if tag != "":
		title = "%s %s" % [tag, title]
	draw_string(UI.FONT, Vector2(rect.position.x + 8, rect.position.y + 21), title, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 16, 14, col)
	var q: int = int(item["quality"])
	if q > 0:
		draw_string(UI.FONT, Vector2(rect.position.x + rect.size.x - 46, rect.position.y + 21), "%d%%" % q, HORIZONTAL_ALIGNMENT_RIGHT, 38, 12, UI.C_GREEN)
	var list: Array = ITEMS.all_affixes(item)
	var y := rect.position.y + 42.0
	if not ITEMS.is_identified(item):
		draw_string(UI.FONT, Vector2(rect.position.x + 8, y), "未鉴定", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 16, 13, Color(0.95, 0.85, 0.55))
		return
	if list.is_empty():
		draw_string(UI.FONT, Vector2(rect.position.x + 8, y), "无词缀", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 16, 13, Color(0.45, 0.50, 0.58))
		return
	for a in list:
		if y > rect.position.y + rect.size.y - 4.0:
			break
		draw_string(UI.FONT, Vector2(rect.position.x + 8, y), ITEMS.affix_text(a), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 16, 13, Color(0.80, 0.84, 0.90))
		y += 15.0
