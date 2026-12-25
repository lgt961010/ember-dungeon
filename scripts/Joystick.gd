extends Node2D

## Joystick: small on-screen stick drawn inside a CanvasLayer.

var radius := 78.0
var knob := Vector2.ZERO
var visible_stick := false

func _draw() -> void:
	if not visible_stick:
		return
	draw_circle(Vector2.ZERO, radius, Color(0.22, 0.42, 0.85, 0.22))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(0.5, 0.72, 1.0, 0.55), 3.0)
	draw_circle(knob, 30.0, Color(0.42, 0.72, 1.0, 0.55))
	draw_circle(knob, 30.0, Color(0.75, 0.9, 1.0, 0.25))
