extends Control

## ClearPanel: 地图通关结算面板（击杀地图首领后弹出）。
## 两个出口：回地图装置 / 继续刷图。奖励在弹出前已经入账，继续刷不会丢。

const UI := preload("res://scripts/Ui.gd")
const SKIN := preload("res://scripts/Skin.gd")

const CARD := Rect2(150, 40, 980, 640)
const BTN_HOME := Rect2(300, 526, 300, 58)
const BTN_STAY := Rect2(680, 526, 300, 58)

var game = null
var info: Dictionary = {}
var hot := -1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	queue_redraw()

func show_summary(data: Dictionary) -> void:
	info = data
	queue_redraw()

func _gui_input(event: InputEvent) -> void:

	# 手机上一次手指点击会同时产生“触摸事件”和一颗系统合成的鼠标事件，两者都送到这里。
	# 辅助石 / 战术石是“切换”语义，处理两次就会装上又立刻卸下，所以要严格只吃一份：
	# 统一只认鼠标事件（桌面鼠标 + 系统为触摸合成的鼠标），丢弃原生触摸事件。
	if event is InputEventScreenTouch:
		return
	var pressed: bool = false
	var pos := Vector2.ZERO
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		pos = make_input_local(event).position
	elif event is InputEventScreenTouch:
		pressed = event.pressed
		pos = make_input_local(event).position
	elif event is InputEventMouseMotion:
		var h: int = -1
		if BTN_HOME.has_point(make_input_local(event).position):
			h = 0
		elif BTN_STAY.has_point(make_input_local(event).position):
			h = 1
		if h != hot:
			hot = h
			queue_redraw()
		return
	if not pressed:
		return
	if BTN_HOME.has_point(pos):
		if game != null and game.has_method("_go_home"):
			game._go_home()
		return
	if BTN_STAY.has_point(pos):
		if game != null and game.has_method("close_clear"):
			game.close_clear()
		return

func _btn(rect: Rect2, text: String, on: bool, color: Color) -> void:
	var back: Color = Color(0.10, 0.22, 0.36, 0.96) if on else Color(0.07, 0.13, 0.22, 0.96)
	draw_rect(rect, back)
	draw_rect(rect, color if on else Color(color.r, color.g, color.b, 0.55), false, 2.0)
	draw_string(UI.FONT, Vector2(rect.position.x, rect.position.y + 38), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 22, Color(1, 1, 1) if on else UI.C_TEXT)

func _stat(x: float, y: float, label: String, value: String, color: Color) -> void:
	draw_string(UI.FONT, Vector2(x, y), label, HORIZONTAL_ALIGNMENT_LEFT, 200, 18, UI.C_DIM)
	draw_string(UI.FONT, Vector2(x + 132, y), value, HORIZONTAL_ALIGNMENT_LEFT, 240, 19, color)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), Color(0.01, 0.03, 0.07, 0.90))
	SKIN.slab(self, CARD, 9.0, Color(0.04, 0.08, 0.14, 0.98), Color(0.98, 0.80, 0.32, 0.85), 2.0)
	draw_rect(Rect2(CARD.position, Vector2(CARD.size.x, 4)), Color(0.98, 0.80, 0.32, 0.95))

	var cx: float = CARD.position.x + CARD.size.x * 0.5
	draw_string(UI.FONT, Vector2(CARD.position.x, CARD.position.y + 74), "地图通关", HORIZONTAL_ALIGNMENT_CENTER, CARD.size.x, 50, UI.C_GOLD)
	draw_circle(Vector2(cx - 132, CARD.position.y + 56), 5.0, Color(0.98, 0.80, 0.32, 0.9))
	draw_circle(Vector2(cx + 132, CARD.position.y + 56), 5.0, Color(0.98, 0.80, 0.32, 0.9))

	var tier: int = int(info.get("tier", 1))
	var mname: String = str(info.get("map", "地图"))
	draw_string(UI.FONT, Vector2(CARD.position.x, CARD.position.y + 114), "T%d  %s" % [tier, mname], HORIZONTAL_ALIGNMENT_CENTER, CARD.size.x, 26, UI.C_TEXT)
	draw_string(UI.FONT, Vector2(CARD.position.x, CARD.position.y + 142), "地图首领已击杀", HORIZONTAL_ALIGNMENT_CENTER, CARD.size.x, 17, Color(0.62, 1.0, 0.78))

	draw_line(Vector2(CARD.position.x + 60, CARD.position.y + 164), Vector2(CARD.position.x + CARD.size.x - 60, CARD.position.y + 164), Color(0.30, 0.44, 0.62, 0.7), 1.0)

	# 左列：本局数据
	var lx: float = CARD.position.x + 76
	var ly: float = CARD.position.y + 198
	_stat(lx, ly, "击杀数", "%d" % int(info.get("kills", 0)), UI.C_TEXT)
	_stat(lx, ly + 36, "用时", "%d 分 %02d 秒" % [int(float(info.get("time", 0.0))) / 60, int(float(info.get("time", 0.0))) % 60], UI.C_TEXT)
	_stat(lx, ly + 72, "金币", "%d" % int(info.get("coins", 0)), UI.C_GOLD)
	_stat(lx, ly + 108, "技能石", "Lv%d  品质 %d%%" % [int(info.get("gem_lv", 1)), int(info.get("gem_quality", 0))], UI.C_BLUE)
	_stat(lx, ly + 144, "地图品质", "%d%%　词缀 %d 条" % [int(info.get("quality", 0)), int(info.get("mods", 0))], UI.C_DIM)
	if bool(info.get("fog_on", false)):
		_stat(lx, ly + 182, "雾魇", "%d 层 · 雾里 %d 杀" % [int(info.get("fog_depth", 0)), int(info.get("fog_kills", 0))], Color(0.80, 0.74, 1.0))
	else:
		_stat(lx, ly + 182, "雾魇", "本局未开启", UI.C_DIM)

	# 右列：奖励
	var rx: float = CARD.position.x + 520
	var ry: float = CARD.position.y + 218
	draw_string(UI.FONT, Vector2(rx, ry - 30), "结算奖励", HORIZONTAL_ALIGNMENT_LEFT, 300, 18, UI.C_GOLD)
	var atlas_gain: int = 2 if tier >= 6 else 1
	_stat(rx, ry, "图鉴点", "+%d  现有 %d" % [atlas_gain, int(info.get("atlas", 0))], UI.C_GREEN)
	_stat(rx, ry + 36, "最高通关", "T%d" % int(info.get("best", tier)), UI.C_TEXT)
	_stat(rx, ry + 72, "累计通关", "%d 张" % int(info.get("cleared", 0)), UI.C_TEXT)
	_stat(rx, ry + 108, "装备掉落", "已落地，记得捡", UI.C_DIM)
	_stat(rx, ry + 144, "技能宝石", "不掉落 · 商人处购买", Color(0.72, 0.75, 0.82))
	var ab: int = int(info.get("abyss", 0))
	var ab_text: String = ("%d 段 · 宝箱已开" % ab) if ab > 0 else "本局无"
	_stat(rx, ry + 172, "深渊", ab_text, Color(0.86, 0.74, 1.0))

	# 解锁提示
	var next_tier: int = tier + 1
	var unlock: String = "已解锁 T%d 地图" % mini(next_tier, 12)
	draw_rect(Rect2(CARD.position.x + 60, CARD.position.y + 410, CARD.size.x - 120, 48), Color(0.10, 0.18, 0.30, 0.9))
	draw_rect(Rect2(CARD.position.x + 60, CARD.position.y + 410, CARD.size.x - 120, 48), Color(0.42, 0.78, 1.0, 0.55), false, 1.0)
	draw_string(UI.FONT, Vector2(CARD.position.x + 60, CARD.position.y + 440), unlock + "　·　图鉴点可在主页「图鉴天赋」里花", HORIZONTAL_ALIGNMENT_CENTER, CARD.size.x - 120, 18, UI.C_BLUE)

	_btn(BTN_HOME, "返回地图装置", hot == 0, Color(0.42, 0.78, 1.0))
	_btn(BTN_STAY, "继续刷图", hot == 1, Color(0.98, 0.80, 0.32))

	draw_string(UI.FONT, Vector2(CARD.position.x, CARD.position.y + 608), "继续刷图：奖励已入账，首领掉落照旧；想收工就点右上角「结算退出」", HORIZONTAL_ALIGNMENT_CENTER, CARD.size.x, 15, UI.C_DIM)
