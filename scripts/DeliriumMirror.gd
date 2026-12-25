extends Node2D

## DeliriumMirror（雾魇之镜）：地图里浮着一面半透明的镜子，走进去就触发雾魇。

const UI := preload("res://scripts/Ui.gd")

const TOUCH_R := 96.0
const LIFE := 9.0

var game = null
var t := 0.0
var left := LIFE
var done := false

func _ready() -> void:
	z_index = -1

func _process(delta: float) -> void:
	t += delta
	if done:
		return
	left = maxf(0.0, left - delta)
	if left <= 0.0:
		done = true
		game.start_delirium()
		queue_free()
		return
	if game != null and game.player != null and is_instance_valid(game.player):
		if game.player.global_position.distance_to(global_position) < TOUCH_R:
			done = true
			game.start_delirium()
			queue_free()
			return
	queue_redraw()

func _draw() -> void:
	var wob: float = sin(t * 2.2)
	var tint := Color(0.68, 0.52, 1.0)
	draw_circle(Vector2.ZERO, 78.0, Color(tint.r, tint.g, tint.b, 0.07 + 0.03 * wob))
	draw_circle(Vector2.ZERO, 46.0, Color(tint.r, tint.g, tint.b, 0.10 + 0.04 * wob))
	# 镜面：竖椭圆
	var w: float = 26.0 + wob * 2.0
	var h: float = 42.0
	var pts := PackedVector2Array()
	for i in range(26):
		var a: float = TAU * float(i) / 26.0
		pts.append(Vector2(cos(a) * w, sin(a) * h))
	draw_colored_polygon(pts, Color(0.72, 0.80, 1.0, 0.30))
	var loop := pts
	loop.append(pts[0])
	draw_polyline(loop, Color(0.90, 0.86, 1.0, 0.85), 2.0, true)
	# 镜中竖纹
	for i in range(3):
		var ox: float = -8.0 + float(i) * 8.0
		draw_line(Vector2(ox, -h * 0.62), Vector2(ox + wob * 3.0, h * 0.62), Color(1, 1, 1, 0.25), 1.2)
	draw_string(UI.FONT, Vector2(-90, -64), "雾魇之镜 · 走进去", HORIZONTAL_ALIGNMENT_CENTER, 180, 16, Color(0.90, 0.84, 1.0))
	draw_string(UI.FONT, Vector2(-90, 70), "%0.0f 秒后自己碎开" % left, HORIZONTAL_ALIGNMENT_CENTER, 180, 14, Color(0.74, 0.66, 0.92))
