extends Control

## AscendPanel: three branches, four nodes each, paid with trial points.

const UI := preload("res://scripts/Ui.gd")
const SKIN := preload("res://scripts/Skin.gd")
const ASCEND := preload("res://scripts/Ascend.gd")

const CLOSE_RECT := Rect2(1108, 26, 140, 46)
const TRIAL_RECT := Rect2(40, 642, 320, 52)
const COL_X := [40.0, 438.0, 836.0]
const CARD_W := 384.0
const CARD_H := 100.0
const ROW_Y0 := 206.0
const ROW_GAP := 8.0

var game = null
var flash := ""
var flash_t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	queue_redraw()

func refresh() -> void:
	queue_redraw()

func _card_rect(bi: int, ni: int) -> Rect2:
	return Rect2(Vector2(float(COL_X[bi]), ROW_Y0 + float(ni) * (CARD_H + ROW_GAP)), Vector2(CARD_W, CARD_H))

func _data() -> Dictionary:
	if game == null:
		return {}
	return game.data

func _points() -> int:
	if game == null:
		return 0
	return int(game.data.get("ascend_points", 0))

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
			game.close_ascend()
		return
	if TRIAL_RECT.has_point(pos):
		if game != null:
			game.start_trial()
		return

	for bi in range(ASCEND.BRANCHES.size()):
		var bid := str(ASCEND.BRANCHES[bi]["id"])
		var list: Array = ASCEND.NODES[bid]
		for ni in range(list.size()):
			if _card_rect(bi, ni).has_point(pos):
				_try_buy(str(list[ni]["id"]))
				return

func _try_buy(nid: String) -> void:
	if game == null:
		return
	var data: Dictionary = game.data
	var reason: String = ASCEND.can_buy(data, nid)
	if reason != "":
		flash = reason
		flash_t = 1.8
		queue_redraw()
		return
	var owned: Array = ASCEND.owned_ids(data)
	owned.append(nid)
	data["ascend"] = owned
	data["ascend_points"] = maxi(0, int(data.get("ascend_points", 0)) - 1)
	game.save_now()
	if game.profile != null:
		game.profile.ascend_ids = owned
		game.profile.recalc_equipment()
	var n: Dictionary = ASCEND.node_by_id(nid)
	flash = "升华点亮：%s" % str(n.get("name", ""))
	flash_t = 1.8
	queue_redraw()

func _process(delta: float) -> void:
	if flash_t > 0.0:
		flash_t = maxf(0.0, flash_t - delta)
		queue_redraw()

func _draw() -> void:
	SKIN.backdrop(self, Rect2(Vector2.ZERO, Vector2(1280, 720)))
	SKIN.grid(self, Rect2(Vector2.ZERO, Vector2(1280, 720)), 64.0, Color(0.09, 0.14, 0.24, 0.20))
	SKIN.glow(self, Vector2(1180, 20), 320.0, Color(0.16, 0.44, 0.90))
	SKIN.glow(self, Vector2(50, 710), 320.0, Color(0.44, 0.20, 0.62))
	draw_string(UI.FONT, Vector2(40, 58), "升 华", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, UI.C_GOLD)
	var data := _data()
	draw_string(UI.FONT, Vector2(40, 96), "升华点：%d　（试炼塔每层 +1，共 12 点上限）" % _points(), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UI.C_TEXT)
	draw_string(UI.FONT, Vector2(40, 124), ASCEND.summary(data), HORIZONTAL_ALIGNMENT_LEFT, 700, 16, Color(0.62, 0.80, 1.0))
	draw_string(UI.FONT, Vector2(760, 124), "分支内必须按顺序点亮，1 点 / 格", HORIZONTAL_ALIGNMENT_RIGHT, 480, 16, Color(0.55, 0.62, 0.74))

	SKIN.slab(self, CLOSE_RECT, 9.0, Color(0.10, 0.16, 0.28, 0.95), Color(0.35, 0.65, 1.0, 0.6), 2.0)
	draw_string(UI.FONT, Vector2(CLOSE_RECT.position.x, CLOSE_RECT.position.y + 31), "关闭", HORIZONTAL_ALIGNMENT_CENTER, CLOSE_RECT.size.x, 20, UI.C_TEXT)

	for bi in range(ASCEND.BRANCHES.size()):
		var b: Dictionary = ASCEND.BRANCHES[bi]
		var col: Color = b["color"]
		var x := float(COL_X[bi])
		draw_string(UI.FONT, Vector2(x, 186), str(b["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, col)
		draw_string(UI.FONT, Vector2(x + 96, 186), str(b["sub"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(col.r, col.g, col.b, 0.8))

		var list: Array = ASCEND.NODES[str(b["id"])]
		for ni in range(list.size()):
			var node: Dictionary = list[ni]
			var nid := str(node["id"])
			var rect := _card_rect(bi, ni)
			var have := ASCEND.has_node(data, nid)
			var major := bool(node.get("major", false))
			var reachable := ni == 0 or ASCEND.has_node(data, str(list[ni - 1]["id"]))

			var fill := Color(0.06, 0.08, 0.13)
			var edge := Color(0.20, 0.24, 0.33)
			var name_col := Color(0.55, 0.60, 0.70)
			var text_col := Color(0.44, 0.49, 0.58)
			if reachable and not have:
				fill = Color(0.08, 0.13, 0.21)
				edge = Color(col.r, col.g, col.b, 0.85)
				name_col = UI.C_TEXT
				text_col = Color(0.78, 0.84, 0.94)
			if have:
				fill = Color(col.r * 0.16, col.g * 0.20, col.b * 0.26)
				edge = Color(col.r, col.g, col.b, 1.0)
				name_col = Color(1.0, 0.92, 0.62)
				text_col = Color(0.90, 0.94, 1.0)

			draw_rect(rect, fill)
			draw_rect(rect, edge, false, 2.0 if major else 1.5)
			if major:
				draw_rect(Rect2(rect.position, Vector2(6, rect.size.y)), Color(col.r, col.g, col.b, 0.95))
			draw_circle(rect.position + Vector2(30, 30), 12.0, Color(edge.r, edge.g, edge.b, 0.30))
			draw_arc(rect.position + Vector2(30, 30), 12.0, 0.0, TAU, 20, edge, 2.0)
			draw_string(UI.FONT, rect.position + Vector2(20, 36), str(ni + 1), HORIZONTAL_ALIGNMENT_CENTER, 20, 15, name_col)

			var title := str(node["name"])
			if major:
				title += "　· 大点"
			draw_string(UI.FONT, rect.position + Vector2(56, 34), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, name_col)

			var body := str(node["text"])
			draw_multiline_string(UI.FONT, rect.position + Vector2(56, 58), body, HORIZONTAL_ALIGNMENT_LEFT, CARD_W - 74.0, 14, 2, text_col)
			if have:
				draw_string(UI.FONT, Vector2(rect.position.x + rect.size.x - 74, rect.position.y + 92), "已点亮", HORIZONTAL_ALIGNMENT_RIGHT, 60, 13, Color(1.0, 0.88, 0.55))
			elif reachable:
				draw_string(UI.FONT, Vector2(rect.position.x + rect.size.x - 74, rect.position.y + 92), "1 点", HORIZONTAL_ALIGNMENT_RIGHT, 60, 13, Color(col.r, col.g, col.b, 0.95))

	# trial entry
	SKIN.slab(self, TRIAL_RECT, 9.0, Color(0.10, 0.20, 0.30, 0.95), Color(0.45, 0.82, 1.0, 0.85), 2.0)
	draw_string(UI.FONT, Vector2(TRIAL_RECT.position.x, TRIAL_RECT.position.y + 23), "进入试炼塔", HORIZONTAL_ALIGNMENT_CENTER, TRIAL_RECT.size.x, 19, Color(0.72, 0.95, 1.0))
	draw_string(UI.FONT, Vector2(TRIAL_RECT.position.x, TRIAL_RECT.position.y + 42), "三层递进　每层 +1 升华点", HORIZONTAL_ALIGNMENT_CENTER, TRIAL_RECT.size.x, 13, Color(0.55, 0.72, 0.86))

	draw_string(UI.FONT, Vector2(380, 664), "第一层 26 只小怪 60 秒　·　第二层 4 精英 75 秒　·　第三层 试炼者 90 秒", HORIZONTAL_ALIGNMENT_LEFT, 860, 14, Color(0.55, 0.66, 0.80))
	draw_string(UI.FONT, Vector2(380, 686), "试炼只吃永久加成，失败不扣点，可反复挑战", HORIZONTAL_ALIGNMENT_LEFT, 860, 14, Color(0.45, 0.55, 0.68))

	if flash_t > 0.0 and flash != "":
		draw_string(UI.FONT, Vector2(40, 712), flash, HORIZONTAL_ALIGNMENT_LEFT, 1180, 18, Color(0.62, 0.90, 1.0))
