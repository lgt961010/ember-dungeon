extends Control

## CardPick: in-run level up. Three cards: pure buffs, or support skills that
## link onto the starting skill and actually morph it.

const UI := preload("res://scripts/Ui.gd")
const GEMS := preload("res://scripts/Gems.gd")

const W := 340.0
const H := 320.0
const Y := 208.0
const XS := [96.0, 470.0, 844.0]

const BUFFS := [
	{"id": "power", "name": "凶暴", "desc": "伤害 +12%", "color": Color(1.0, 0.55, 0.35)},
	{"id": "haste", "name": "疾法", "desc": "攻击速度 +8%", "color": Color(1.0, 0.82, 0.35)},
	{"id": "vitality", "name": "生命涌流", "desc": "最大生命 +25", "color": Color(0.95, 0.42, 0.5)},
	{"id": "swift", "name": "疾风", "desc": "移动速度 +7%", "color": Color(0.55, 1.0, 0.85)},
	{"id": "crit", "name": "精准", "desc": "暴击率 +6%", "color": Color(1.0, 0.92, 0.45)},
	{"id": "critdmg", "name": "致命", "desc": "暴击伤害 +35%", "color": Color(1.0, 0.72, 0.4)},
	{"id": "pickup", "name": "磁吸", "desc": "拾取范围 +45", "color": Color(0.72, 0.85, 1.0)},
	{"id": "greed", "name": "贪婪", "desc": "金币获取 +25%", "color": Color(1.0, 0.85, 0.3)},
	{"id": "regen", "name": "再生", "desc": "每秒回复 +0.6 生命", "color": Color(0.6, 1.0, 0.7)},
	{"id": "leech", "name": "嗜血", "desc": "击杀回复 +1.5 生命", "color": Color(0.9, 0.45, 0.55)},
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

func _support_cards() -> Array:
	var list: Array = []
	for id in GEMS.SUPPORT_ORDER:
		var lv := 0
		if player != null:
			lv = int(player.support_lv(str(id)))
		if lv >= 5:
			continue
		list.append({
			"id": str(id),
			"type": "support",
			"name": GEMS.support_name(str(id)),
			"desc": GEMS.support_desc(str(id)),
			"color": GEMS.support_color(str(id)),
			"morph": GEMS.is_morph(str(id)),
		})
	return list

func _buff_cards() -> Array:
	var list: Array = []
	for b in BUFFS:
		var card: Dictionary = (b as Dictionary).duplicate()
		card["type"] = "buff"
		card["morph"] = false
		list.append(card)
	return list

func open_for(p) -> void:
	player = p
	picks = []
	var supports := _support_cards()
	var buffs := _buff_cards()
	supports.shuffle()
	buffs.shuffle()

	# always at least one support card so the skill keeps changing shape
	if not supports.is_empty():
		picks.append(supports.pop_back())
	var rest: Array = []
	rest.append_array(supports)
	rest.append_array(buffs)
	rest.shuffle()
	while picks.size() < 3 and not rest.is_empty():
		picks.append(rest.pop_back())
	picks.shuffle()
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
	var label := str(pick["name"])
	if player != null and is_instance_valid(player):
		if str(pick["type"]) == "support":
			var res: Dictionary = player.link_support(str(pick["id"]))
			if not bool(res["ok"]):
				player.apply_buff("power")
				label = "辅助槽已满 → 伤害 +12%"
			else:
				label = str(res["msg"])
		else:
			player.apply_buff(str(pick["id"]))
	if game != null:
		game.close_cards(label)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.07, 0.94))

	draw_string(UI.FONT, Vector2(0, 88), "等级提升", HORIZONTAL_ALIGNMENT_CENTER, 1280, 42, UI.C_GOLD)
	var sub := "选择一项：增益祝福，或连接主技能的辅助技能"
	if player != null:
		var linked := ""
		if not player.supports.is_empty():
			var bits: Array = []
			for s in player.supports:
				bits.append("%s Lv%d" % [GEMS.support_name(str(s)), int(player.support_lv(str(s)))])
			linked = "　｜　已连接 " + "、".join(bits)
		sub = "局内等级 %d　·　辅助槽 %d/%d%s" % [int(player.run_level), player.supports.size(), int(player.max_supports), linked]
	draw_string(UI.FONT, Vector2(0, 132), sub, HORIZONTAL_ALIGNMENT_CENTER, 1280, 20, UI.C_DIM)

	var names := ["一", "二", "三"]
	for i in range(3):
		if i >= picks.size():
			continue
		var data: Dictionary = picks[i]
		var rect: Rect2 = _card_rect(i)
		var col: Color = data["color"]
		var is_sup := str(data["type"]) == "support"
		var fill := Color(0.05, 0.08, 0.13, 0.98) if not is_sup else Color(0.06, 0.08, 0.15, 0.98)
		draw_rect(rect, fill)
		draw_rect(rect, col if hover == i else Color(col.r, col.g, col.b, 0.55), false, 4.0 if hover == i else 2.0)
		if is_sup:
			draw_rect(Rect2(rect.position, Vector2(rect.size.x, 5)), col)

		draw_string(UI.FONT, Vector2(rect.position.x, rect.position.y + 40), "选 %s" % names[i], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 18, UI.C_DIM)

		var tag := "增益祝福"
		var tag_col := Color(0.62, 0.72, 0.86)
		if is_sup:
			tag = "辅助技能 · 改变技能形态" if bool(data.get("morph", false)) else "辅助技能 · 强化主技能"
			tag_col = col
		draw_string(UI.FONT, Vector2(rect.position.x, rect.position.y + 68), tag, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 16, tag_col)

		draw_string(UI.FONT, Vector2(rect.position.x, rect.position.y + 112), str(data["name"]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 32, col)

		var cx := rect.position.x + rect.size.x * 0.5
		draw_circle(Vector2(cx, rect.position.y + 168), 30.0, Color(col.r, col.g, col.b, 0.18))
		draw_arc(Vector2(cx, rect.position.y + 168), 30.0, 0.0, TAU, 32, col, 3.0)
		if is_sup:
			draw_circle(Vector2(cx, rect.position.y + 168), 11.0, col)
		else:
			draw_rect(Rect2(cx - 11, rect.position.y + 157, 22, 22), col)

		draw_string(UI.FONT, Vector2(rect.position.x + 16, rect.position.y + 232), str(data["desc"]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 32, 20, UI.C_TEXT)

		var lv := 0
		if player != null:
			if is_sup:
				lv = int(player.support_lv(str(data["id"])))
			else:
				lv = int(player.buffs.get(str(data["id"]), 0))
		var foot := ""
		if is_sup and lv <= 0:
			foot = "未连接 · 点击后接入主技能"
		elif lv > 0 and is_sup:
			foot = "已连接 Lv%d · 再选可强化" % lv
		elif lv > 0:
			foot = "已叠加 %d 层" % lv
		draw_string(UI.FONT, Vector2(rect.position.x + 16, rect.position.y + 284), foot, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 32, 16, UI.C_DIM)

	draw_string(UI.FONT, Vector2(0, 616), "点击卡片选择　·　辅助技能槽满了会换成伤害祝福", HORIZONTAL_ALIGNMENT_CENTER, 1280, 18, Color(0.45, 0.55, 0.70))
