extends Control

## CardPick: in-run level up, pick 1 of 3 temporary blessings (buff style).

const UI := preload("res://scripts/Ui.gd")

const W := 340.0
const H := 306.0
const Y := 214.0
const XS := [96.0, 470.0, 844.0]

const POOL := [
	{"id": "power", "name": "凶暴", "desc": "伤害 +12%", "color": Color(1.0, 0.55, 0.35)},
	{"id": "haste", "name": "疾法", "desc": "攻击速度 +8%", "color": Color(1.0, 0.82, 0.35)},
	{"id": "multi", "name": "多重投射", "desc": "弹道 +1", "color": Color(0.55, 0.88, 1.0)},
	{"id": "chain", "name": "连锁", "desc": "连锁次数 +1", "color": Color(0.62, 0.78, 1.0)},
	{"id": "vitality", "name": "生命涌流", "desc": "最大生命 +25", "color": Color(0.95, 0.42, 0.5)},
	{"id": "swift", "name": "疾风", "desc": "移动速度 +7%", "color": Color(0.55, 1.0, 0.85)},
	{"id": "crit", "name": "精准", "desc": "暴击率 +6%", "color": Color(1.0, 0.92, 0.45)},
	{"id": "critdmg", "name": "致命", "desc": "暴击伤害 +35%", "color": Color(1.0, 0.72, 0.4)},
	{"id": "pickup", "name": "磁吸", "desc": "拾取范围 +45", "color": Color(0.72, 0.85, 1.0)},
	{"id": "greed", "name": "贪婪", "desc": "金币获取 +25%", "color": Color(1.0, 0.85, 0.3)},
	{"id": "regen", "name": "再生", "desc": "每秒回复 +0.6 生命", "color": Color(0.6, 1.0, 0.7)},
	{"id": "leech", "name": "嗜血", "desc": "击杀回复 +1.5 生命", "color": Color(0.9, 0.45, 0.55)},
	{"id": "ignite", "name": "火焰灌注", "desc": "技能附带火焰，命中点燃", "color": Color(1.0, 0.55, 0.2)},
]

var game = null
var player = null
var picks: Array = []
var hover := -1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	queue_redraw()

func open_for(p) -> void:
	player = p
	picks = []
	var pool: Array = []
	for i in range(POOL.size()):
		pool.append(i)
	pool.shuffle()
	for i in range(3):
		picks.append(POOL[int(pool[i])])
	queue_redraw()

func _card_rect(i: int) -> Rect2:
	return Rect2(Vector2(float(XS[i]), Y), Vector2(W, H))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var m: Vector2 = make_input_local(event).position
		var new_hover := -1
		for i in range(3):
			if _card_rect(i).has_point(m):
				new_hover = i
		if new_hover != hover:
			hover = new_hover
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

	for i in range(3):
		if _card_rect(i).has_point(pos):
			_choose(i)
			return

func _choose(index: int) -> void:
	if index < 0 or index >= picks.size():
		return
	var pick: Dictionary = picks[index]
	if player != null and is_instance_valid(player):
		player.apply_buff(str(pick["id"]))
	if game != null:
		game.close_cards(str(pick["name"]))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.07, 0.94))

	draw_string(UI.FONT, Vector2(0, 96), "等级提升", HORIZONTAL_ALIGNMENT_CENTER, 1280, 44, UI.C_GOLD)
	var sub := "选择一项临时祝福，本局有效"
	if player != null:
		sub = "局内等级 %d　·　选择一项临时祝福（仅本局有效）" % int(player.run_level)
	draw_string(UI.FONT, Vector2(0, 140), sub, HORIZONTAL_ALIGNMENT_CENTER, 1280, 22, UI.C_DIM)

	var names := ["一", "二", "三"]
	for i in range(3):
		if i >= picks.size():
			continue
		var data: Dictionary = picks[i]
		var rect: Rect2 = _card_rect(i)
		var col: Color = data["color"]
		var fill := Color(0.05, 0.08, 0.13, 0.98)
		draw_rect(rect, fill)
		draw_rect(rect, col if hover == i else Color(col.r, col.g, col.b, 0.55), false, 4.0 if hover == i else 2.0)

		draw_string(UI.FONT, Vector2(rect.position.x, rect.position.y + 46), "选 %s" % names[i], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 20, UI.C_DIM)
		draw_string(UI.FONT, Vector2(rect.position.x, rect.position.y + 96), str(data["name"]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 34, col)

		draw_circle(Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 158), 34.0, Color(col.r, col.g, col.b, 0.18))
		draw_arc(Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 158), 34.0, 0.0, TAU, 36, col, 3.0)

		draw_string(UI.FONT, Vector2(rect.position.x + 16, rect.position.y + 238), str(data["desc"]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 32, 22, UI.C_TEXT)

		var stacks := 0
		if player != null:
			stacks = int(player.buffs.get(str(data["id"]), 0))
		if stacks > 0:
			draw_string(UI.FONT, Vector2(rect.position.x + 16, rect.position.y + 274), "已叠加 %d 层" % stacks, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 32, 17, UI.C_DIM)

	draw_string(UI.FONT, Vector2(0, 616), "点击卡片选择", HORIZONTAL_ALIGNMENT_CENTER, 1280, 20, Color(0.45, 0.55, 0.70))
