extends Control

## ClassPickPanel: 出身选择（v13）。新建档（或老存档首次进 v13）时先选职业。

const UI := preload("res://scripts/Ui.gd")
const SKIN := preload("res://scripts/Skin.gd")
const CLASSES := preload("res://scripts/Classes.gd")
const TALENT := preload("res://scripts/Talent.gd")

const CARD_W := 288.0
const CARD_H := 252.0
const X0 := 36.0
const Y0 := 132.0
const GAP := 14.0

var game = null
var hover := -1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	queue_redraw()

func _card_rect(i: int) -> Rect2:
	var col := i % 4
	var row := i / 4
	return Rect2(Vector2(X0 + float(col) * (CARD_W + GAP), Y0 + float(row) * (CARD_H + GAP)), Vector2(CARD_W, CARD_H))

func _gui_input(event: InputEvent) -> void:

	# 手机上一次手指点击会同时产生“触摸事件”和一颗系统合成的鼠标事件，两者都送到这里。
	# 辅助石 / 战术石是“切换”语义，处理两次就会装上又立刻卸下，所以要严格只吃一份：
	# 统一只认鼠标事件（桌面鼠标 + 系统为触摸合成的鼠标），丢弃原生触摸事件。
	if event is InputEventScreenTouch:
		return
	if event is InputEventMouseMotion:
		var m: Vector2 = make_input_local(event).position
		var found := -1
		for i in range(CLASSES.LIST.size()):
			if _card_rect(i).has_point(m):
				found = i
		if found != hover:
			hover = found
			queue_redraw()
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
	for i in range(CLASSES.LIST.size()):
		if _card_rect(i).has_point(pos):
			if game != null and game.has_method("pick_class"):
				game.pick_class(str((CLASSES.LIST[i] as Dictionary)["id"]))
			return

func _draw() -> void:
	SKIN.backdrop(self, Rect2(Vector2.ZERO, Vector2(1280, 720)))
	SKIN.grid(self, Rect2(Vector2.ZERO, Vector2(1280, 720)), 64.0, Color(0.09, 0.14, 0.24, 0.20))
	SKIN.glow(self, Vector2(1180, 20), 320.0, Color(0.16, 0.44, 0.90))
	SKIN.glow(self, Vector2(50, 710), 320.0, Color(0.44, 0.20, 0.62))
	draw_circle(Vector2(1120, 90), 300.0, Color(0.16, 0.40, 0.85, 0.08))
	draw_circle(Vector2(140, 660), 260.0, Color(0.42, 0.24, 0.86, 0.07))

	draw_string(UI.FONT, Vector2(36, 58), "选择你的出身", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, UI.C_GOLD)
	draw_string(UI.FONT, Vector2(36, 92), "七个职业，七个小地图起点：属性、起手技能石与天赋盘起点都不同。选定后不能更改（清空存档可重选）。", HORIZONTAL_ALIGNMENT_LEFT, 1180, 16, UI.C_DIM)

	for i in range(CLASSES.LIST.size()):
		_draw_card(i, CLASSES.LIST[i])

func _draw_card(i: int, c: Dictionary) -> void:
	var rect := _card_rect(i)
	var arr: Array = c["color"]
	var col := Color(float(arr[0]), float(arr[1]), float(arr[2]))
	var on := hover == i
	SKIN.slab(self, rect, 9.0, Color(0.05, 0.09, 0.15, 0.98), col if on else Color(col.r, col.g, col.b, 0.45), 2.5 if on else 1.5)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 4)), Color(col.r, col.g, col.b, 0.9))

	draw_string(UI.FONT, Vector2(rect.position.x + 16, rect.position.y + 38), str(c["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1.0, 0.95, 0.82))
	draw_string(UI.FONT, Vector2(rect.position.x + 16, rect.position.y + 62), str(c["sub"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)

	var stat := "力 %d　敏 %d　智 %d" % [int(c["str"]), int(c["dex"]), int(c["int"])]
	draw_string(UI.FONT, Vector2(rect.position.x + 16, rect.position.y + 88), stat, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UI.C_TEXT)
	draw_string(UI.FONT, Vector2(rect.position.x + 16, rect.position.y + 110), "起手：%s" % str(c["skill_name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UI.C_BLUE)

	# 起始加成
	var bits: Array = []
	var b: Dictionary = c["bonus"]
	for k in b.keys():
		bits.append(_bonus_text(str(k), float(b[k])))
	draw_string(UI.FONT, Vector2(rect.position.x + 16, rect.position.y + 133), "天赋起点加成", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UI.C_DIM)
	var line := " · ".join(bits)
	draw_string(UI.FONT, Vector2(rect.position.x + 16, rect.position.y + 152), line, HORIZONTAL_ALIGNMENT_LEFT, 258, 13, Color(0.72, 0.88, 1.0))

	# 描述：按 20 字折行，最多 2 行
	var lines := _wrap(str(c["desc"]), 20)
	for li in range(mini(2, lines.size())):
		var txt := str(lines[li])
		if li == 1 and lines.size() > 2:
			txt = txt.substr(0, maxi(0, txt.length() - 1)) + "…"
		draw_string(UI.FONT, Vector2(rect.position.x + 16, rect.position.y + 182 + float(li) * 18), txt, HORIZONTAL_ALIGNMENT_LEFT, 258, 12, UI.C_DIM)

	var btn := Rect2(rect.position.x + 16, rect.position.y + rect.size.y - 42, rect.size.x - 32, 30)
	draw_rect(btn, Color(col.r * 0.35, col.g * 0.35, col.b * 0.4, 0.9))
	draw_string(UI.FONT, Vector2(btn.position.x, btn.position.y + 21), "选择 " + str(c["name"]), HORIZONTAL_ALIGNMENT_CENTER, btn.size.x, 15, Color(1.0, 0.95, 0.85))

func _wrap(text: String, per: int) -> Array:
	var out: Array = []
	var cur := ""
	for ch in text:
		cur += ch
		if cur.length() >= per:
			out.append(cur)
			cur = ""
	if cur != "":
		out.append(cur)
	if out.is_empty():
		out.append("")
	return out

func _bonus_text(key: String, val: float) -> String:
	match key:
		"hp_pct":
			return "生命 +%d%%" % int(val)
		"armour_add":
			return "减伤 +%d%%" % int(val)
		"damage_pct":
			return "伤害 +%d%%" % int(val)
		"element_pct":
			return "元素 +%d%%" % int(val)
		"cast_pct":
			return "攻速 +%d%%" % int(val)
		"crit_add":
			return "暴击 +%d%%" % int(val)
		"critmult_add":
			return "暴伤 +%d%%" % int(val)
		"move_pct":
			return "移速 +%d%%" % int(val)
		"mana_add":
			return "魔力 +%d" % int(val)
		"regen_add":
			return "回复 +%.1f" % val
		"pickup_add":
			return "拾取 +%d" % int(val)
		_:
			return key
