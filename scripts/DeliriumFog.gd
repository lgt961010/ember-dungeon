extends Control

## DeliriumFog（雾魇迷雾层）：雾魇期间的屏幕效果层。
## 四边往里压的紫灰雾 + 几团飘动的雾，中间留出战斗区；顶部一行状态。

const UI := preload("res://scripts/Ui.gd")

var depth := 1
var left := 40.0
var total := 40.0
var kills := 0
var active := false
var pulse := 0.0

func _ready() -> void:
	name = "DeliriumFog"
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = -1

func begin(life: float) -> void:
	active = true
	total = life
	left = life
	depth = 1
	kills = 0
	queue_redraw()

func finish() -> void:
	active = false
	queue_redraw()

func tick(delta: float) -> void:
	pulse += delta
	if active:
		queue_redraw()

func _draw() -> void:
	if not active:
		return
	var a: float = 0.19 + 0.05 * float(clampi(depth, 1, 4))
	var tint := Color(0.44, 0.30, 0.72)
	_edge(Rect2(0, 0, 1280, 190), tint, a, true)
	_edge(Rect2(0, 530, 1280, 190), tint, a, false)
	_side(Rect2(0, 0, 300, 720), tint, a * 0.9, true)
	_side(Rect2(980, 0, 300, 720), tint, a * 0.9, false)
	# 飘动雾团
	for i in range(18):
		var fi := float(i)
		var x: float = fmod(fi * 137.0 + pulse * (10.0 + fi * 1.8), 1500.0) - 110.0
		var y: float = 90.0 + fmod(fi * 91.0 + sin(pulse * 0.5 + fi) * 46.0, 560.0)
		var r: float = 96.0 + fmod(fi * 37.0, 120.0)
		draw_circle(Vector2(x, y), r, Color(tint.r, tint.g, tint.b, 0.030))
		draw_circle(Vector2(x, y), r * 0.55, Color(tint.r + 0.10, tint.g + 0.09, tint.b, 0.032))
	# 状态条
	var frac: float = clampf(left / maxf(1.0, total), 0.0, 1.0)
	var box := Rect2(430, 148, 420, 32)
	draw_rect(box, Color(0.10, 0.06, 0.20, 0.80))
	draw_rect(Rect2(box.position, Vector2(box.size.x * frac, box.size.y)), Color(0.62, 0.44, 0.96, 0.75))
	draw_rect(box, Color(0.80, 0.70, 1.0, 0.65), false, 1.5)
	draw_string(UI.FONT, Vector2(box.position.x, box.position.y + 23), "雾魇 第 %d 层　·　剩 %0.0f 秒　·　雾里击杀 %d" % [depth, left, kills], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 17, Color(0.94, 0.90, 1.0))

func _edge(rect: Rect2, tint: Color, a: float, from_top: bool) -> void:
	var c1 := Color(tint.r, tint.g, tint.b, a if from_top else 0.0)
	var c2 := Color(tint.r, tint.g, tint.b, 0.0 if from_top else a)
	var p := PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	])
	draw_polygon(p, PackedColorArray([c1, c1, c2, c2]))

func _side(rect: Rect2, tint: Color, a: float, from_left: bool) -> void:
	var c1 := Color(tint.r, tint.g, tint.b, a if from_left else 0.0)
	var c2 := Color(tint.r, tint.g, tint.b, 0.0 if from_left else a)
	var p := PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	])
	draw_polygon(p, PackedColorArray([c1, c2, c2, c1]))
