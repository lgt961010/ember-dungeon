extends Node2D

## Grid: arena backdrop so movement is readable on a wide screen.

const ARENA_HALF := Vector2(1500.0, 850.0)
const STEP := 100.0

func _draw() -> void:
	# 地图外：更暗的底色 + 稀疏格，避免贴边时整屏纯黑
	var outer := Rect2(-ARENA_HALF * 2.4, ARENA_HALF * 4.8)
	draw_rect(outer, Color(0.012, 0.016, 0.030, 1.0))
	var ox := -ARENA_HALF.x * 2.4
	while ox <= ARENA_HALF.x * 2.4:
		draw_line(Vector2(ox, outer.position.y), Vector2(ox, outer.end.y), Color(0.055, 0.075, 0.125, 0.55), 1.0)
		ox += STEP
	var oy := -ARENA_HALF.y * 2.4
	while oy <= ARENA_HALF.y * 2.4:
		draw_line(Vector2(outer.position.x, oy), Vector2(outer.end.x, oy), Color(0.055, 0.075, 0.125, 0.55), 1.0)
		oy += STEP

	var bg := Rect2(-ARENA_HALF, ARENA_HALF * 2.0)
	draw_rect(bg, Color(0.045, 0.065, 0.115, 1.0))

	var line_color := Color(0.12, 0.19, 0.32, 0.8)
	var x := -ARENA_HALF.x
	while x <= ARENA_HALF.x:
		draw_line(Vector2(x, -ARENA_HALF.y), Vector2(x, ARENA_HALF.y), line_color, 2.0)
		x += STEP
	var y := -ARENA_HALF.y
	while y <= ARENA_HALF.y:
		draw_line(Vector2(-ARENA_HALF.x, y), Vector2(ARENA_HALF.x, y), line_color, 2.0)
		y += STEP

	draw_rect(bg, Color(0.35, 0.65, 1.0, 0.45), false, 8.0)
	draw_rect(bg.grow(10.0), Color(0.20, 0.40, 0.70, 0.30), false, 2.0)
