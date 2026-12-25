extends Node2D

## Projectile: homing bolt that chains to nearby enemies and applies ailments.

var damage := 26.0
var speed := 1020.0
var life := 1.4
var chain_left := 2
var chain_radius := 330.0
var hit_radius := 24.0
var crit_chance := 0.05
var crit_mult := 2.0
var dir := Vector2.RIGHT
var target = null
var game = null
var ignored: Array = []
var elements: Array = ["lightning"]

func _ready() -> void:
	z_index = 5
	queue_redraw()

func _draw() -> void:
	var main_color := Color(0.55, 0.85, 1.0, 0.55)
	var core_color := Color(0.72, 0.94, 1.0, 0.95)
	if not elements.is_empty():
		var el := str(elements[0])
		if el == "fire":
			main_color = Color(1.0, 0.55, 0.2, 0.55)
			core_color = Color(1.0, 0.85, 0.45, 0.95)
		elif el == "cold":
			main_color = Color(0.5, 0.85, 1.0, 0.55)
			core_color = Color(0.85, 0.98, 1.0, 0.95)
	var tail := -dir.normalized() * 22.0
	draw_line(tail, Vector2.ZERO, main_color, 8.0)
	draw_circle(Vector2.ZERO, 9.0, main_color)
	draw_circle(Vector2.ZERO, 4.0, core_color)

func _process(delta: float) -> void:
	if game != null and (game.is_over or game.is_paused):
		return

	life -= delta
	if life <= 0.0:
		queue_free()
		return

	if is_instance_valid(target):
		var want: Vector2 = (target.global_position - global_position)
		if want.length() > 1.0:
			var blended := dir.lerp(want.normalized(), 0.35).normalized()
			if blended.length() > 0.1:
				dir = blended
				queue_redraw()

	position += dir * speed * delta

	var victim = _find_hit()
	if victim != null:
		_hit(victim)

func _find_hit():
	var enemies := get_tree().get_nodes_in_group("enemies")
	var best = null
	var best_dist := INF
	for item in enemies:
		if not is_instance_valid(item):
			continue
		if ignored.has(item):
			continue
		if item.get("is_dead") == true:
			continue
		var r: float = 18.0
		if item.get("radius") != null:
			r = item.radius
		var d: float = global_position.distance_to(item.global_position)
		if d < hit_radius + r and d < best_dist:
			best_dist = d
			best = item
	return best

func _hit(victim) -> void:
	var hit_pos: Vector2 = victim.global_position
	if game != null:
		game.spawn_bolt(global_position, hit_pos)

	var crit := randf() < crit_chance
	var dealt := damage * crit_mult if crit else damage
	victim.take_damage(dealt, crit, elements)
	ignored.append(victim)

	if chain_left > 0:
		var next_target = _find_chain_target(hit_pos)
		if next_target != null:
			var child = get_script().new()
			child.damage = damage * 0.78
			child.chain_left = chain_left - 1
			child.crit_chance = crit_chance
			child.crit_mult = crit_mult
			child.speed = speed
			child.hit_radius = hit_radius
			child.chain_radius = chain_radius
			child.elements = elements
			child.dir = (next_target.global_position - hit_pos).normalized()
			child.target = next_target
			child.game = game
			child.position = hit_pos
			child.ignored = ignored.duplicate()
			get_parent().add_child(child)

	queue_free()

func _find_chain_target(from_pos: Vector2):
	var enemies := get_tree().get_nodes_in_group("enemies")
	var best = null
	var best_dist := INF
	for item in enemies:
		if not is_instance_valid(item):
			continue
		if ignored.has(item):
			continue
		if item.get("is_dead") == true:
			continue
		var d: float = from_pos.distance_to(item.global_position)
		if d < chain_radius and d < best_dist:
			best_dist = d
			best = item
	return best
