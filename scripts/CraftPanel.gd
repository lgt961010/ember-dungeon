extends Control

## CraftPanel: equipment slots, stash and currency crafting UI.

const UI := preload("res://scripts/Ui.gd")
const SKIN := preload("res://scripts/Skin.gd")
const ITEMS := preload("res://scripts/Items.gd")

const CLOSE_RECT := Rect2(1104, 34, 144, 50)
const EQUIP_RECTS := [
	Rect2(40, 104, 320, 120),
	Rect2(40, 232, 320, 120),
	Rect2(40, 360, 320, 120),
	Rect2(40, 488, 320, 120),
]
const STASH_X := [400.0, 636.0]
const ROW_Y := [104.0, 232.0, 360.0, 488.0]
const STASH_W := 224.0
const STASH_H := 120.0
const CUR_X := [880.0, 1012.0, 1144.0]
const CUR_Y := [100.0, 194.0, 288.0, 382.0]
const CUR_W := 122.0
const CUR_H := 88.0

var player = null
var game = null
var selected_currency := ""
var hint_text := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	queue_redraw()

func refresh() -> void:
	queue_redraw()

func _stash_rect(index: int) -> Rect2:
	var col: int = index % 2
	var row: int = int(index / 2)
	return Rect2(Vector2(STASH_X[col], ROW_Y[row]), Vector2(STASH_W, STASH_H))

func _currency_rect(index: int) -> Rect2:
	var col: int = index % 3
	var row: int = int(index / 3)
	return Rect2(Vector2(CUR_X[col], CUR_Y[row]), Vector2(CUR_W, CUR_H))

func _slot_rect(slot: String) -> Rect2:
	var i: int = ITEMS.SLOTS.find(slot)
	if i < 0:
		i = 0
	return EQUIP_RECTS[i]

func _gui_input(event: InputEvent) -> void:

	# 手机上一次手指点击会同时产生“触摸事件”和一颗系统合成的鼠标事件，两者都送到这里。
	# 辅助石 / 战术石是“切换”语义，处理两次就会装上又立刻卸下，所以要严格只吃一份：
	# 统一只认鼠标事件（桌面鼠标 + 系统为触摸合成的鼠标），丢弃原生触摸事件。
	if event is InputEventScreenTouch:
		return
	var pressed := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
	elif event is InputEventScreenTouch:
		pressed = event.pressed
	if not pressed or player == null:
		return
	var local: Vector2 = make_input_local(event).position
	_handle_click(local)

func _handle_click(local: Vector2) -> void:
	if CLOSE_RECT.has_point(local):
		if game != null:
			game.close_panel()
		return

	for i in range(ITEMS.CURRENCY_ORDER.size()):
		if _currency_rect(i).has_point(local):
			var cid := str(ITEMS.CURRENCY_ORDER[i])
			var have: int = int(player.currency.get(cid, 0))
			if have <= 0:
				hint_text = "%s 数量不足" % str(ITEMS.CURRENCY[cid]["name"])
			elif selected_currency == cid:
				selected_currency = ""
				hint_text = "已取消选择"
			else:
				selected_currency = cid
				hint_text = "已选中 %s，点击装备使用" % str(ITEMS.CURRENCY[cid]["name"])
			queue_redraw()
			return

	for slot in ITEMS.SLOTS:
		if _slot_rect(str(slot)).has_point(local):
			var item = player.equipment.get(str(slot), null)
			if item == null:
				return
			if selected_currency != "":
				_apply_currency_to(item)
			else:
				if player.unequip(str(slot)):
					hint_text = "卸下 %s" % ITEMS.item_name(item)
				else:
					hint_text = "背包已满，无法卸下"
			queue_redraw()
			return

	for i in range(player.stash.size()):
		if i >= 8:
			break
		if _stash_rect(i).has_point(local):
			var item = player.stash[i]
			if selected_currency != "":
				_apply_currency_to(item)
			else:
				player.equip_from_stash(i)
				hint_text = "已装备"
			queue_redraw()
			return

func _apply_currency_to(item: Dictionary) -> void:
	var cid := selected_currency
	var result: Dictionary = ITEMS.apply_currency(cid, item)
	if bool(result["ok"]):
		var have: int = int(player.currency.get(cid, 0))
		player.currency[cid] = maxi(0, have - 1)
		if int(player.currency.get(cid, 0)) <= 0:
			player.currency.erase(cid)
			selected_currency = ""
	else:
		selected_currency = ""
	hint_text = str(result["msg"])
	player.recalc_equipment()

func _draw() -> void:
	SKIN.backdrop(self, Rect2(Vector2.ZERO, Vector2(1280, 720)))
	SKIN.grid(self, Rect2(Vector2.ZERO, Vector2(1280, 720)), 64.0, Color(0.09, 0.14, 0.24, 0.20))
	SKIN.glow(self, Vector2(1180, 20), 320.0, Color(0.16, 0.44, 0.90))
	SKIN.glow(self, Vector2(50, 710), 320.0, Color(0.44, 0.20, 0.62))
	draw_string(UI.FONT, Vector2(40, 56), "装 备 与 通 货", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, UI.C_GOLD)
	draw_string(UI.FONT, Vector2(40, 84), "左：已装备    中：背包    右：通货（先点通货再点装备）", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.C_DIM)

	SKIN.slab(self, CLOSE_RECT, 9.0, Color(0.10, 0.16, 0.28, 0.95), Color(0.35, 0.65, 1.0, 0.6), 2.0)
	draw_string(UI.FONT, Vector2(CLOSE_RECT.position.x, CLOSE_RECT.position.y + 33), "关闭继续", HORIZONTAL_ALIGNMENT_CENTER, CLOSE_RECT.size.x, 21, UI.C_TEXT)

	if player == null:
		return

	for i in range(ITEMS.SLOTS.size()):
		var slot := str(ITEMS.SLOTS[i])
		var rect: Rect2 = EQUIP_RECTS[i]
		var item = player.equipment.get(slot, null)
		var slot_label := str(ITEMS.SLOT_NAMES[slot])
		if item == null:
			SKIN.slab(self, rect, 9.0, Color(0.06, 0.08, 0.12, 0.9), Color(0.22, 0.28, 0.38), 2.0)
			draw_string(UI.FONT, Vector2(rect.position.x, rect.position.y + 64), slot_label + " · 空", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 20, Color(0.38, 0.44, 0.54))
		else:
			_draw_item(rect, item, slot)

	for i in range(8):
		var rect := _stash_rect(i)
		if i < player.stash.size():
			_draw_item(rect, player.stash[i], "")
		else:
			SKIN.slab(self, rect, 9.0, Color(0.04, 0.06, 0.10, 0.85), Color(0.16, 0.20, 0.28), 1.0)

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
		draw_rect(rect, border, false, 2.0)
		draw_circle(rect.position + Vector2(20, 22), 9.0, col if count > 0 else Color(0.28, 0.32, 0.40))
		draw_string(UI.FONT, Vector2(rect.position.x + 36, rect.position.y + 28), str(data["name"]), HORIZONTAL_ALIGNMENT_LEFT, 84, 15, UI.C_TEXT if count > 0 else Color(0.42, 0.46, 0.55))
		draw_string(UI.FONT, Vector2(rect.position.x + 12, rect.position.y + 62), "x %d" % count, HORIZONTAL_ALIGNMENT_LEFT, 60, 18, UI.C_GOLD if count > 0 else Color(0.38, 0.42, 0.50))

	var tip := hint_text
	if tip == "":
		tip = "点击通货选中，再点装备或背包装备即可施加"
	draw_string(UI.FONT, Vector2(40, 662), tip, HORIZONTAL_ALIGNMENT_LEFT, 1100, 20, Color(0.68, 0.86, 1.0))

func _draw_item(rect: Rect2, item: Dictionary, slot_hint: String) -> void:
	var rarity: int = int(item["rarity"])
	var col: Color = ITEMS.RARITY_COLORS[clampi(rarity, 0, 3)]
	SKIN.slab(self, rect, 9.0, Color(0.05, 0.07, 0.11, 0.95), col, 2.0)
	var title: String = ITEMS.item_name(item)
	if slot_hint != "" and ITEMS.SLOT_NAMES.has(slot_hint):
		title = "%s  %s" % [str(ITEMS.SLOT_NAMES[slot_hint]), title]
	draw_string(UI.FONT, Vector2(rect.position.x + 10, rect.position.y + 22), title, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 20, 17, col)
	var q: int = int(item["quality"])
	if q > 0:
		draw_string(UI.FONT, Vector2(rect.position.x + rect.size.x - 44, rect.position.y + 22), "%d%%" % q, HORIZONTAL_ALIGNMENT_LEFT, 40, 14, UI.C_GREEN)

	var list: Array = item["affixes"]
	if list.is_empty():
		draw_string(UI.FONT, Vector2(rect.position.x + 10, rect.position.y + 48), "无词缀", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 20, 14, Color(0.45, 0.50, 0.58))
		return
	var y := rect.position.y + 46.0
	for a in list:
		if y > rect.position.y + rect.size.y - 6.0:
			break
		var text: String = ITEMS.affix_text(a)
		draw_string(UI.FONT, Vector2(rect.position.x + 10, y), text, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 20, 14, Color(0.80, 0.84, 0.90))
		y += 15.0
