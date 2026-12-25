extends Node2D

## Zone: a patch of damaging ground the player's own skill leaves behind
## (fire rain / poison cloud / frost field). Ticks damage on enemies inside.

var game = null
var damage := 12.0
var radius := 130.0
var life := 4.5
var total := 4.5
var tick := 0.0
var elements: Array = []
var tint := Color(1.0, 0.56, 0.20)
var phase := 0.0

func _ready() -> void:
	z_index = 1
	add_to_group("zones")
	phase = randf() * TAU
	total = maxf(0.1, life)
	tick = 0.12
	queue_redraw()

func _process(delta: float) -> void:
	if game != null and (bool(game.is_paused) or bool(game.is_over)):
		return
	life -= delta
	phase += delta * 3.0
	queue_redraw()
	if life <= 0.0:
		queue_free()
		return

	tick -= delta
	if tick > 0.0:
		return
	tick = 0.4
	var list := get_tree().get_nodes_in_group("enemies")
	for e in list:
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if e.global_position.distance_to(global_position) <= radius + float(e.radius):
			e.take_damage(damage, false, elements)

func _draw() -> void:
	var fade: float = clampf(life / total, 0.0, 1.0)
	var base := tint
	base.a = 0.07 + 0.05 * (0.5 + 0.5 * sin(phase))
	draw_circle(Vector2.ZERO, radius, base)
	# 一簇跳动的火斑 / 毒斑
	for i in range(20):
		var ang: float = float(i) * 2.399 + phase * 0.25
		var dist: float = radius * fmod(float(i) * 0.37, 1.0) * 0.86
		var pos := Vector2(cos(ang), sin(ang)) * dist
		var rr: float = radius * (0.09 + 0.09 * fmod(float(i) * 0.61, 1.0))
		var c := tint
		c.a = (0.09 + 0.08 * (0.5 + 0.5 * sin(phase * 2.0 + float(i)))) * fade
		draw_circle(pos, rr, c)
	var edge := tint
	edge.a = 0.28 * fade + 0.10
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, edge, 1.8)
	var inner := tint
	inner.a = 0.16 * fade
	draw_arc(Vector2.ZERO, radius * 0.55, 0.0, TAU, 28, inner, 1.2)
