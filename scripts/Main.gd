extends Node2D

## Main: owns the arena, HUD, spawning and the run state.

const PLAYER_SCRIPT := preload("res://scripts/Player.gd")
const ENEMY_SCRIPT := preload("res://scripts/Enemy.gd")
const BOLT_SCRIPT := preload("res://scripts/Bolt.gd")
const POPUP_SCRIPT := preload("res://scripts/Popup.gd")

const ARENA_HALF := Vector2(1200.0, 1200.0)
const VIEW_SIZE := Vector2(720.0, 1280.0)

@export var spawn_interval := 0.40
@export var max_enemies := 110
@export var spawn_radius := 700.0

var kills := 0
var score := 0
var coins := 0
var run_time := 0.0
var spawn_timer := 0.0
var is_over := false

var player = null
var hud: CanvasLayer = null
var stats_label: Label = null
var hp_fill: ColorRect = null
var hp_back: ColorRect = null
var xp_fill: ColorRect = null
var xp_back: ColorRect = null
var tip_label: Label = null
var over_label: Label = null
var over_hint: Label = null

func _ready() -> void:
	randomize()
	_build_background_hint()
	_build_hud()
	_spawn_player()

func _build_background_hint() -> void:
	var grid := Node2D.new()
	grid.name = "Grid"
	grid.set_script(preload("res://scripts/Grid.gd"))
	grid.z_index = -10
	add_child(grid)

func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.name = "HUD"
	add_child(hud)

	stats_label = Label.new()
	stats_label.position = Vector2(24, 20)
	stats_label.add_theme_font_size_override("font_size", 26)
	stats_label.add_theme_color_override("font_color", Color(0.85, 0.93, 1.0))
	stats_label.text = "KILLS 0   SCORE 0   COINS 0"
	hud.add_child(stats_label)

	hp_back = ColorRect.new()
	hp_back.position = Vector2(24, 62)
	hp_back.size = Vector2(320, 18)
	hp_back.color = Color(0.12, 0.14, 0.2, 0.85)
	hud.add_child(hp_back)

	hp_fill = ColorRect.new()
	hp_fill.position = Vector2(26, 64)
	hp_fill.size = Vector2(316, 14)
	hp_fill.color = Color(0.95, 0.35, 0.42)
	hud.add_child(hp_fill)

	xp_back = ColorRect.new()
	xp_back.position = Vector2(24, 88)
	xp_back.size = Vector2(320, 10)
	xp_back.color = Color(0.12, 0.14, 0.2, 0.85)
	hud.add_child(xp_back)

	xp_fill = ColorRect.new()
	xp_fill.position = Vector2(26, 90)
	xp_fill.size = Vector2(0, 6)
	xp_fill.color = Color(0.4, 0.8, 1.0)
	hud.add_child(xp_fill)

	tip_label = Label.new()
	tip_label.position = Vector2(24, VIEW_SIZE.y - 70)
	tip_label.add_theme_font_size_override("font_size", 22)
	tip_label.add_theme_color_override("font_color", Color(0.6, 0.7, 0.85, 0.9))
	tip_label.text = "LEFT SIDE: DRAG TO MOVE   WASD ON PC"
	hud.add_child(tip_label)

	over_label = Label.new()
	over_label.position = Vector2(0, 420)
	over_label.size = Vector2(VIEW_SIZE.x, 120)
	over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_label.add_theme_font_size_override("font_size", 64)
	over_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.42))
	over_label.text = "GAME OVER"
	over_label.visible = false
	hud.add_child(over_label)

	over_hint = Label.new()
	over_hint.position = Vector2(0, 560)
	over_hint.size = Vector2(VIEW_SIZE.x, 80)
	over_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_hint.add_theme_font_size_override("font_size", 30)
	over_hint.add_theme_color_override("font_color", Color(0.8, 0.88, 1.0))
	over_hint.text = "TAP TO RESTART"
	over_hint.visible = false
	hud.add_child(over_hint)

func _spawn_player() -> void:
	player = PLAYER_SCRIPT.new()
	player.name = "Player"
	player.game = self
	player.arena_half = ARENA_HALF
	add_child(player)
	player.died.connect(_on_player_died)

func _process(delta: float) -> void:
	if is_over:
		return
	run_time += delta
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = max(0.12, spawn_interval - run_time * 0.010)
		_try_spawn()
	_update_hud()

func _try_spawn() -> void:
	var living := get_tree().get_nodes_in_group("enemies")
	if living.size() >= max_enemies:
		return

	var enemy := ENEMY_SCRIPT.new()
	enemy.game = self
	var angle := randf() * TAU
	var dist := spawn_radius + randf() * 140.0
	enemy.position = player.position + Vector2(cos(angle), sin(angle)) * dist

	var elite_chance := clampf(0.05 + run_time * 0.0035, 0.0, 0.32)
	enemy.is_elite = randf() < elite_chance
	enemy.speed = randf_range(74.0, 112.0) + minf(run_time * 0.85, 55.0)
	add_child(enemy)

func _update_hud() -> void:
	if stats_label == null or player == null:
		return
	stats_label.text = "KILLS %d   SCORE %d   COINS %d   LV %d" % [kills, score, coins, player.level]
	var hp_ratio := clampf(player.hp / player.max_hp, 0.0, 1.0)
	hp_fill.size.x = 316.0 * hp_ratio
	var xp_ratio := clampf(float(player.xp) / float(player.xp_to_next), 0.0, 1.0)
	xp_fill.size.x = 316.0 * xp_ratio

func add_kill(score_value: int, coin_value: int) -> void:
	kills += 1
	score += score_value
	coins += coin_value
	_update_hud()

func spawn_bolt(from_pos: Vector2, to_pos: Vector2) -> void:
	var bolt := BOLT_SCRIPT.new()
	bolt.points = PackedVector2Array([from_pos, to_pos])
	add_child(bolt)

func spawn_popup(text: String, pos: Vector2, tint: Color) -> void:
	var popup := POPUP_SCRIPT.new()
	popup.text = text
	popup.tint = tint
	popup.position = pos + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0))
	add_child(popup)

func _on_player_died() -> void:
	if is_over:
		return
	is_over = true
	over_label.text = "GAME OVER"
	over_label.visible = true
	over_hint.text = "KILLS %d   SCORE %d\nTAP TO RESTART" % [kills, score]
	over_hint.visible = true
	tip_label.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if not is_over:
		return
	var pressed := false
	if event is InputEventScreenTouch:
		pressed = event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
	if pressed:
		get_tree().reload_current_scene()
