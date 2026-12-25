extends Node2D

## Abyss（深渊）：仿 PoE 的深渊。
## 地上裂开一个黑洞，黑洞自己往前“爬”，每爬一段就吐一波怪；
## 爬满 4 段后原地变成一只深渊宝箱，玩家走近就开箱，掉一坨通货 + 保底稀有。

const UI := preload("res://scripts/Ui.gd")

const SEG_TIME := 2.1
const SEGMENTS := 4
const HOLE_R := 58.0
const OPEN_R := 96.0

var game = null
var holes: Array = []      # Array[Vector2]，相对本节点的偏移
var dir := Vector2.RIGHT
var seg := 0
var timer := SEG_TIME
var chest_ready := false
var opened := false
var pulse := 0.0
var tint := Color(0.62, 0.36, 1.0)

func _ready() -> void:
	z_index = -2
	var a := randf() * TAU
	dir = Vector2(cos(a), sin(a))
	holes.append(Vector2.ZERO)

func _process(delta: float) -> void:
	pulse += delta
	if opened:
		return
	timer -= delta
	if not chest_ready and timer <= 0.0:
		timer = SEG_TIME
		_advance()
	if chest_ready and game != null and game.player != null and is_instance_valid(game.player):
		var tail: Vector2 = global_position + holes[holes.size() - 1]
		if game.player.global_position.distance_to(tail) < OPEN_R:
			_open()
	queue_redraw()

func _advance() -> void:
	if seg >= SEGMENTS:
		chest_ready = true
		if game != null:
			var tail: Vector2 = global_position + holes[holes.size() - 1]
			game.spawn_popup("深渊宝箱出现 · 走过去开", tail + Vector2(0, -84), Color(1.0, 0.86, 0.45), 24)
		return
	seg += 1
	var last: Vector2 = holes[holes.size() - 1]
	var step := randf_range(96.0, 132.0)
	var drift := Vector2(randf_range(-26.0, 26.0), randf_range(-26.0, 26.0))
	holes.append(last + dir * step + drift)
	if game == null:
		return
	var center: Vector2 = global_position + holes[holes.size() - 1]
	var n: int = 2 + seg
	for i in range(n):
		var ang := randf() * TAU
		game.spawn_abyss_enemy(center + Vector2(cos(ang), sin(ang)) * randf_range(26.0, 78.0))
	game.spawn_popup("深渊裂开 %d/%d" % [seg, SEGMENTS], center + Vector2(0, -76), Color(0.86, 0.66, 1.0), 20)

func _open() -> void:
	if opened:
		return
	opened = true
	if game != null:
		game.on_abyss_opened(global_position + holes[holes.size() - 1], seg)
	queue_free()

func _draw() -> void:
	var glow: float = 0.6 + 0.4 * sin(pulse * 5.0)
	# 走过的洞：越来越暗的小坑
	for i in range(holes.size()):
		var p: Vector2 = holes[i]
		var k: float = 1.0 - float(i) / float(maxi(1, holes.size()))
		draw_circle(p, HOLE_R * (0.72 + 0.18 * k), Color(0.06, 0.02, 0.12, 0.85 * k))
		draw_arc(p, HOLE_R * (0.72 + 0.18 * k), 0.0, TAU, 28, Color(tint.r, tint.g, tint.b, 0.45 * k), 2.0)
	# 头部的洞
	var head: Vector2 = holes[holes.size() - 1]
	draw_circle(head, HOLE_R * 1.25, Color(tint.r, tint.g, tint.b, 0.10 * glow))
	draw_circle(head, HOLE_R, Color(0.03, 0.01, 0.07, 0.95))
	draw_circle(head, HOLE_R * 0.55, Color(0.0, 0.0, 0.0, 0.98))
	# 旋绕的紫色弧
	for i in range(3):
		var a0: float = pulse * (1.2 + float(i) * 0.5) + float(i) * 2.1
		draw_arc(head, HOLE_R * (0.78 + 0.10 * float(i)), a0, a0 + 2.2, 16, Color(tint.r, tint.g, tint.b, 0.75 - 0.18 * float(i)), 2.5)
	# 进度点
	for i in range(SEGMENTS):
		var px := head.x - 30.0 + float(i) * 20.0
		var lit: bool = i < seg
		draw_circle(Vector2(px, head.y + HOLE_R + 20.0), 4.5, Color(tint.r, tint.g, tint.b, 0.95) if lit else Color(0.25, 0.20, 0.35, 0.9))

	if chest_ready:
		# 深渊宝箱
		var bob: float = sin(pulse * 3.0) * 4.0
		var c := head + Vector2(0, bob)
		draw_circle(c, 62.0, Color(1.0, 0.80, 0.35, 0.10 * glow))
		draw_circle(c, 40.0, Color(1.0, 0.84, 0.40, 0.06 * glow))
		draw_rect(Rect2(c.x - 26, c.y - 18, 52, 34), Color(0.34, 0.22, 0.10, 1.0))
		draw_rect(Rect2(c.x - 26, c.y - 26, 52, 12), Color(0.46, 0.31, 0.14, 1.0))
		draw_rect(Rect2(c.x - 26, c.y - 26, 52, 12), Color(1.0, 0.86, 0.42, 0.9), false, 2.0)
		draw_rect(Rect2(c.x - 26, c.y - 18, 52, 34), Color(1.0, 0.86, 0.42, 0.85), false, 2.0)
		draw_rect(Rect2(c.x - 5, c.y - 6, 10, 12), Color(1.0, 0.90, 0.50, 1.0))
		draw_string(UI.FONT, Vector2(c.x - 90, c.y - 46), "深渊宝箱", HORIZONTAL_ALIGNMENT_CENTER, 180, 16, Color(1.0, 0.92, 0.62))
