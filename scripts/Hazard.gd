extends Node2D

## Hazard: a patch of corroded ground left by a boss in its second phase.
## Standing inside it drains life over time, so the fight becomes about space.

var game = null
var radius := 110.0
var life := 9.0
var total := 9.0
var tick := 0.0
var dps := 9.0
var phase := 0.0
var tint := Color(0.72, 0.28, 0.95)

func _ready() -> void:
	z_index = -1
	add_to_group("hazards")
	phase = randf() * TAU
	total = maxf(0.1, life)
	queue_redraw()

func _process(delta: float) -> void:
	if game != null and (bool(game.is_paused) or bool(game.is_over)):
		return
	life -= delta
	phase += delta * 2.4
	queue_redraw()
	if life <= 0.0:
		queue_free()
		return

	tick -= delta
	if tick > 0.0:
		return
	tick = 0.5
	var p = game.player if game != null else null
	if p == null or not is_instance_valid(p):
		return
	if p.global_position.distance_to(global_position) <= radius:
		p.take_damage(dps * 0.5)

func _draw() -> void:
	var fade: float = clampf(life / total, 0.0, 1.0)
	var base := tint
	base.a = 0.16 + 0.10 * (0.5 + 0.5 * sin(phase))
	draw_circle(Vector2.ZERO, radius, base)

	var edge := tint
	edge.a = 0.55 * fade + 0.15
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, edge, 2.5)

	for i in range(3):
		var r: float = radius * (0.32 + 0.24 * float(i)) + sin(phase * 1.4 + float(i)) * 5.0
		var c := tint
		c.a = 0.20 * fade
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, c, 1.6)
