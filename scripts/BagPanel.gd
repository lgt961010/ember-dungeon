extends Control

## BagPanel: equipment slots + a real inventory (24 slots per page, 3 pages),
## with equip / unequip, sell for gold and break down into currency.

const UI := preload("res://scripts/Ui.gd")
const ITEMS := preload("res://scripts/Items.gd")

const CLOSE_RECT := Rect2(1108, 22, 140, 46)
const EQUIP_RECTS := [
	Rect2(36, 112, 252, 100),
	Rect2(36, 222, 252, 100),
	Rect2(36, 332, 252, 100),
	Rect2(36, 442, 252, 100),
]
const GRID_X := 304.0
const GRID_Y := 112.0
const CELL_W := 132.0
const CELL_H := 100.0
const CELL_GAP := 6.0
const COLS := 6
const ROWS := 4
const PER_PAGE := COLS * ROWS

const PAGE_BOX := Rect2(1138, 112, 104, 44)
const PREV_RECT := Rect2(1138, 166, 48, 44)
const NEXT_RECT := Rect2(1194, 166, 48, 44)

const DETAIL := Rect2(36, 552, 1208, 152)
const ACT_PRIMARY := Rect2(870, 564, 108, 46)
const ACT_SELL := Rect2(986, 564, 108, 46)
const ACT_BREAK := Rect2(1102, 564, 118, 46)

var player = null
var game = null
var page := 0
var sel_mode := "none"
var sel_slot := ""
var sel_index := -1
var hint_text := "点物品选中，再用右侧按钮操作"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	queue_redraw()

func refresh() -> void:
	queue_redraw()

func _pages() -> int:
	if player == null:
		return 1
	var total: int = player.stash.size()
	return maxi(1, int(ceil(float(total) / float(PER_PAGE))))

func _cell_rect(i: int) -> Rect2:
	var col: int = i % COLS
	var row: int = int(i / COLS)
	return Rect2(Vector2(GRID_X + float(col) * (CELL_W + CELL_GAP), GRID_Y + float(row) * (CELL_H + CELL_GAP)), Vector2(CELL_W, CELL_H))

func _slot_rect(slot: String) -> Rect2:
	var i: int = ITEMS.SLOTS.find(slot)
	if i < 0:
		i = 0
	return EQUIP_RECTS[i]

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
	var pressed := false
	var pos := Vector2.ZERO
	if event is InputEventScreenTouch:
		pressed = event.pressed
		pos = event.position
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

	for slot in ITEMS.SLOTS:
		if _slot_rect(str(slot)).has_point(pos):
			if player.equipment.has(str(slot)):
				sel_mode = "equip"
				sel_slot = str(slot)
				sel_index = -1
				hint_text = "已选中装备栏物品"
			else:
				hint_text = "%s 位置是空的" % str(ITEMS.SLOT_NAMES[str(slot)])
			queue_redraw()
			return

	for i in range(PER_PAGE):
		if _cell_rect(i).has_point(pos):
			var idx: int = page * PER_PAGE + i
			if idx < player.stash.size():
				sel_mode = "stash"
				sel_index = idx
				sel_slot = ""
				hint_text = "已选中：%s" % ITEMS.item_name(player.stash[idx])
			else:
				hint_text = "空格子　背包容量 %d" % ITEMS.STASH_CAP
			queue_redraw()
			return

	if ACT_PRIMARY.has_point(pos):
		_act_primary()
		return
	if ACT_SELL.has_point(pos):
		_act_sell()
		return
	if ACT_BREAK.has_point(pos):
		_act_break()
		return

func _persist() -> void:
	if game == null:
		return
	if game.has_method("save_now"):
		game.save_now()
	elif game.has_method("flush_save"):
		game.flush_save()

func _act_primary() -> void:
	if sel_mode == "none":
		hint_text = "先点一件物品"
		queue_redraw()
		return
	if sel_mode == "stash":
		var idx := sel_index
		player.equip_from_stash(idx)
		hint_text = "已装备"
		_clear_sel()
	else:
		if player.unequip(sel_slot):
			hint_text = "已卸下到背包"
			_clear_sel()
		else:
			hint_text = "背包已满，先卖掉或分解一些"
	queue_redraw()

func _act_sell() -> void:
	if sel_mode == "none":
		hint_text = "先点一件物品"
		queue_redraw()
		return
	var res: Dictionary
	if sel_mode == "stash":
		res = player.sell_stash_item(sel_index)
	else:
		res = player.sell_equipped(sel_slot)
	hint_text = str(res.get("msg", ""))
	if bool(res.get("ok", false)) and game != null:
		game.add_coin(int(res.get("gold", 0)))
	_clear_sel()
	_persist()
	queue_redraw()

func _act_break() -> void:
	if sel_mode == "none":
		hint_text = "先点一件物品"
		queue_redraw()
		return
	var res: Dictionary
	if sel_mode == "stash":
		res = player.decompose_stash_item(sel_index)
	else:
		res = player.decompose_equipped(sel_slot)
	hint_text = str(res.get("msg", ""))
	_clear_sel()
	_persist()
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.07, 0.995))
	draw_string(UI.FONT, Vector2(36, 54), "背 包", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, UI.C_GOLD)
	draw_string(UI.FONT, Vector2(36, 82), "左：装备栏　中：背包 24 格/页（共 72 格）　下：选中后装备 / 出售 / 分解", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.C_DIM)

	draw_rect(CLOSE_RECT, Color(0.10, 0.16, 0.28, 0.95))
	draw_rect(CLOSE_RECT, Color(0.35, 0.65, 1.0, 0.6), false, 2.0)
	draw_string(UI.FONT, Vector2(CLOSE_RECT.position.x, CLOSE_RECT.position.y + 31), "关闭", HORIZONTAL_ALIGNMENT_CENTER, CLOSE_RECT.size.x, 20, UI.C_TEXT)

	if player == null:
		return

	var cap: int = ITEMS.STASH_CAP
	var used: int = player.stash.size()

	for i in range(ITEMS.SLOTS.size()):
		var slot := str(ITEMS.SLOTS[i])
		var rect: Rect2 = EQUIP_RECTS[i]
		var item = player.equipment.get(slot, null)
		var slot_label := str(ITEMS.SLOT_NAMES[slot])
		if item == null:
			draw_rect(rect, Color(0.06, 0.08, 0.12, 0.9))
			draw_rect(rect, Color(0.22, 0.28, 0.38), false, 2.0)
			draw_string(UI.FONT, Vector2(rect.position.x, rect.position.y + 56), slot_label + " · 空", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 20, Color(0.38, 0.44, 0.54))
		else:
			_draw_item(rect, item, slot_label, sel_mode == "equip" and sel_slot == slot)

	for i in range(PER_PAGE):
		var rect2 := _cell_rect(i)
		var idx: int = page * PER_PAGE + i
		if idx < used:
			_draw_item(rect2, player.stash[idx], "", sel_mode == "stash" and sel_index == idx)
		else:
			draw_rect(rect2, Color(0.04, 0.06, 0.10, 0.85))
			draw_rect(rect2, Color(0.14, 0.18, 0.26), false, 1.0)

	# page box
	draw_rect(PAGE_BOX, Color(0.07, 0.11, 0.18, 0.95))
	draw_rect(PAGE_BOX, Color(0.30, 0.52, 0.85, 0.7), false, 2.0)
	draw_string(UI.FONT, Vector2(PAGE_BOX.position.x, PAGE_BOX.position.y + 30), "%d / %d 页" % [page + 1, _pages()], HORIZONTAL_ALIGNMENT_CENTER, PAGE_BOX.size.x, 18, UI.C_TEXT)

	draw_rect(PREV_RECT, Color(0.07, 0.11, 0.18, 0.95))
	draw_rect(PREV_RECT, Color(0.30, 0.52, 0.85, 0.55), false, 2.0)
	draw_string(UI.FONT, Vector2(PREV_RECT.position.x, PREV_RECT.position.y + 30), "◀", HORIZONTAL_ALIGNMENT_CENTER, PREV_RECT.size.x, 20, UI.C_TEXT)

	draw_rect(NEXT_RECT, Color(0.07, 0.11, 0.18, 0.95))
	draw_rect(NEXT_RECT, Color(0.30, 0.52, 0.85, 0.55), false, 2.0)
	draw_string(UI.FONT, Vector2(NEXT_RECT.position.x, NEXT_RECT.position.y + 30), "▶", HORIZONTAL_ALIGNMENT_CENTER, NEXT_RECT.size.x, 20, UI.C_TEXT)

	draw_string(UI.FONT, Vector2(1138, 254), "占用", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UI.C_DIM)
	draw_string(UI.FONT, Vector2(1138, 284), "%d / %d" % [used, cap], HORIZONTAL_ALIGNMENT_LEFT, 104, 22, UI.C_GOLD if used >= cap else UI.C_TEXT)

	# detail panel
	draw_rect(DETAIL, Color(0.035, 0.055, 0.095, 1.0))
	draw_rect(DETAIL, Color(0.24, 0.40, 0.62, 0.8), false, 2.0)

	var item_sel := selected_item()
	if item_sel.is_empty():
		draw_string(UI.FONT, Vector2(DETAIL.position.x + 20, DETAIL.position.y + 40), "未选中物品", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.45, 0.52, 0.62))
		draw_string(UI.FONT, Vector2(DETAIL.position.x + 20, DETAIL.position.y + 74), "点背包或装备栏里的物品，这里会显示词缀与三个操作按钮", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.C_DIM)
	else:
		_draw_detail(item_sel)

	draw_string(UI.FONT, Vector2(36, 712), hint_text, HORIZONTAL_ALIGNMENT_LEFT, 1180, 17, Color(0.68, 0.86, 1.0))

	# buttons
	var primary_text := "装备"
	if sel_mode == "equip":
		primary_text = "卸下"
	_button(ACT_PRIMARY, primary_text, Color(0.42, 0.78, 1.0))
	_button(ACT_SELL, "出售", Color(1.0, 0.82, 0.32))
	_button(ACT_BREAK, "分解", Color(0.62, 0.95, 0.72))

func _button(rect: Rect2, text: String, col: Color) -> void:
	draw_rect(rect, Color(0.08, 0.13, 0.21, 0.98))
	draw_rect(rect, Color(col.r, col.g, col.b, 0.75), false, 2.0)
	draw_string(UI.FONT, Vector2(rect.position.x, rect.position.y + 31), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 21, col)

func _draw_detail(item: Dictionary) -> void:
	var rarity: int = int(item["rarity"])
	var col: Color = ITEMS.RARITY_COLORS[clampi(rarity, 0, 2)]
	draw_string(UI.FONT, Vector2(DETAIL.position.x + 20, DETAIL.position.y + 40), ITEMS.item_name(item), HORIZONTAL_ALIGNMENT_LEFT, 700, 22, col)
	draw_string(UI.FONT, Vector2(DETAIL.position.x + 20, DETAIL.position.y + 68), "%s　物品等级 %d　品质 %d%%" % [
		str(ITEMS.SLOT_NAMES.get(str(item["slot"]), "")), int(item["ilvl"]), int(item["quality"])],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UI.C_DIM)

	var list: Array = item["affixes"]
	if list.is_empty():
		draw_string(UI.FONT, Vector2(DETAIL.position.x + 20, DETAIL.position.y + 100), "无词缀（可以用通货做装）", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.55, 0.60, 0.68))
	else:
		for i in range(list.size()):
			var a: Dictionary = list[i]
			var cx := DETAIL.position.x + 20.0 + float(int(i / 3)) * 400.0
			var cy := DETAIL.position.y + 96.0 + float(i % 3) * 22.0
			draw_string(UI.FONT, Vector2(cx, cy), ITEMS.affix_text(a), HORIZONTAL_ALIGNMENT_LEFT, 380, 16, Color(0.82, 0.86, 0.92))

	draw_string(UI.FONT, Vector2(DETAIL.position.x + 470, DETAIL.position.y + 40), "出售 %d 金币" % ITEMS.sell_value(item), HORIZONTAL_ALIGNMENT_LEFT, 340, 16, Color(0.85, 0.72, 0.35))

func _draw_item(rect: Rect2, item: Dictionary, slot_hint: String, selected: bool) -> void:
	var rarity: int = int(item["rarity"])
	var col: Color = ITEMS.RARITY_COLORS[clampi(rarity, 0, 2)]
	draw_rect(rect, Color(0.05, 0.07, 0.11, 0.95))
	draw_rect(rect, Color(1.0, 0.90, 0.45) if selected else col, false, 3.0 if selected else 2.0)
	var title: String = ITEMS.short_name(item, 9 if slot_hint != "" else 10)
	if slot_hint != "":
		title = "%s  %s" % [slot_hint, title]
	draw_string(UI.FONT, Vector2(rect.position.x + 8, rect.position.y + 22), title, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 16, 16, col)
	var q: int = int(item["quality"])
	if q > 0:
		draw_string(UI.FONT, Vector2(rect.position.x + rect.size.x - 40, rect.position.y + 22), "%d%%" % q, HORIZONTAL_ALIGNMENT_RIGHT, 34, 13, UI.C_GREEN)

	var list: Array = item["affixes"]
	if list.is_empty():
		draw_string(UI.FONT, Vector2(rect.position.x + 8, rect.position.y + 48), "无词缀", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 16, 13, Color(0.45, 0.50, 0.58))
		return
	var y := rect.position.y + 44.0
	for a in list:
		if y > rect.position.y + rect.size.y - 6.0:
			break
		draw_string(UI.FONT, Vector2(rect.position.x + 8, y), ITEMS.affix_text(a), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 16, 13, Color(0.80, 0.84, 0.90))
		y += 16.0
