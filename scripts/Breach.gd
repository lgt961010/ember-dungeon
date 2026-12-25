extends Node2D

## Breach: 地图内的裂隙事件（仿 PoE 的裂隙）。
## 地上撕开一道紫色裂缝，持续 15 秒不断往外吐怪；
## 玩家在裂隙附近杀掉 18 只算"稳定住"，裂隙提前闭合并给出更肥的一箱通货。

const UI := preload("res://scripts/Ui.gd")

const LIFE := 15.0
const NEED := 18
const RADIUS := 200.0
const SPAWN_STEP := 0.55

var game = null
var life := LIFE
var total := LIFE
var spawn_acc := 0.0
var kills := 0
var spawned := 0
var closed := false
var pulse := 0.0
var cracks: Array = []
var tint := Color(0.72, 0.38, 1.0)

func _ready() -> void:
	z_index = -2
	_build_cracks()

func _build_cracks() -> void:
	cracks = []
	for i in range(7):
		var a := randf() * TAU
		var pts: Array = [Vector2.ZERO]
		var r := 20.0
		var ang := a
		for j in range(4):
			r += randf_range(38.0, 66.0)
			ang += randf_range(-0.5, 0.5)
			pts.append(Vector2(cos(ang), sin(ang)) * r)
		cracks.append(pts)

func _process(delta: float) -> void:
	if closed:
		return
	pulse += delta
	life = maxf(0.0, life - delta)
	spawn_acc -= delta
	if spawn_acc <= 0.0 and game != null and life > 1.0:
		spawn_acc = SPAWN_STEP
		var n: int = 2 if life > total * 0.35 else 1
		for i in range(n):
			var a := randf() * TAU
			var p: Vector2 = global_position + Vector2(cos(a), sin(a)) * randf_range(120.0, RADIUS + 60.0)
			game.spawn_breach_enemy(p)
			spawned += 1
	if kills >= NEED:
		_shut(true)
		return
	if life <= 0.0:
		_shut(false)
		return
	queue_redraw()

func on_kill() -> void:
	if closed:
		return
	kills += 1
	queue_redraw()

func _shut(cleared: bool) -> void:
	if closed:
		return
	closed = true
	if game != null:
		game.on_breach_closed(global_position, cleared, kills)
	queue_free()

func _draw() -> void:
	var glow := 0.55 + 0.25 * sin(pulse * 6.0)
	draw_circle(Vector2.ZERO, RADIUS, Color(tint.r, tint.g, tint.b, 0.05 * glow))
	draw_circle(Vector2.ZERO, RADIUS * 0.62, Color(tint.r, tint.g, tint.b, 0.07 * glow))
	# 裂缝
	for pts in cracks:
		var col := Color(tint.r, tint.g, tint.b, 0.55 + 0.3 * glow)
		for i in range(pts.size() - 1):
			draw_line(pts[i], pts[i + 1], col, 3.0)
			draw_line(pts[i], pts[i + 1], Color(1.0, 0.95, 1.0, 0.35 * glow), 1.0)
	# 进度环
	var frac := clampf(float(kills) / float(NEED), 0.0, 1.0)
	draw_arc(Vector2.ZERO, RADIUS, -PI * 0.5, -PI * 0.5 + TAU * frac, 48, Color(0.85, 0.62, 1.0, 0.9), 4.0)
	# 剩余时间小条
	var tfrac := clampf(life / total, 0.0, 1.0)
	draw_rect(Rect2(Vector2(-70, -RADIUS - 46), Vector2(140, 8)), Color(0.10, 0.05, 0.18, 0.85))
	draw_rect(Rect2(Vector2(-70, -RADIUS - 46), Vector2(140 * tfrac, 8)), Color(0.85, 0.55, 1.0, 0.95))
	draw_string(UI.FONT, Vector2(-90, -RADIUS - 56), "裂隙 %d/%d" % [kills, NEED], HORIZONTAL_ALIGNMENT_CENTER, 180, 16, Color(0.92, 0.80, 1.0))
