extends Control

## TalentTree: passive skill tree with three branches and one keystone each.

const UI := preload("res://scripts/Ui.gd")

const ORIGIN := Vector2(640, 634)
const NODE_R := 25.0
const CLOSE_RECT := Rect2(1104, 34, 144, 50)

const NODES := [
	{"id": "t_dmg", "label": "伤害+8%", "pos": Vector2(520, 552), "prev": -1},
	{"id": "t_cast", "label": "攻速+6%", "pos": Vector2(446, 474), "prev": 0},
	{"id": "t_crit", "label": "暴击+7%", "pos": Vector2(378, 394), "prev": 1},
	{"id": "t_chain", "label": "连锁+1", "pos": Vector2(318, 314), "prev": 2},
	{"id": "t_critdmg", "label": "暴伤+30%", "pos": Vector2(272, 234), "prev": 3},
	{"id": "t_key", "label": "雷霆领主", "pos": Vector2(250, 146), "prev": 4},
	{"id": "r_move", "label": "移速+6%", "pos": Vector2(760, 552), "prev": -1},
	{"id": "r_pickup", "label": "拾取+30", "pos": Vector2(834, 474), "prev": 6},
	{"id": "r_cast", "label": "攻速+6%", "pos": Vector2(902, 394), "prev": 7},
	{"id": "r_proj", "label": "弹道+1", "pos": Vector2(962, 314), "prev": 8},
	{"id": "r_evade", "label": "减伤+6%", "pos": Vector2(1008, 234), "prev": 9},
	{"id": "r_key", "label": "疾风游侠", "pos": Vector2(1030, 146), "prev": 10},
	{"id": "g_hp", "label": "生命+20", "pos": Vector2(640, 540), "prev": -1},
	{"id": "g_armor", "label": "减伤+6%", "pos": Vector2(640, 452), "prev": 12},
	{"id": "g_regen", "label": "回血+1/秒", "pos": Vector2(640, 364), "prev": 13},
	{"id": "g_leech", "label": "击杀回血", "pos": Vector2(640, 276), "prev": 14},
	{"id": "g_key", "label": "不朽守望", "pos": Vector2(640, 186), "prev": 15},
]

var player = null
var game = null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = Vector2(1280, 720)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	var pressed := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
	elif event is InputEventScreenTouch:
		pressed = event.pressed
	if not pressed:
		return

	var local: Vector2 = make_input_local(event).position
	if CLOSE_RECT.has_point(local):
		if game != null:
			game.close_tree()
		return

	for i in range(NODES.size()):
		var node: Dictionary = NODES[i]
		var pos: Vector2 = node["pos"]
		if local.distance_to(pos) <= NODE_R + 10.0:
			_try_buy(i)
			return

func _try_buy(index: int) -> void:
	if player == null:
		return
	var node: Dictionary = NODES[index]
	var id := str(node["id"])
	if player.passives.has(id):
		return
	var prev: int = int(node["prev"])
	if prev >= 0:
		var prev_node: Dictionary = NODES[prev]
		if not player.passives.has(str(prev_node["id"])):
			if game != null:
				game.spawn_popup("需要先点亮前置天赋", player.position + Vector2(0, -50), Color(1.0, 0.6, 0.4), 24)
			return
	if player.passive_points <= 0:
		if game != null:
			game.spawn_popup("天赋点不足", player.position + Vector2(0, -50), Color(1.0, 0.6, 0.4), 24)
		return

	player.passive_points -= 1
	player.passives[id] = true
	player.apply_passive(id)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.07, 0.995))

	draw_string(UI.FONT, Vector2(40, 56), "天 赋 树", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, UI.C_GOLD)
	var left := 0
	if player != null:
		left = player.passive_points
	draw_string(UI.FONT, Vector2(40, 92), "可用天赋点：%d" % left, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UI.C_TEXT)
	draw_string(UI.FONT, Vector2(40, 118), "点亮节点获得属性", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UI.C_DIM)

	draw_rect(CLOSE_RECT, Color(0.10, 0.16, 0.28, 0.95))
	draw_rect(CLOSE_RECT, Color(0.35, 0.65, 1.0, 0.6), false, 2.0)
	draw_string(UI.FONT, Vector2(CLOSE_RECT.position.x, CLOSE_RECT.position.y + 33), "关闭继续", HORIZONTAL_ALIGNMENT_CENTER, CLOSE_RECT.size.x, 21, UI.C_TEXT)

	for node in NODES:
		var pos: Vector2 = node["pos"]
		var prev: int = int(node["prev"])
		var from: Vector2 = ORIGIN
		var lit := false
		if prev >= 0:
			var prev_node: Dictionary = NODES[prev]
			from = prev_node["pos"]
			if player != null:
				lit = player.passives.has(str(prev_node["id"]))
		var color := Color(0.22, 0.28, 0.40, 0.9)
		if lit:
			color = Color(0.45, 0.75, 1.0, 0.9)
		draw_line(from, pos, color, 5.0)

	draw_circle(ORIGIN, 20.0, Color(0.22, 0.42, 0.66))
	draw_circle(ORIGIN, 11.0, Color(0.7, 0.9, 1.0))

	for node in NODES:
		var pos: Vector2 = node["pos"]
		var id := str(node["id"])
		var prev: int = int(node["prev"])
		var owned: bool = player != null and player.passives.has(id)
		var reachable := prev < 0
		if prev >= 0 and player != null:
			reachable = player.passives.has(str(NODES[prev]["id"]))
		var is_key := id.ends_with("key")

		var fill := Color(0.12, 0.16, 0.24)
		var ring := Color(0.30, 0.38, 0.52)
		var text_color := Color(0.62, 0.68, 0.78)
		if reachable and not owned:
			fill = Color(0.14, 0.22, 0.34)
			ring = Color(0.40, 0.68, 1.0)
			text_color = UI.C_TEXT
		if owned:
			fill = Color(0.16, 0.34, 0.52)
			ring = Color(0.55, 0.88, 1.0)
			text_color = Color(1.0, 0.92, 0.62)

		draw_circle(pos, NODE_R + 4.0, Color(0, 0, 0, 0.45))
		draw_circle(pos, NODE_R, fill)
		draw_arc(pos, NODE_R, 0.0, TAU, 28, ring, 3.0)
		if is_key:
			draw_arc(pos, NODE_R + 8.0, 0.0, TAU, 32, Color(1.0, 0.82, 0.35, 0.85), 3.0)
		else:
			draw_circle(pos, 6.0, ring)

		var label := str(node["label"])
		var w := 150.0
		draw_string(UI.FONT, Vector2(pos.x - w * 0.5, pos.y + NODE_R + 24.0), label, HORIZONTAL_ALIGNMENT_CENTER, w, 16, text_color)
