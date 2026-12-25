extends Control

## CardPanel: 命运卡收集与兑换（v16）。12 套卡，每套 8 张，凑满点卡片兑换。

const UI := preload("res://scripts/Ui.gd")
const SKIN := preload("res://scripts/Skin.gd")
const CARDS := preload("res://scripts/Cards.gd")

const CLOSE_RECT := Rect2(1108, 26, 140, 46)
const COLS := 4
const CARD_W := 286.0
const CARD_H := 178.0
const X0 := 52.0
const Y0 := 116.0
const GAP_X := 8.0
const GAP_Y := 10.0

var game = null
var profile = null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	queue_redraw()

func refresh() -> void:
	queue_redraw()

func _cards() -> Dictionary:
	if game == null:
		return {}
	var d = game.data.get("cards", {})
	if typeof(d) != TYPE_DICTIONARY:
		d = {}
		game.data["cards"] = d
	return d

func _card_rect(i: int) -> Rect2:
	var col := i % COLS
	var row := i / COLS
	return Rect2(Vector2(X0 + float(col) * (CARD_W + GAP_X), Y0 + float(row) * (CARD_H + GAP_Y)), Vector2(CARD_W, CARD_H))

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
			game.close_cards()
		return
	for i in range(CARDS.ORDER.size()):
		if _card_rect(i).has_point(pos):
			_try_claim(str(CARDS.ORDER[i]))
			return

func _try_claim(id: String) -> void:
	if game == null or profile == null:
		return
	var have := int(_cards().get(id, 0))
	if have < CARDS.NEED:
		_popup("还差 %d 张「%s」" % [CARDS.NEED - have, CARDS.card_name(id)])
		return
	var msg := CARDS.claim(id, profile, game.data)
	var list := _cards()
	list[id] = have - CARDS.NEED
	game.data["cards"] = list
	game.save_now()
	if game.has_method("sync_profile"):
		game.sync_profile()
	_popup(msg)
	queue_redraw()

func _popup(msg: String) -> void:
	if game != null and game.has_method("spawn_popup"):
		game.spawn_popup(msg, Vector2(640, 640), Color(1.0, 0.88, 0.50), 20)
	queue_redraw()

func _draw() -> void:
	SKIN.backdrop(self, Rect2(Vector2.ZERO, Vector2(1280, 720)))
	SKIN.grid(self, Rect2(Vector2.ZERO, Vector2(1280, 720)), 64.0, Color(0.09, 0.14, 0.24, 0.20))
	SKIN.glow(self, Vector2(1180, 20), 320.0, Color(0.16, 0.44, 0.90))
	SKIN.glow(self, Vector2(50, 710), 320.0, Color(0.44, 0.20, 0.62))
	draw_rect(Rect2(0, 0, 1280, 98), Color(0.02, 0.04, 0.07, 0.94))
	draw_string(UI.FONT, Vector2(34, 46), "命 运 卡", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, UI.C_GOLD)

	var owned := _cards()
	var kinds := 0
	var total := 0
	for id in CARDS.ORDER:
		var n := int(owned.get(id, 0))
		if n > 0:
			kinds += 1
		total += n
	draw_string(UI.FONT, Vector2(34, 80), "已收集 %d / %d 种　·　共 %d 张　·　每套 %d 张，凑满点卡片兑换" % [kinds, CARDS.ORDER.size(), total, CARDS.NEED], HORIZONTAL_ALIGNMENT_LEFT, 1000, 16, UI.C_DIM)

	SKIN.slab(self, CLOSE_RECT, 9.0, Color(0.10, 0.16, 0.28, 0.95), Color(0.35, 0.65, 1.0, 0.6), 2.0)
	draw_string(UI.FONT, Vector2(CLOSE_RECT.position.x, CLOSE_RECT.position.y + 31), "关闭", HORIZONTAL_ALIGNMENT_CENTER, CLOSE_RECT.size.x, 20, UI.C_TEXT)

	for i in range(CARDS.ORDER.size()):
		_draw_card(i, str(CARDS.ORDER[i]), int(owned.get(str(CARDS.ORDER[i]), 0)))

	var tip := "卡牌来源：普通怪 0.45%　·　精英 4.5%　·　首领必掉 1~2 张　·　卡池随地图阶级开放（T5 开二档，T9 开三档）"
	draw_string(UI.FONT, Vector2(52, 700), tip, HORIZONTAL_ALIGNMENT_LEFT, 1170, 14, Color(0.45, 0.55, 0.68))

func _draw_card(i: int, id: String, have: int) -> void:
	var rect := _card_rect(i)
	var c: Dictionary = CARDS.get_card(id)
	var col := CARDS.color_of(id)
	var ready := have >= CARDS.NEED
	var dim := have <= 0
	draw_rect(rect, Color(0.05, 0.09, 0.15, 0.98))
	var edge := Color(col.r, col.g, col.b, 0.30 if dim else 0.85)
	if ready:
		edge = Color(1.0, 0.90, 0.45, 1.0)
	draw_rect(rect, edge, false, 2.6 if ready else 1.6)
	draw_rect(Rect2(rect.position, Vector2(6, rect.size.y)), Color(col.r, col.g, col.b, 0.35 if dim else 0.95))

	# 卡面装饰：右上角档位
	var tier := int(c.get("tier", 1))
	var tier_names: Array = ["一档", "二档", "三档"]
	var tier_txt: String = str(tier_names[clampi(tier - 1, 0, 2)])
	draw_string(UI.FONT, Vector2(rect.position.x + rect.size.x - 62, rect.position.y + 24), tier_txt, HORIZONTAL_ALIGNMENT_RIGHT, 50, 12, Color(col.r, col.g, col.b, 0.55 if dim else 0.95))

	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 40), str(c.get("name", id)), HORIZONTAL_ALIGNMENT_LEFT, 210, 22, Color(col.r, col.g, col.b, 0.45 if dim else 1.0))

	# 奖励
	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 74), "奖励", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.50, 0.60, 0.74))
	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 98), str(c.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, 250, 17, UI.C_TEXT if not dim else Color(0.55, 0.60, 0.70))

	# 进度条
	var base := Rect2(rect.position.x + 18, rect.position.y + 118, rect.size.x - 36, 12)
	draw_rect(base, Color(0.10, 0.14, 0.20))
	var ratio := clampf(float(have) / float(CARDS.NEED), 0.0, 1.0)
	if ratio > 0.0:
		draw_rect(Rect2(base.position, Vector2(base.size.x * ratio, base.size.y)), Color(col.r, col.g, col.b, 0.9))
	draw_rect(base, Color(col.r, col.g, col.b, 0.45), false, 1.0)
	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 152), "%d / %d" % [have, CARDS.NEED], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.C_TEXT if not dim else Color(0.5, 0.55, 0.64))
	if ready:
		draw_string(UI.FONT, Vector2(rect.position.x + rect.size.x - 96, rect.position.y + 152), "点卡兑换", HORIZONTAL_ALIGNMENT_RIGHT, 78, 16, Color(1.0, 0.90, 0.45))
	elif dim:
		draw_string(UI.FONT, Vector2(rect.position.x + rect.size.x - 96, rect.position.y + 152), "未获得", HORIZONTAL_ALIGNMENT_RIGHT, 78, 14, Color(0.45, 0.50, 0.60))
