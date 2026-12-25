extends Node2D

## Enemy: chases the player, deals contact damage, drops coins / gear on death.

var hp := 60.0
var max_hp := 60.0
var speed := 92.0
var contact_damage := 9.0
var radius := 16.0
var is_elite := false
var is_boss := false
var boss_tier := 0
var score_value := 10
var coin_value := 2
var xp_value := 1
var is_dead := false

var game = null
var hit_cooldown := 0.0
var flash := 0.0
var wobble := 0.0

func _ready() -> void:
	add_to_group("enemies")
	wobble = randf() * TAU
	if is_boss:
		max_hp = 520.0 + 380.0 * float(maxi(0, boss_tier - 1))
		radius = 44.0
		contact_damage = 20.0
		score_value = 320 * maxi(1, boss_tier)
		coin_value = 40 * maxi(1, boss_tier)
		xp_value = 40
		speed = 62.0 + 6.0 * float(boss_tier)
	elif is_elite:
		max_hp = 260.0
		radius = 27.0
		contact_damage = 17.0
		score_value = 50
		coin_value = 9
		xp_value = 5
	hp = max_hp
	queue_redraw()

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if game != null and (game.is_over or game.is_paused):
		return

	if flash > 0.0:
		flash = maxf(0.0, flash - delta)
		queue_redraw()

	var player = game.player if game != null else null
	if player == null or not is_instance_valid(player):
		return

	var to_player: Vector2 = player.global_position - global_position
	var dist: float = to_player.length()
	if dist > 1.0:
		var dir: Vector2 = to_player / dist
		position += dir * speed * delta

	hit_cooldown = maxf(0.0, hit_cooldown - delta)
	var touch_range := radius + 26.0
	if dist < touch_range and hit_cooldown <= 0.0:
		hit_cooldown = 0.85 if is_boss else 0.75
		player.take_damage(contact_damage)

func _draw() -> void:
	var body := Color(0.88, 0.24, 0.28)
	if is_elite:
		body = Color(1.0, 0.62, 0.18)
	if is_boss:
		body = Color(0.62, 0.20, 0.72)
	if flash > 0.0:
		body = Color(1.0, 1.0, 1.0)

	draw_circle(Vector2(0, radius * 0.5), radius * 0.85, Color(0.0, 0.0, 0.0, 0.28))
	draw_circle(Vector2.ZERO, radius, body)
	draw_circle(Vector2.ZERO, radius * 0.55, Color(0.12, 0.02, 0.05, 0.9))

	if is_elite and not is_boss:
		draw_arc(Vector2.ZERO, radius + 6.0, 0.0, TAU, 32, Color(1.0, 0.85, 0.4, 0.8), 3.0)

	if is_boss:
		draw_arc(Vector2.ZERO, radius + 9.0, 0.0, TAU, 40, Color(1.0, 0.55, 0.95, 0.85), 4.0)
		for i in range(6):
			var ang: float = wobble + float(i) * TAU / 6.0
			var tip: Vector2 = Vector2(cos(ang), sin(ang)) * (radius + 22.0)
			var a1: Vector2 = Vector2(cos(ang - 0.22), sin(ang - 0.22)) * (radius + 4.0)
			var a2: Vector2 = Vector2(cos(ang + 0.22), sin(ang + 0.22)) * (radius + 4.0)
			draw_colored_polygon(PackedVector2Array([a1, tip, a2]), Color(0.85, 0.35, 0.95, 0.9))

func take_damage(amount: float, is_crit: bool = false) -> void:
	if is_dead:
		return
	hp -= amount
	flash = 0.1
	queue_redraw()
	if game != null:
		if is_crit:
			game.spawn_popup("暴击 %d" % int(round(amount)), global_position + Vector2(0, -14), Color(1.0, 0.66, 0.22), 30)
		else:
			game.spawn_popup("%d" % int(round(amount)), global_position, Color(1.0, 0.92, 0.55), 24)
	if hp <= 0.0:
		_die()

func _die() -> void:
	is_dead = true
	if game != null:
		game.add_kill(score_value, coin_value)
		var player = game.player
		if player != null and is_instance_valid(player):
			player.add_xp(xp_value)
		if is_boss:
			game.on_boss_died(global_position, boss_tier)
		else:
			game._drop_loot(global_position, is_elite)
	queue_free()
