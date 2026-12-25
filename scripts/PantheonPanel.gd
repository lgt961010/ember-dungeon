extends Control

## PantheonPanel: one major + one minor god, permanent between runs.

const UI := preload("res://scripts/Ui.gd")
const SKIN := preload("res://scripts/Skin.gd")
const PAN := preload("res://scripts/Pantheon.gd")

const CLOSE_RECT := Rect2(1108, 26, 140, 46)
const CARD_SIZE := Vector2(376, 178)
const CARD_ORIGIN := Vector2(38, 206)
const CARD_GAP := Vector2(18, 20)
const MAIN_BTN := Rect2(0, 0, 168, 40)
const SUB_BTN := Rect2(0, 0, 168, 40)

var game = null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	queue_redraw()

func _card_rect(i: int) -> Rect2:
	var col := i % 3
	var row := int(i / 3)
	return Rect2(CARD_ORIGIN + Vector2(float(col) * (CARD_SIZE.x + CARD_GAP.x), float(row) * (CARD_SIZE.y + CARD_GAP.y)), CARD_SIZE)

func _main_btn_rect(i: int) -> Rect2:
	var c := _card_rect(i)
	return Rect2(c.position + Vector2(20, 122), Vector2(160, 40))

func _sub_btn_rect(i: int) -> Rect2:
	var c := _card_rect(i)
	return Rect2(c.position + Vector2(196, 122), Vector2(160, 40))

func refresh() -> void:
	queue_redraw()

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
			game.close_pantheon()
		return

	for i in range(PAN.ORDER.size()):
		if _main_btn_rect(i).has_point(pos):
			_pick(i, true)
			return
		if _sub_btn_rect(i).has_point(pos):
			_pick(i, false)
			return

func _pick(index: int, as_main: bool) -> void:
	if game == null:
		return
	var id := str(PAN.ORDER[index])
	var d: Dictionary = game.data
	var cur_main := str(d.get("pantheon_main", ""))
	var cur_sub := str(d.get("pantheon_sub", ""))
	if as_main:
		if cur_main == id:
			d["pantheon_main"] = ""
		else:
			d["pantheon_main"] = id
			if cur_sub == id:
				d["pantheon_sub"] = ""
	else:
		if cur_sub == id:
			d["pantheon_sub"] = ""
		elif cur_main == id:
			game.spawn_popup("这位神已经是主神了", Vector2(640, 640), Color(1.0, 0.6, 0.4), 22)
			return
		else:
			d["pantheon_sub"] = id
	game.save_now()
	if game.profile != null:
		game.profile.recalc_equipment()
	game.spawn_popup("万神殿已更新：主 %s　副 %s" % [PAN.god_name(str(d.get("pantheon_main", ""))), PAN.god_name(str(d.get("pantheon_sub", "")))], Vector2(640, 660), Color(0.7, 0.9, 1.0), 22)
	queue_redraw()

func _draw() -> void:
	SKIN.backdrop(self, Rect2(Vector2.ZERO, Vector2(1280, 720)))
	SKIN.grid(self, Rect2(Vector2.ZERO, Vector2(1280, 720)), 64.0, Color(0.09, 0.14, 0.24, 0.20))
	SKIN.glow(self, Vector2(1180, 20), 320.0, Color(0.16, 0.44, 0.90))
	SKIN.glow(self, Vector2(50, 710), 320.0, Color(0.44, 0.20, 0.62))
	draw_string(UI.FONT, Vector2(40, 58), "万 神 殿", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, UI.C_GOLD)

	var main_id := ""
	var sub_id := ""
	if game != null:
		main_id = str(game.data.get("pantheon_main", ""))
		sub_id = str(game.data.get("pantheon_sub", ""))
	draw_string(UI.FONT, Vector2(40, 96), "主神：%s（100%%）　副神：%s（50%%）" % [PAN.god_name(main_id), PAN.god_name(sub_id)], HORIZONTAL_ALIGNMENT_LEFT, 900, 19, UI.C_TEXT)
	draw_string(UI.FONT, Vector2(40, 124), "每个神只能坐一个位置；再点一次同一个按钮可以取消。效果永久生效，跨局保留", HORIZONTAL_ALIGNMENT_LEFT, 1000, 16, UI.C_DIM)

	SKIN.slab(self, CLOSE_RECT, 9.0, Color(0.10, 0.16, 0.28, 0.95), Color(0.35, 0.65, 1.0, 0.6), 2.0)
	draw_string(UI.FONT, Vector2(CLOSE_RECT.position.x, CLOSE_RECT.position.y + 31), "关闭", HORIZONTAL_ALIGNMENT_CENTER, CLOSE_RECT.size.x, 20, UI.C_TEXT)

	for i in range(PAN.ORDER.size()):
		var id := str(PAN.ORDER[i])
		var god: Dictionary = PAN.GODS[id]
		var rect := _card_rect(i)
		var col: Color = god["color"]
		var active := (id == main_id) or (id == sub_id)
		SKIN.slab(self, rect, 9.0, Color(0.05, 0.08, 0.13, 0.96), col if active else Color(col.r, col.g, col.b, 0.45), 3.0 if active else 2.0)

		draw_circle(rect.position + Vector2(34, 40), 16.0, Color(col.r, col.g, col.b, 0.85))
		draw_circle(rect.position + Vector2(34, 40), 8.0, Color(0.06, 0.08, 0.12))
		draw_string(UI.FONT, Vector2(rect.position.x + 60, rect.position.y + 48), str(god["name"]), HORIZONTAL_ALIGNMENT_LEFT, 300, 24, col)
		draw_string(UI.FONT, Vector2(rect.position.x + 20, rect.position.y + 82), str(god["text"]), HORIZONTAL_ALIGNMENT_LEFT, 340, 16, Color(0.85, 0.90, 0.98))
		draw_string(UI.FONT, Vector2(rect.position.x + 20, rect.position.y + 106), "「%s」" % str(god["desc"]), HORIZONTAL_ALIGNMENT_LEFT, 340, 14, Color(0.62, 0.70, 0.84))

		var mb := _main_btn_rect(i)
		var sb := _sub_btn_rect(i)
		var is_main := id == main_id
		var is_sub := id == sub_id
		draw_rect(mb, Color(0.10, 0.16, 0.26) if not is_main else Color(0.16, 0.34, 0.52))
		draw_rect(mb, col if is_main else Color(0.32, 0.42, 0.58), false, 2.0)
		draw_string(UI.FONT, Vector2(mb.position.x, mb.position.y + 27), "主神" if not is_main else "主神 · 已选", HORIZONTAL_ALIGNMENT_CENTER, mb.size.x, 17, UI.C_TEXT if is_main else UI.C_DIM)
		draw_rect(sb, Color(0.10, 0.16, 0.26) if not is_sub else Color(0.16, 0.34, 0.52))
		draw_rect(sb, col if is_sub else Color(0.32, 0.42, 0.58), false, 2.0)
		draw_string(UI.FONT, Vector2(sb.position.x, sb.position.y + 27), "副神" if not is_sub else "副神 · 已选", HORIZONTAL_ALIGNMENT_CENTER, sb.size.x, 17, UI.C_TEXT if is_sub else UI.C_DIM)

	if game != null and game.hint_timer > 0.0 and game.hint_text != "":
		draw_string(UI.FONT, Vector2(40, 668), game.hint_text, HORIZONTAL_ALIGNMENT_LEFT, 1180, 18, Color(0.60, 0.85, 1.0))
