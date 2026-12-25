extends Node2D

## Player: joystick / WASD movement, auto attack, chain lightning, XP levels.

signal died

const PROJECTILE_SCRIPT := preload("res://scripts/Projectile.gd")
const JOYSTICK_SCRIPT := preload("res://scripts/Joystick.gd")

@export var move_speed := 310.0
@export var max_hp := 100.0
@export var attack_interval := 0.42
@export var base_damage := 26.0
@export var shots := 1
@export var chain_count := 2
@export var pickup_range := 0.0

var hp := 100.0
var level := 1
var xp := 0
var xp_to_next := 10
var damage := 26.0
var fire_interval := 0.42

var game = null
var arena_half := Vector2(1200.0, 1200.0)

var attack_timer := 0.0
var hurt_flash := 0.0
var facing := Vector2.RIGHT

var stick = null
var stick_layer: CanvasLayer = null
var joystick_active := false
var joystick_origin := Vector2.ZERO
var joystick_dir := Vector2.ZERO

func _ready() -> void:
	add_to_group("player")
	hp = max_hp
	damage = base_damage
	fire_interval = attack_interval

	var cam := Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	add_child(cam)

	stick_layer = CanvasLayer.new()
	stick_layer.layer = 2
	add_child(stick_layer)
	stick = JOYSTICK_SCRIPT.new()
	stick_layer.add_child(stick)

	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2(0, 12), 26.0, Color(0.0, 0.0, 0.0, 0.3))
	var outer := Color(0.32, 0.7, 1.0, 0.95)
	if hurt_flash > 0.0:
		outer = Color(1.0, 0.45, 0.45, 0.95)
	draw_circle(Vector2.ZERO, 25.0, outer)
	draw_circle(Vector2.ZERO, 17.0, Color(0.06, 0.1, 0.16, 0.95))
	draw_circle(Vector2.ZERO, 11.0, Color(0.6, 0.9, 1.0, 0.95))
	var aim := facing.normalized() * 26.0
	draw_line(Vector2.ZERO, aim, Color(1.0, 0.95, 0.6, 0.95), 5.0)

func _process(delta: float) -> void:
	if hurt_flash > 0.0:
		hurt_flash = maxf(0.0, hurt_flash - delta)
		queue_redraw()

	if game != null and game.is_over:
		return

	attack_timer -= delta
	if attack_timer <= 0.0:
		attack_timer = fire_interval
		_fire()

func _physics_process(delta: float) -> void:
	if game != null and game.is_over:
		return

	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1.0

	if joystick_active and joystick_dir.length() > 0.08:
		dir = joystick_dir

	if dir.length() > 1.0:
		dir = dir.normalized()

	if dir.length() > 0.1:
		facing = dir
		queue_redraw()

	position += dir * move_speed * delta
	position.x = clampf(position.x, -arena_half.x, arena_half.x)
	position.y = clampf(position.y, -arena_half.y, arena_half.y)

func _fire() -> void:
	var enemies := get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		return

	var nearest := _nearest_enemy(enemies, global_position)
	if nearest == null:
		return

	facing = (nearest.global_position - global_position).normalized()
	queue_redraw()

	var shot_count := maxi(1, shots)
	var base_angle := facing.angle()
	for i in range(shot_count):
		var spread := 0.0
		if shot_count > 1:
			spread = deg_to_rad(9.0) * (float(i) - float(shot_count - 1) * 0.5)
		var proj := PROJECTILE_SCRIPT.new()
		proj.damage = damage
		proj.chain_left = chain_count
		proj.dir = Vector2.RIGHT.rotated(base_angle + spread)
		proj.target = nearest
		proj.game = game
		proj.position = global_position
		get_parent().add_child(proj)

func _nearest_enemy(list: Array, from_pos: Vector2) -> Node2D:
	var best: Node2D = null
	var best_dist := INF
	for item in list:
		if not is_instance_valid(item):
			continue
		if item.get("is_dead") == true:
			continue
		var d: float = from_pos.distance_squared_to(item.global_position)
		if d < best_dist:
			best_dist = d
			best = item
	return best

func take_damage(amount: float) -> void:
	if game != null and game.is_over:
		return
	hp -= amount
	hurt_flash = 0.12
	queue_redraw()
	if game != null:
		game.spawn_popup("-%d" % int(amount), global_position, Color(1.0, 0.45, 0.45))
	if hp <= 0.0:
		hp = 0.0
		joystick_active = false
		if stick != null:
			stick.visible_stick = false
			stick.queue_redraw()
		died.emit()

func add_xp(amount: int) -> void:
	xp += amount
	while xp >= xp_to_next:
		xp -= xp_to_next
		_level_up()

func _level_up() -> void:
	level += 1
	xp_to_next = int(round(xp_to_next * 1.35)) + 2
	damage += 4.5
	chain_count = mini(chain_count + (1 if level % 3 == 0 else 0), 6)
	if level % 2 == 0:
		shots = mini(shots + 1, 3)
	fire_interval = maxf(0.16, fire_interval * 0.96)
	hp = minf(max_hp, hp + 12.0)
	if game != null:
		game.spawn_popup("LV %d" % level, global_position, Color(0.6, 1.0, 0.7))

func _unhandled_input(event: InputEvent) -> void:
	if game != null and game.is_over:
		return

	var pressed := false
	var released := false
	var pos := Vector2.ZERO
	var moved := false

	if event is InputEventScreenTouch:
		pos = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventScreenDrag:
		pos = event.position
		moved = true
	elif event is InputEventMouseMotion and joystick_active:
		pos = event.position
		moved = true

	if pressed:
		if pos.x < 380.0:
			joystick_active = true
			joystick_origin = pos
			joystick_dir = Vector2.ZERO
			stick.position = pos
			stick.knob = Vector2.ZERO
			stick.visible_stick = true
			stick.queue_redraw()

	if moved and joystick_active:
		var offset := pos - joystick_origin
		var limit := 78.0
		if offset.length() > limit:
			offset = offset.normalized() * limit
		stick.knob = offset
		stick.queue_redraw()
		joystick_dir = offset / limit

	if released and joystick_active:
		joystick_active = false
		joystick_dir = Vector2.ZERO
		if stick != null:
			stick.visible_stick = false
			stick.queue_redraw()
