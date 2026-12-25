extends Node2D

const UI := preload("res://scripts/Ui.gd")

## Enemy: chases the player, applies contact damage, suffers ailments, drops loot.

var hp := 60.0
var max_hp := 60.0
var speed := 92.0
var contact_damage := 9.0
var radius := 16.0
var is_elite := false
var is_boss := false
var boss_tier := 0
## 额外血量倍率（裂隙怪等特殊来源用）
var extra_hp_mult := 1.0
var score_value := 10
var coin_value := 2
var xp_value := 1
var is_dead := false
var phase2 := false

## 稀有怪词缀：只作用于精英 / 盗贼，纯机制，名字自拟
const MOD_POOL := {
	"swift": {"name": "迅捷", "tag": "速", "speed": 1.45, "color": Color(0.55, 0.95, 0.75)},
	"shielded": {"name": "护盾", "tag": "盾", "hp": 1.75, "color": Color(0.55, 0.80, 1.0)},
	"tough": {"name": "坚韧", "tag": "韧", "dr": 0.30, "color": Color(0.78, 0.78, 0.72)},
	"frenzy": {"name": "狂暴", "tag": "狂", "dmg": 1.45, "speed": 1.12, "color": Color(1.0, 0.45, 0.40)},
	"elemental": {"name": "元素之触", "tag": "焰", "dmg": 1.25, "aura": "fire", "color": Color(1.0, 0.66, 0.25)},
	"splitter": {"name": "分裂", "tag": "裂", "split": 2, "color": Color(0.85, 0.55, 1.0)},
	"greedy": {"name": "贪婪", "tag": "贪", "loot": 1.9, "color": Color(1.0, 0.86, 0.35)},
	"leech": {"name": "吸血", "tag": "吸", "leech": 0.35, "color": Color(0.95, 0.35, 0.55)},
}
const MOD_IDS := ["swift", "shielded", "tough", "frenzy", "elemental", "splitter", "greedy", "leech"]

var mods: Array = []
var is_rogue := false
var damage_taken_mult := 1.0
var loot_mult := 1.0
var split_count := 0
var leech := 0.0
var aura_element := ""
var aura_color := Color(0.0, 0.0, 0.0, 0.0)

var game = null
var hit_cooldown := 0.0
var flash := 0.0
var wobble := 0.0

var ignite_time := 0.0
var ignite_dps := 0.0
var chill_time := 0.0
var shock_time := 0.0
# 诅咒 debuff（v12）
var vuln_time := 0.0
var vuln_mult := 1.0
var slow_time := 0.0
var slow_mult := 1.0
var enfeeble_time := 0.0
var enfeeble_mult := 1.0
var curse_tint := Color(0, 0, 0, 0)
var dot_timer := 0.0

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

	max_hp *= extra_hp_mult

	if game != null:
		max_hp *= float(game.get("enemy_hp_mult"))
		contact_damage *= float(game.get("enemy_dmg_mult"))
		speed *= float(game.get("enemy_speed_mult"))

	_apply_mods()

	hp = max_hp
	queue_redraw()

func _apply_mods() -> void:
	if mods.is_empty():
		return
	var hp_mult := 1.0
	var speed_mult := 1.0
	var dmg_mult := 1.0
	var dr := 0.0
	for id in mods:
		if not MOD_POOL.has(str(id)):
			continue
		var m: Dictionary = MOD_POOL[str(id)]
		hp_mult *= float(m.get("hp", 1.0))
		speed_mult *= float(m.get("speed", 1.0))
		dmg_mult *= float(m.get("dmg", 1.0))
		dr = minf(0.72, dr + float(m.get("dr", 0.0)))
		loot_mult *= float(m.get("loot", 1.0))
		split_count += int(m.get("split", 0))
		leech = maxf(leech, float(m.get("leech", 0.0)))
		var aura := str(m.get("aura", ""))
		if aura != "":
			aura_element = aura
			aura_color = Color(m["color"])
	max_hp *= hp_mult
	speed *= speed_mult
	contact_damage *= dmg_mult
	damage_taken_mult = 1.0 - dr

func mod_tags() -> String:
	var bits: Array = []
	for id in mods:
		if MOD_POOL.has(str(id)):
			bits.append(str(MOD_POOL[str(id)]["tag"]))
	return "".join(bits)

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if game != null and (game.is_over or game.is_paused):
		return

	if flash > 0.0:
		flash = maxf(0.0, flash - delta)
		queue_redraw()

	if ignite_time > 0.0:
		ignite_time = maxf(0.0, ignite_time - delta)
		dot_timer -= delta
		if dot_timer <= 0.0:
			dot_timer = 0.5
			_apply_dot(ignite_dps * 0.5)
		if ignite_time <= 0.0:
			ignite_dps = 0.0
			queue_redraw()

	if chill_time > 0.0:
		chill_time = maxf(0.0, chill_time - delta)
		if chill_time <= 0.0:
			queue_redraw()

	if shock_time > 0.0:
		shock_time = maxf(0.0, shock_time - delta)
		if shock_time <= 0.0:
			queue_redraw()

	if vuln_time > 0.0:
		vuln_time = maxf(0.0, vuln_time - delta)
		if vuln_time <= 0.0:
			vuln_mult = 1.0
			queue_redraw()
	if slow_time > 0.0:
		slow_time = maxf(0.0, slow_time - delta)
		if slow_time <= 0.0:
			slow_mult = 1.0
			queue_redraw()
	if enfeeble_time > 0.0:
		enfeeble_time = maxf(0.0, enfeeble_time - delta)
		if enfeeble_time <= 0.0:
			enfeeble_mult = 1.0

	if is_dead:
		return

	var player = game.player if game != null else null
	if player == null or not is_instance_valid(player):
		return

	var to_player: Vector2 = player.global_position - global_position
	var dist: float = to_player.length()
	if dist > 1.0:
		var dir: Vector2 = to_player / dist
		var move_speed := speed
		if chill_time > 0.0:
			move_speed *= 0.60
		if slow_time > 0.0:
			move_speed *= slow_mult
		position += dir * move_speed * delta

	hit_cooldown = maxf(0.0, hit_cooldown - delta)
	var touch_range := radius + 26.0
	if dist < touch_range and hit_cooldown <= 0.0:
		hit_cooldown = 0.85 if is_boss else 0.75
		var hit_dmg := contact_damage
		if enfeeble_time > 0.0:
			hit_dmg *= enfeeble_mult
		player.take_damage(hit_dmg)
		if leech > 0.0:
			hp = minf(max_hp, hp + contact_damage * leech)
			queue_redraw()

func _apply_dot(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	hp -= amount
	flash = 0.06
	queue_redraw()
	if hp <= 0.0:
		_die()

func _draw() -> void:
	var body := Color(0.88, 0.24, 0.28)
	if is_elite:
		body = Color(1.0, 0.62, 0.18)
	if is_boss:
		body = Color(0.62, 0.20, 0.72)
	if flash > 0.0:
		body = Color(1.0, 1.0, 1.0)

	if ignite_time > 0.0:
		body = body.lerp(Color(1.0, 0.45, 0.15), 0.35)
	if curse_tint.a > 0.0:
		body = body.lerp(curse_tint, 0.45)

	draw_circle(Vector2(0, radius * 0.5), radius * 0.85, Color(0.0, 0.0, 0.0, 0.28))
	draw_circle(Vector2.ZERO, radius, body)
	draw_circle(Vector2.ZERO, radius * 0.55, Color(0.12, 0.02, 0.05, 0.9))

	if curse_tint.a > 0.0:
		draw_arc(Vector2.ZERO, radius + 8.0, 0.0, TAU, 28, Color(curse_tint.r, curse_tint.g, curse_tint.b, 0.75), 2.0)
	if is_elite and not is_boss:
		draw_arc(Vector2.ZERO, radius + 6.0, 0.0, TAU, 32, Color(1.0, 0.85, 0.4, 0.8), 3.0)
		if aura_element != "":
			draw_arc(Vector2.ZERO, radius + 12.0, 0.0, TAU, 32, Color(aura_color.r, aura_color.g, aura_color.b, 0.55), 2.0)
		var tags := mod_tags()
		if tags != "":
			draw_string(UI.FONT, Vector2(-radius - 10.0, -radius - 8.0), tags, HORIZONTAL_ALIGNMENT_LEFT, radius * 2.0 + 20.0, 12, Color(1.0, 0.92, 0.65, 0.95))
	if is_rogue and not is_boss:
		draw_arc(Vector2.ZERO, radius + 15.0, 0.0, TAU, 36, Color(1.0, 0.72, 0.20, 0.95), 3.0)

	if chill_time > 0.0:
		draw_arc(Vector2.ZERO, radius + 4.0, 0.0, TAU, 28, Color(0.55, 0.88, 1.0, 0.9), 3.0)
	if shock_time > 0.0:
		draw_arc(Vector2.ZERO, radius + 8.0, 0.0, TAU, 28, Color(0.85, 0.75, 1.0, 0.8), 2.0)

	if is_boss:
		var bcol := Color(1.0, 0.34, 0.40, 0.95) if phase2 else Color(1.0, 0.55, 0.95, 0.85)
		draw_arc(Vector2.ZERO, radius + 9.0, 0.0, TAU, 40, bcol, 4.0)
		for i in range(6):
			var ang: float = wobble + float(i) * TAU / 6.0
			var tip: Vector2 = Vector2(cos(ang), sin(ang)) * (radius + 22.0)
			var a1: Vector2 = Vector2(cos(ang - 0.22), sin(ang - 0.22)) * (radius + 4.0)
			var a2: Vector2 = Vector2(cos(ang + 0.22), sin(ang + 0.22)) * (radius + 4.0)
			draw_colored_polygon(PackedVector2Array([a1, tip, a2]), Color(1.0, 0.30, 0.35, 0.92) if phase2 else Color(0.85, 0.35, 0.95, 0.9))

func take_damage(amount: float, is_crit: bool = false, elements: Array = []) -> void:
	if is_dead:
		return
	var vuln := vuln_mult if vuln_time > 0.0 else 1.0
	var dealt := amount * damage_taken_mult * vuln
	var hero = game.player if game != null else null
	if hero != null and is_instance_valid(hero):
		if hero.has_ascend("slay4") and hp <= max_hp * 0.35:
			dealt *= 1.4
		if hero.has_ascend("elem4"):
			var anom := 0
			if ignite_time > 0.0:
				anom += 1
			if chill_time > 0.0:
				anom += 1
			if shock_time > 0.0:
				anom += 1
			if anom >= 2:
				dealt *= 1.25
	if shock_time > 0.0:
		dealt *= 1.25
	hp -= dealt
	flash = 0.1
	queue_redraw()
	# 首领半血：进入二阶段（加速 + 腐蚀地面 + 召唤）
	if is_boss and not phase2 and hp > 0.0 and hp <= max_hp * 0.5:
		phase2 = true
		speed *= 1.3
		contact_damage *= 1.2
		if game != null and game.has_method("boss_phase_two"):
			game.boss_phase_two(self)
		queue_redraw()
	if game != null:
		if is_crit:
			game.spawn_popup("暴击 %d" % int(round(dealt)), global_position + Vector2(0, -14), Color(1.0, 0.66, 0.22), 30)
		else:
			game.spawn_popup("%d" % int(round(dealt)), global_position, Color(1.0, 0.92, 0.55), 24)

	# 宝石品质会加强元素异常（点燃更痛、冰缓与感电更久）
	var im := 1.0
	var cm := 1.0
	var sm := 1.0
	if game != null and game.player != null and is_instance_valid(game.player):
		im = float(game.player.elem_ailment_mult("ignite"))
		cm = float(game.player.elem_ailment_mult("chill"))
		sm = float(game.player.elem_ailment_mult("shock"))
	for el in elements:
		match str(el):
			"fire":
				ignite_time = maxf(ignite_time, 3.0 * im)
				ignite_dps = maxf(ignite_dps, dealt * 0.42 * im)
			"cold":
				chill_time = maxf(chill_time, 3.0 * cm)
			"lightning":
				shock_time = maxf(shock_time, 3.0 * sm)
	if not elements.is_empty():
		queue_redraw()

	if hp <= 0.0:
		_die()

func _die() -> void:
	if is_dead:
		return
	is_dead = true
	if game != null:
		game.add_kill(score_value, coin_value)
		var player = game.player
		if player != null and is_instance_valid(player):
			player.add_xp(xp_value)
			player.on_kill()
			player.gain_potion_charge(is_elite)
		if is_boss:
			game.on_boss_died(global_position, boss_tier)
		else:
			game._drop_loot(global_position, is_elite, is_rogue, loot_mult)
			game._maybe_breach_kill(global_position)
			game._maybe_delirium_kill(global_position)
			game._maybe_card_drop(global_position, is_elite)
			if is_rogue:
				game._make_currency_drop(global_position + Vector2(-26, 8), true)
				game._make_equip_drop(global_position + Vector2(26, 8), -1)
			if split_count > 0:
				game._spawn_split(global_position, max_hp * 0.32, split_count)
			if player.has_ascend("slay2"):
				game.on_kill_blast(global_position, max_hp)
			if ignite_time > 0.0 and player.has_ascend("elem2"):
				game.ignite_spread(global_position, ignite_dps)
	queue_free()
