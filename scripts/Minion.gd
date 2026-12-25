extends Node2D

## Minion: summoned follower (v12). Walks to the nearest enemy and attacks on a
## cooldown; melee ones swing, ranged ones fire a small bolt. Dies if it takes
## enough contact damage from elites / bosses, and the summoner brings it back.

const PROJECTILE_SCRIPT := preload("res://scripts/Projectile.gd")

var game = null
var hero = null
var kind := "melee"
var hp := 60.0
var max_hp := 60.0
var dmg := 14.0
var move_speed := 150.0
var atk_cd := 0.9
var cooldown := 0.0
var radius := 13.0
var tint := Color(0.86, 0.88, 0.80)
var gem_id := ""
var is_dead := false
var target = null
var retarget := 0.0
var hit_flash := 0.0
var bob := 0.0

func _ready() -> void:
	add_to_group("minions")
	z_index = 4
	bob = randf() * TAU
	queue_redraw()

func setup_visuals() -> void:
	queue_redraw()

func take_hit(amount: float) -> void:
	if is_dead:
		return
	hp -= amount
	hit_flash = 0.16
	queue_redraw()
	if hp <= 0.0:
		_die()

func _die() -> void:
	if is_dead:
		return
	is_dead = true
	if game != null and game.has_method("spawn_popup"):
		game.spawn_popup("%s 消散" % "随从", global_position + Vector2(0, -26), Color(0.9, 0.75, 0.55), 16)
	queue_free()

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if game != null and (game.is_over or game.is_paused):
		return

	bob += delta * 6.0
	cooldown = maxf(0.0, cooldown - delta)
	retarget -= delta
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
		queue_redraw()

	if hero == null or not is_instance_valid(hero):
		return

	if target == null or not is_instance_valid(target) or target.get("is_dead") == true or retarget <= 0.0:
		retarget = 0.4
		target = _find_target()

	var home: Vector2 = hero.global_position
	if global_position.distance_to(home) > 460.0:
		position = home + Vector2(randf_range(-40, 40), randf_range(-40, 40))
		return

	if target == null or not is_instance_valid(target):
		# 没敌人就绕着玩家转
		var slot := float(get_index()) * 1.7
		var want: Vector2 = home + Vector2(cos(bob * 0.25 + slot), sin(bob * 0.25 + slot)) * 70.0
		position = position.move_toward(want, move_speed * 0.6 * delta)
		return

	var to: Vector2 = target.global_position - global_position
	var dist: float = to.length()
	var reach: float = 30.0 if kind == "melee" else 300.0
	if dist > reach:
		var step: Vector2 = to.normalized() * move_speed * delta
		position += step
		if dist > 4.0:
			rotation = 0.0
	else:
		if cooldown <= 0.0:
			cooldown = atk_cd
			_attack(target)

	# 贴到精英/首领身上会被反打
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if int(e.get("boss_tier")) <= 0 and not bool(e.get("is_elite")):
			continue
		if e.global_position.distance_to(global_position) < float(e.radius) + radius + 4.0:
			take_hit(float(e.contact_damage) * delta * 1.6)
			break

func _find_target():
	var best = null
	var best_d := INF
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		var d: float = e.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = e
	return best

func _attack(t) -> void:
	if kind == "melee":
		t.take_damage(dmg, false, [])
		_spawn_swing(t.global_position - global_position)
	else:
		var proj = PROJECTILE_SCRIPT.new()
		proj.damage = dmg
		proj.crit_chance = 0.08
		proj.crit_mult = 1.8
		proj.speed = 620.0
		proj.elements = []
		proj.hit_radius = 18.0
		proj.chain_radius = 240.0
		proj.tint = tint
		proj.dir = (t.global_position - global_position).normalized()
		proj.target = t
		proj.game = game
		proj.position = global_position
		get_parent().add_child(proj)

func _spawn_swing(dir: Vector2) -> void:
	var fx = load("res://scripts/Fx.gd").new()
	fx.kind = "arc"
	fx.dir = dir.normalized() if dir.length() > 1.0 else Vector2.RIGHT
	fx.size_len = 62.0
	fx.spread = deg_to_rad(70.0)
	fx.tint = tint
	fx.life = 0.20
	fx.total = 0.20
	fx.position = global_position
	get_parent().add_child(fx)

func _draw() -> void:
	var body := tint
	if hit_flash > 0.0:
		body = Color(1.0, 0.55, 0.55)
	draw_circle(Vector2(0, 8), radius * 0.9, Color(0, 0, 0, 0.28))
	draw_circle(Vector2.ZERO, radius, body)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 20, Color(body.r * 0.6, body.g * 0.6, body.b * 0.6, 0.9), 2.0)
	# 眼睛
	var eye_y: float = -2.0 + sin(bob) * 1.2
	draw_circle(Vector2(-4, eye_y), 2.1, Color(0.1, 0.12, 0.16))
	draw_circle(Vector2(4, eye_y), 2.1, Color(0.1, 0.12, 0.16))
	# 血条
	if hp < max_hp:
		var w := 30.0
		draw_rect(Rect2(-w * 0.5, -radius - 12.0, w, 4.0), Color(0.08, 0.08, 0.12, 0.9))
		draw_rect(Rect2(-w * 0.5, -radius - 12.0, w * clampf(hp / max_hp, 0.0, 1.0), 4.0), Color(0.55, 0.95, 0.70))
