extends Line2D

## Bolt: short-lived lightning arc drawn between two world points.

var life := 0.16
var max_life := 0.16

func _ready() -> void:
	width = 5.0
	default_color = Color(0.55, 0.88, 1.0, 1.0)
	z_index = 4
	var glow := Line2D.new()
	glow.points = points
	glow.width = 12.0
	glow.default_color = Color(0.35, 0.7, 1.0, 0.28)
	glow.z_index = -1
	add_child(glow)

func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	modulate.a = clampf(life / max_life, 0.0, 1.0)
