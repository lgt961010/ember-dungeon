extends Node2D

## Projectile: homing bolt. Supports can make it huge, splitting, strongly homing,
## chaining or elemental. All shape changes come from the linked supports.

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

var tint := Color(0.55, 0.85, 1.0)
var radius_scale := 1.0
var turn_rate := 0.35
var split_left := 0
var pierce_left := 0
var split_scale := 0.55
var phase := 0.0
var trail: Array = []

func _ready() -> void:
	z_index = 5
	phase = randf() * TAU
	queue_redraw()

func _main_color() -> Color:
	var base := tint
	if not elements.is_empty():
		var el := str(elements[0])
		if el == "fire":
			base = Color(1.0, 0.55, 0.2)
		elif el == "cold":
			base = Color(0.52, 0.86, 1.0)
		elif el == "lightning":
			base = tint if tint != Color(0.55, 0.85, 1.0) else Color(0.72, 0.78, 1.0)
	return Color(base.r, base.g, base.b, 0.55)

func _draw() -> void:
	var main_color := _main_color()
	var core_color := Color(minf(1.0, main_color.r + 0.25), minf(1.0, main_color.g + 0.2), minf(1.0, main_color.b + 0.1), 0.95)
	var r := 9.0 * radius_scale
	var tail_len := 24.0 * radius_scale
	var tail := -dir.normalized() * tail_len
	draw_line(tail, Vector2.ZERO, main_color, 8.0 * radius_scale)
	draw_circle(Vector2.ZERO, r * 1.9, Color(main_color.r, main_color.g, main_color.b, 0.16))
	draw_circle(Vector2.ZERO, r, main_color)
	draw_circle(Vector2.ZERO, r * 0.45, core_color)
	if radius_scale > 1.2:
		draw_arc(Vector2.ZERO, r * 1.55, phase, phase + 4.4, 20, Color(core_color.r, core_color.g, core_color.b, 0.55), 2.0)
	if split_left > 0:
		for i in range(2):
			var ang: float = phase * 1.6 + float(i) * PI
			draw_circle(Vector2(cos(ang), sin(ang)) * (r * 1.7), r * 0.3, Color(core_color.r, core_color.g, core_color.b, 0.7))

func _process(delta: float) -> void:
	if game != null and (game.is_over or game.is_paused):
		return

	life -= delta
	if life <= 0.0:
		queue_free()
		return

	phase += delta * 9.0
	queue_redraw()

	if is_instance_valid(target):
		var want: Vector2 = (target.global_position - global_position)
		if want.length() > 1.0:
			var blended := dir.lerp(want.normalized(), clampf(turn_rate, 0.05, 0.95)).normalized()
			if blended.length() > 0.1:
				dir = blended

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

	# support: split into two smaller bolts to both sides
	if split_left > 0:
		for side in [-1.0, 1.0]:
			var child = get_script().new()
			child.damage = damage * split_scale
			child.chain_left = 0
			child.crit_chance = crit_chance
			child.crit_mult = crit_mult
			child.speed = speed * 0.9
			child.hit_radius = hit_radius * 0.7
			child.radius_scale = radius_scale * 0.65
			child.split_left = split_left - 1
			child.split_scale = split_scale
			child.turn_rate = turn_rate
			child.elements = elements
			child.tint = tint
			child.dir = dir.rotated(0.7 * side)
			child.game = game
			child.position = hit_pos
			child.ignored = ignored.duplicate()
			if game != null:
				get_parent().add_child(child)

	# 穿透：不销毁，继续往前飞，但不再打同一个目标
	if pierce_left > 0:
		pierce_left -= 1
		if game != null:
			game.spawn_bolt(global_position, hit_pos)
		return

	if chain_left > 0:
		var next_target = _find_chain_target(hit_pos)
		if next_target != null:
			var child2 = get_script().new()
			child2.damage = damage * 0.78
			child2.chain_left = chain_left - 1
			child2.crit_chance = crit_chance
			child2.crit_mult = crit_mult
			child2.speed = speed
			child2.hit_radius = hit_radius
			child2.chain_radius = chain_radius
			child2.elements = elements
			child2.tint = tint
			child2.radius_scale = radius_scale * 0.9
			child2.turn_rate = turn_rate
			child2.split_left = maxi(0, split_left - 1)
			child2.dir = (next_target.global_position - hit_pos).normalized()
			child2.target = next_target
			child2.game = game
			child2.position = hit_pos
			child2.ignored = ignored.duplicate()
			get_parent().add_child(child2)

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
