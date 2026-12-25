extends Node2D

## Grid: simple arena backdrop so movement is readable.

const ARENA_HALF := Vector2(1200.0, 1200.0)
const STEP := 120.0

func _draw() -> void:
	var bg := Rect2(-ARENA_HALF, ARENA_HALF * 2.0)
	draw_rect(bg, Color(0.04, 0.06, 0.11, 1.0))

	var line_color := Color(0.13, 0.2, 0.34, 0.75)
	var x := -ARENA_HALF.x
	while x <= ARENA_HALF.x:
		draw_line(Vector2(x, -ARENA_HALF.y), Vector2(x, ARENA_HALF.y), line_color, 2.0)
		x += STEP
	var y := -ARENA_HALF.y
	while y <= ARENA_HALF.y:
		draw_line(Vector2(-ARENA_HALF.x, y), Vector2(ARENA_HALF.x, y), line_color, 2.0)
		y += STEP

	draw_rect(bg, Color(0.35, 0.65, 1.0, 0.35), false, 6.0)
