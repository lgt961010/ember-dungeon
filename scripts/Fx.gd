extends Node2D

## Fx: short-lived cast shapes so melee / nova / beam actually read on screen.
## Purely visual, no damage here.

var kind := "ring"
var dir := Vector2.RIGHT
var size_len := 200.0
var spread := 0.0
var tint := Color(0.8, 0.9, 1.0)
var life := 0.42
var total := 0.42
var phase := 0.0

func _ready() -> void:
	z_index = 6
	total = maxf(0.05, life)
	phase = randf() * 0.2
	queue_redraw()

func _process(delta: float) -> void:
	life -= delta
	phase += delta
	queue_redraw()
	if life <= 0.0:
		queue_free()

func _draw() -> void:
	var t: float = clampf(1.0 - life / total, 0.0, 1.0)
	var a: float = (1.0 - t) * 0.85
	var col := tint
	col.a = a

	if kind == "arc":
		# 扇形挥击
		var half: float = maxf(0.1, spread * 0.5)
		var base: float = dir.angle()
		var steps := 16
		var pts := PackedVector2Array()
		pts.append(Vector2.ZERO)
		for i in range(steps + 1):
			var ang: float = base - half + (2.0 * half) * float(i) / float(steps)
			var r: float = size_len * (0.72 + 0.28 * t)
			pts.append(Vector2(cos(ang), sin(ang)) * r)
		var fill := col
		fill.a = a * 0.16
		draw_colored_polygon(pts, fill)
		# 三道同心弧，让挥击有"刀风"层次
		for k in range(3):
			var rr: float = size_len * (0.55 + 0.22 * float(k)) * (0.92 + 0.08 * t)
			var arc_pts := PackedVector2Array()
			for i in range(steps + 1):
				var ang2: float = base - half + (2.0 * half) * float(i) / float(steps)
				arc_pts.append(Vector2(cos(ang2), sin(ang2)) * rr)
			var cc := col
			cc.a = a * (0.85 - 0.22 * float(k))
			draw_polyline(arc_pts, cc, 3.0 - float(k) * 0.6)
		return

	if kind == "line":
		# 射线：从原点向前，宽度随 spread
		var side: Vector2 = dir.orthogonal()
		var w: float = maxf(2.0, spread * (0.4 + 0.6 * t))
		var endp: Vector2 = dir * size_len * (0.55 + 0.45 * t)
		var quad := PackedVector2Array([
			side * w * 0.35, endp + side * w * 0.7, endp - side * w * 0.7, -side * w * 0.35,
		])
		var fill := col
		fill.a = a * 0.35
		draw_colored_polygon(quad, fill)
		draw_line(Vector2.ZERO, endp, col, 3.0)
		draw_line(side * w * 0.2, endp + side * w * 0.55, col, 1.4)
		draw_line(-side * w * 0.2, endp - side * w * 0.55, col, 1.4)
		return

	# ring：扩散圆环
	var r: float = size_len * (0.35 + 0.75 * t)
	draw_circle(Vector2.ZERO, r, Color(col.r, col.g, col.b, a * 0.18))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 44, col, 3.0)
	draw_arc(Vector2.ZERO, r * 0.62, 0.0, TAU, 36, Color(col.r, col.g, col.b, a * 0.55), 1.6)
