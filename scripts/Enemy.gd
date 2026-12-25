extends Node2D

## Enemy: walks straight at the player, deals contact damage, drops XP on death.

var hp := 60.0
var max_hp := 60.0
var speed := 90.0
var contact_damage := 9.0
var radius := 16.0
var is_elite := false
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
	if is_elite:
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
	if game != null and game.is_over:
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
		hit_cooldown = 0.75
		player.take_damage(contact_damage)

func _draw() -> void:
	var body := Color(0.88, 0.24, 0.28)
	if is_elite:
		body = Color(1.0, 0.62, 0.18)
	if flash > 0.0:
		body = Color(1.0, 1.0, 1.0)
	draw_circle(Vector2(0, radius * 0.5), radius * 0.85, Color(0.0, 0.0, 0.0, 0.28))
	draw_circle(Vector2.ZERO, radius, body)
	draw_circle(Vector2.ZERO, radius * 0.55, Color(0.15, 0.03, 0.05, 0.9))
	if is_elite:
		draw_arc(Vector2.ZERO, radius + 6.0, 0.0, TAU, 32, Color(1.0, 0.85, 0.4, 0.8), 3.0)

func take_damage(amount: float) -> void:
	if is_dead:
		return
	hp -= amount
	flash = 0.1
	queue_redraw()
	if game != null:
		game.spawn_popup(str(int(round(amount))), global_position, Color(1.0, 0.92, 0.55))
	if hp <= 0.0:
		_die()

func _die() -> void:
	is_dead = true
	if game != null:
		game.add_kill(score_value, coin_value)
		var player = game.player
		if player != null and is_instance_valid(player):
			player.add_xp(xp_value)
		game.spawn_popup("+%d" % xp_value, global_position, Color(0.6, 1.0, 0.85))
	queue_free()
