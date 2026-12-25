extends Node2D

## Player: movement, auto attack, gems, equipment, temporary run buffs.
## Permanent character data (level, gear, currency, passives, gems) lives in Save.

signal died
signal level_up

const PROJECTILE_SCRIPT := preload("res://scripts/Projectile.gd")
const FX_SCRIPT := preload("res://scripts/Fx.gd")
const ZONE_SCRIPT := preload("res://scripts/Zone.gd")
const MINION_SCRIPT := preload("res://scripts/Minion.gd")
const JOYSTICK_SCRIPT := preload("res://scripts/Joystick.gd")
const GEMS := preload("res://scripts/Gems.gd")
const ITEMS := preload("res://scripts/Items.gd")
const PANTHEON := preload("res://scripts/Pantheon.gd")
const ASCEND := preload("res://scripts/Ascend.gd")
const SAVE := preload("res://scripts/Save.gd")
const TALENT := preload("res://scripts/Talent.gd")
const CLASSES := preload("res://scripts/Classes.gd")

@export var move_speed := 320.0
@export var max_hp := 100.0
@export var attack_interval := 0.40
@export var base_damage := 26.0
@export var shots := 1
@export var chain_count := 2

var hp := 100.0

# mana: every cast costs mana, supports raise the cost, regen is flat
var mana := 90.0
var max_mana := 90.0
var mana_regen := 22.0

# iron flask buff
var iron_time := 0.0
const IRON_DR := 0.20
const IRON_DURATION := 8.0

## three flasks: life / mana / iron. charges refill on kills, cd per use.
const POTION_DEFS := [
	{"id": "life", "name": "生命药剂", "cap": 3, "cd": 5.0},
	{"id": "mana", "name": "魔力药剂", "cap": 3, "cd": 5.0},
	{"id": "iron", "name": "坚钢药剂", "cap": 2, "cd": 12.0},
]
var potions: Array = []

# permanent character
var char_level := 1
var char_xp := 0
var char_xp_next := 20

# temporary run growth
var run_level := 1
var run_xp := 0
var run_xp_next := 12

var damage := 26.0
var fire_interval := 0.40

var crit_chance := 0.05
var crit_mult := 2.0
var pickup_range := 230.0
var gold_mult := 1.0

var passive_points := 0
var passives: Dictionary = {}
var class_id := ""
var passive_bonus: Dictionary = {}
var pas_str := 0
var pas_dex := 0
var pas_int := 0
var damage_reduction := 0.0
var hp_regen := 0.0
var kill_leech := 0.0
var buffs: Dictionary = {}
var fire_infuse := false

var active_skill := GEMS.START_SKILL
var supports: Array = []
var owned_actives: Array = ["bolt"]
var owned_supports: Array = []
var support_levels: Dictionary = {}
var max_supports := GEMS.MAX_SUPPORTS
var gem_level := 1
var gem_xp := 0
var gem_quality := 0

# v12 宝石三大类：光环 / 诅咒 / 召唤
var auras: Array = []
var owned_auras: Array = []
var equipped_curses: Array = []
var owned_curses: Array = []
var equipped_summons: Array = []
var owned_summons: Array = []
var curse_timer := 2.0
var summon_timer := 0.2
var minions: Array = []
var aura_slow_tick := 0.0

var equipment: Dictionary = {}
var stash: Array = []
var currency: Dictionary = {}
var equip_bonus: Dictionary = {}
var pantheon_main := ""
var pantheon_sub := ""
var pantheon_bonus: Dictionary = {}
var ascend_ids: Array = []
var ascend_bonus: Dictionary = {}
var shield_hp := 0.0
var shield_cd := 0.0

var game = null
var arena_half := Vector2(1500.0, 850.0)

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
	load_from_save()
	damage = base_damage * (1.0 + SAVE.char_damage_bonus(char_level))
	fire_interval = attack_interval
	hp = total_hp()
	max_mana = 100.0 + 8.0 * float(char_level - 1)
	mana_regen = 22.0 + 1.4 * float(char_level - 1)
	mana = max_mana
	_init_potions()

	var cam := Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 9.0
	add_child(cam)

	stick_layer = CanvasLayer.new()
	stick_layer.layer = 3
	add_child(stick_layer)
	stick = JOYSTICK_SCRIPT.new()
	stick_layer.add_child(stick)

	queue_redraw()

func load_from_save() -> void:
	var d := SAVE.load_data()
	char_level = maxi(1, int(d.get("char_level", 1)))
	char_xp = int(d.get("char_xp", 0))
	char_xp_next = maxi(1, int(d.get("char_xp_next", 20)))

	max_hp += SAVE.char_hp_bonus(char_level)

	var eq = d.get("equipment", {})
	if typeof(eq) == TYPE_DICTIONARY:
		equipment = eq
	if equipment.is_empty():
		equipment["weapon"] = ITEMS.make_item("weapon", 0, 5)

	var st = d.get("stash", [])
	if typeof(st) == TYPE_ARRAY:
		stash = st
	if stash.size() > ITEMS.STASH_CAP:
		stash.resize(ITEMS.STASH_CAP)

	var cur = d.get("currency", {})
	if typeof(cur) == TYPE_DICTIONARY:
		currency = cur
	if currency.is_empty():
		currency["transmute"] = 3
		currency["augment"] = 2

	var ps = d.get("passives", {})
	if typeof(ps) == TYPE_DICTIONARY:
		passives = ps
	passive_points = int(d.get("talent_points", 0))
	class_id = str(d.get("class_id", ""))
	# v13 迁移：旧版 17 节点天赋盘的点数退回，避免死节点吃掉天赋点
	var stale: Array = []
	for id in passives.keys():
		if not TALENT.has(str(id)):
			stale.append(str(id))
	if not stale.is_empty():
		for id in stale:
			passives.erase(id)
			passive_points += 1
	recalc_passives()

	active_skill = str(d.get("active_skill", GEMS.START_SKILL))
	if not GEMS.ACTIVE.has(active_skill):
		active_skill = GEMS.START_SKILL
	var own_a = d.get("owned_actives", [])
	if typeof(own_a) == TYPE_ARRAY:
		owned_actives = own_a
	if not owned_actives.has(active_skill):
		owned_actives.append(active_skill)
	var own_s = d.get("owned_supports", [])
	if typeof(own_s) == TYPE_ARRAY:
		owned_supports = own_s
	var sup = d.get("supports", [])
	if typeof(sup) == TYPE_ARRAY:
		supports = sup
	var slv = d.get("support_levels", {})
	if typeof(slv) == TYPE_DICTIONARY:
		support_levels = slv
	for s in supports:
		if int(support_levels.get(str(s), 0)) <= 0:
			support_levels[str(s)] = 1
	while supports.size() > max_supports:
		supports.pop_back()
	for s in supports:
		if not owned_supports.has(str(s)):
			owned_supports.append(str(s))
	var au = d.get("auras", [])
	if typeof(au) == TYPE_ARRAY:
		auras = au
	var oa = d.get("owned_auras", [])
	if typeof(oa) == TYPE_ARRAY:
		owned_auras = oa
	var oc = d.get("owned_curses", [])
	if typeof(oc) == TYPE_ARRAY:
		owned_curses = oc
	var ec = d.get("equipped_curses", [])
	if typeof(ec) == TYPE_ARRAY:
		equipped_curses = ec
	var os = d.get("owned_summons", [])
	if typeof(os) == TYPE_ARRAY:
		owned_summons = os
	var es = d.get("equipped_summons", [])
	if typeof(es) == TYPE_ARRAY:
		equipped_summons = es
	while equipped_curses.size() > GEMS.MAX_CURSES:
		equipped_curses.pop_back()
	while equipped_summons.size() > GEMS.MAX_SUMMONS:
		equipped_summons.pop_back()
	gem_level = maxi(1, int(d.get("gem_level", 1)))
	gem_quality = clampi(int(d.get("gem_quality", 0)), 0, 20)
	pantheon_main = str(d.get("pantheon_main", ""))
	pantheon_sub = str(d.get("pantheon_sub", ""))
	pantheon_bonus = PANTHEON.bonus(pantheon_main, pantheon_sub)
	ascend_ids = ASCEND.owned_ids(d)
	ascend_bonus = ASCEND.bonus(d)
	recalc_equipment()

func reset_run_progress() -> void:
	run_level = 1
	run_xp = 0
	run_xp_next = 12
	queue_redraw()

func _draw() -> void:
	draw_circle(Vector2(0, 14), 27.0, Color(0.0, 0.0, 0.0, 0.3))
	var outer := Color(0.32, 0.7, 1.0, 0.95)
	if hurt_flash > 0.0:
		outer = Color(1.0, 0.45, 0.45, 0.95)
	draw_circle(Vector2.ZERO, 26.0, outer)
	draw_circle(Vector2.ZERO, 18.0, Color(0.06, 0.1, 0.16, 0.95))
	draw_circle(Vector2.ZERO, 11.0, Color(0.6, 0.9, 1.0, 0.95))
	var aim := facing.normalized() * 27.0
	draw_line(Vector2.ZERO, aim, Color(1.0, 0.95, 0.6, 0.95), 5.0)

	var el := _element()
	var orbit := Color(0.55, 0.75, 1.0, 0.55)
	if el == "fire":
		orbit = Color(1.0, 0.55, 0.22, 0.75)
	elif el == "cold":
		orbit = Color(0.55, 0.88, 1.0, 0.75)
	draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 32, orbit, 2.5)

func _process(delta: float) -> void:
	if hurt_flash > 0.0:
		hurt_flash = maxf(0.0, hurt_flash - delta)
		queue_redraw()

	if game != null and (game.is_over or game.is_paused):
		return

	var regen := eff_regen()
	if regen > 0.0 and hp < total_hp():
		hp = minf(total_hp(), hp + regen * delta)

	mana = minf(mana_cap(), mana + mana_regen * delta)
	if iron_time > 0.0:
		iron_time = maxf(0.0, iron_time - delta)
	_tick_potions(delta)

	_tick_auras(delta)
	_tick_curses(delta)
	_tick_summons(delta)

	attack_timer -= delta
	if attack_timer <= 0.0:
		if mana >= mana_cost():
			attack_timer = _effective_interval()
			_fire()
		else:
			attack_timer = 0.05

## 寒霜光环：每 0.5 秒给附近敌人挂减速
func _tick_auras(delta: float) -> void:
	if not has_aura("aura_frost"):
		return
	aura_slow_tick -= delta
	if aura_slow_tick > 0.0:
		return
	aura_slow_tick = 0.5
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if e.global_position.distance_to(global_position) > 320.0:
			continue
		e.slow_time = maxf(float(e.slow_time), 0.9)
		e.slow_mult = 0.80

## 诅咒：每 4.5 秒把已装备的诅咒砸到最近的一群敌人头上
func _tick_curses(delta: float) -> void:
	if equipped_curses.is_empty():
		return
	curse_timer -= delta
	if curse_timer > 0.0:
		return
	curse_timer = 4.5
	var enemies := get_tree().get_nodes_in_group("enemies")
	var anchor = null
	var best := INF
	for e in enemies:
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		var d: float = e.global_position.distance_to(global_position)
		if d < best:
			best = d
			anchor = e
	if anchor == null or best > 620.0:
		return
	var center: Vector2 = anchor.global_position
	for cid in equipped_curses:
		var c: Dictionary = GEMS.CURSE.get(str(cid), {})
		if c.is_empty():
			continue
		var radius := float(c.get("radius", 260.0))
		var dur := float(c.get("duration", 8.0))
		var col := GEMS.curse_color(str(cid))
		for e in enemies:
			if not is_instance_valid(e) or e.get("is_dead") == true:
				continue
			if e.global_position.distance_to(center) > radius:
				continue
			match str(cid):
				"curse_flammable":
					e.vuln_time = maxf(float(e.vuln_time), dur)
					e.vuln_mult = maxf(float(e.vuln_mult), 1.18)
					e.ignite_time = maxf(float(e.ignite_time), dur)
					e.ignite_dps = maxf(float(e.ignite_dps), damage * 0.25)
				"curse_vulnerable":
					e.vuln_time = maxf(float(e.vuln_time), dur)
					e.vuln_mult = maxf(float(e.vuln_mult), 1.25)
				"curse_temporal":
					e.slow_time = maxf(float(e.slow_time), dur)
					e.slow_mult = minf(float(e.slow_mult) if float(e.slow_time) > 0.0 else 1.0, 0.65)
				"curse_enfeeble":
					e.enfeeble_time = maxf(float(e.enfeeble_time), dur)
					e.enfeeble_mult = minf(float(e.enfeeble_mult), 0.70)
			e.curse_tint = col
			e.queue_redraw()
		var fx = FX_SCRIPT.new()
		fx.kind = "ring"
		fx.size_len = radius
		fx.tint = col
		fx.life = 0.5
		fx.total = 0.5
		fx.position = center
		get_parent().add_child(fx)
	if game != null:
		game.spawn_popup("诅咒落下", center + Vector2(0, -30), Color(0.78, 0.62, 1.0), 18)

## 召唤：维持场上随从数量
func _tick_summons(delta: float) -> void:
	if equipped_summons.is_empty():
		return
	summon_timer -= delta
	if summon_timer > 0.0:
		return
	summon_timer = 1.2
	var alive: Array = []
	for m in minions:
		if is_instance_valid(m) and not bool(m.is_dead):
			alive.append(m)
	minions = alive
	if minions.size() >= equipped_summons.size():
		return
	var sid := str(equipped_summons[minions.size()])
	var cfg: Dictionary = GEMS.SUMMON.get(sid, {})
	if cfg.is_empty():
		return
	var m2 = MINION_SCRIPT.new()
	m2.game = game
	m2.hero = self
	m2.kind = str(cfg["kind"])
	m2.max_hp = float(cfg["hp"]) * (1.0 + 0.10 * float(gem_level - 1))
	m2.hp = m2.max_hp
	m2.dmg = float(cfg["dmg"]) * (1.0 + 0.06 * float(gem_level - 1)) * eff_damage_mult()
	m2.move_speed = float(cfg["speed"])
	m2.atk_cd = float(cfg["cd"])
	m2.tint = GEMS.summon_color(sid)
	m2.gem_id = sid
	m2.position = global_position + Vector2(randf_range(-56, 56), randf_range(-46, 46))
	get_parent().add_child(m2)
	minions.append(m2)

func _physics_process(delta: float) -> void:
	if game != null and (game.is_over or game.is_paused):
		return

	if has_ascend("ward4"):
		if shield_hp <= 0.0:
			shield_cd = maxf(0.0, shield_cd - delta)
			if shield_cd <= 0.0:
				shield_hp = total_hp() * 0.30
				shield_cd = 16.0
				if game != null:
					game.spawn_popup("死守护盾就绪", global_position + Vector2(0, -46), Color(0.60, 0.88, 1.0), 22)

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

	position += dir * eff_move() * delta
	position.x = clampf(position.x, -arena_half.x, arena_half.x)
	position.y = clampf(position.y, -arena_half.y, arena_half.y)

# ---------------------------------------------------------------- derived stats

## 光环占用的最大魔力比例（保留）
func aura_reserve() -> float:
	var r := 0.0
	for a in auras:
		r += GEMS.aura_reserve(str(a))
	return clampf(r, 0.0, 0.75)

func mana_cap() -> float:
	var base: float = max_mana + float(equip_bonus.get("mana_add", 0.0))
	return base * (1.0 - aura_reserve())

func has_aura(id: String) -> bool:
	return auras.has(id)

func total_hp() -> float:
	var base: float = max_hp + float(equip_bonus.get("life_add", 0.0))
	base *= 1.0 + float(passive_bonus.get("hp_pct", 0.0)) / 100.0
	if has_aura("aura_bulwark"):
		base *= 1.12
	return base

func eff_move() -> float:
	return move_speed * (1.0 + float(equip_bonus.get("move_pct", 0.0)) / 100.0)

func eff_pickup() -> float:
	return pickup_range + float(equip_bonus.get("pickup_add", 0.0))

func eff_gold() -> float:
	return gold_mult * (1.0 + float(equip_bonus.get("gold_pct", 0.0)) / 100.0)

func eff_regen() -> float:
	var r: float = hp_regen + float(equip_bonus.get("regen_add", 0.0))
	if has_aura("aura_renew"):
		r += 3.0
	return r

func eff_crit() -> float:
	var c: float = crit_chance + float(equip_bonus.get("crit_add", 0.0)) / 100.0
	if has_aura("aura_storm"):
		c += 0.12
	return minf(c, 0.88)

func eff_critmult() -> float:
	var m: float = crit_mult + float(equip_bonus.get("critmult_add", 0.0)) / 100.0
	if has_aura("aura_storm"):
		m += 0.20
	return m

func eff_damage_mult() -> float:
	return 1.0 + float(equip_bonus.get("damage_pct", 0.0)) / 100.0

func has_ascend(nid: String) -> bool:
	return ascend_ids.has(nid)

## 万神殿「金喉」这类掉落加成，交给 Main 叠到地图掉落倍率上
func eff_loot_pct() -> float:
	return float(pantheon_bonus.get("loot_pct", 0.0))

func eff_dr() -> float:
	var dr: float = damage_reduction
	dr += float(equip_bonus.get("armour_add", 0.0)) / 100.0
	dr += float(equip_bonus.get("res_add", 0.0)) / 300.0
	dr -= float(passive_bonus.get("dmg_taken_pct", 0.0)) / 100.0
	if iron_time > 0.0:
		dr += IRON_DR
	return clampf(dr, 0.0, 0.80)

func recalc_equipment() -> void:
	var acc := {
		"damage_pct": 0.0, "cast_pct": 0.0, "crit_add": 0.0, "critmult_add": 0.0,
		"life_add": 0.0, "armour_add": 0.0, "res_add": 0.0, "regen_add": 0.0,
		"gold_pct": 0.0, "pickup_add": 0.0, "move_pct": 0.0,
	}
	for slot in equipment.keys():
		var item = equipment[slot]
		if item == null:
			continue
		var one: Dictionary = ITEMS.bonus_of(item)
		for key in one.keys():
			acc[key] = float(acc.get(key, 0.0)) + float(one[key])
	pantheon_bonus = PANTHEON.bonus(pantheon_main, pantheon_sub)
	for key in pantheon_bonus.keys():
		acc[key] = float(acc.get(key, 0.0)) + float(pantheon_bonus[key])
	for key in ascend_bonus.keys():
		acc[key] = float(acc.get(key, 0.0)) + float(ascend_bonus[key])
	for key in passive_bonus.keys():
		if key == "hp_pct" or key == "dmg_taken_pct":
			continue
		acc[key] = float(acc.get(key, 0.0)) + float(passive_bonus[key])
	equip_bonus = acc
	hp = minf(hp, total_hp())

func equip_from_stash(index: int) -> void:
	if index < 0 or index >= stash.size():
		return
	var item: Dictionary = stash[index]
	var slot := str(item["slot"])
	var old = equipment.get(slot, null)
	stash.remove_at(index)
	equipment[slot] = item
	if old != null:
		stash.append(old)
	recalc_equipment()
	queue_redraw()

func unequip(slot: String) -> bool:
	if not equipment.has(slot):
		return false
	if stash.size() >= ITEMS.STASH_CAP:
		return false
	var item = equipment[slot]
	equipment.erase(slot)
	stash.append(item)
	recalc_equipment()
	queue_redraw()
	return true

func add_equip_item(item: Dictionary) -> bool:
	if stash.size() >= ITEMS.STASH_CAP:
		return false
	stash.append(item)
	return true

func sell_stash_item(index: int) -> Dictionary:
	if index < 0 or index >= stash.size():
		return {"ok": false, "msg": "没有选中物品"}
	var item: Dictionary = stash[index]
	var gold: int = ITEMS.sell_value(item)
	var name: String = ITEMS.item_name(item)
	stash.remove_at(index)
	return {"ok": true, "msg": "出售 %s，获得 %d 金币" % [name, gold], "gold": gold}

func decompose_stash_item(index: int) -> Dictionary:
	if index < 0 or index >= stash.size():
		return {"ok": false, "msg": "没有选中物品"}
	var item: Dictionary = stash[index]
	var parts: Array = ITEMS.decompose_parts(item)
	var name: String = ITEMS.item_name(item)
	stash.remove_at(index)
	for p in parts:
		add_currency(str(p["id"]), int(p["count"]))
	return {"ok": true, "msg": "分解 %s → %s" % [name, ITEMS.parts_text(parts)]}

func sell_equipped(slot: String) -> Dictionary:
	if not equipment.has(slot):
		return {"ok": false, "msg": "该位置没有装备"}
	var item: Dictionary = equipment[slot]
	var gold: int = ITEMS.sell_value(item)
	var name: String = ITEMS.item_name(item)
	equipment.erase(slot)
	recalc_equipment()
	return {"ok": true, "msg": "出售 %s，获得 %d 金币" % [name, gold], "gold": gold}

func decompose_equipped(slot: String) -> Dictionary:
	if not equipment.has(slot):
		return {"ok": false, "msg": "该位置没有装备"}
	var item: Dictionary = equipment[slot]
	var parts: Array = ITEMS.decompose_parts(item)
	var name: String = ITEMS.item_name(item)
	equipment.erase(slot)
	recalc_equipment()
	for p in parts:
		add_currency(str(p["id"]), int(p["count"]))
	return {"ok": true, "msg": "分解 %s → %s" % [name, ITEMS.parts_text(parts)]}

func add_currency(cid: String, amount: int) -> void:
	var have: int = int(currency.get(cid, 0))
	currency[cid] = have + amount

func has_currency(cid: String, amount: int = 1) -> bool:
	return int(currency.get(cid, 0)) >= amount

# ---------------------------------------------------------------- gems

func support_lv(id: String) -> int:
	if not supports.has(id):
		return 0
	return maxi(1, int(support_levels.get(id, 1)))

func support_count(id: String) -> int:
	return support_lv(id)

## Link a support skill onto the starting skill. Duplicates upgrade its level.
## 宝石商人买到的辅助石进库存，这里再装进连接槽
func equip_support(id: String) -> Dictionary:
	if not GEMS.SUPPORT.has(id):
		return {"ok": false, "msg": "未知辅助"}
	if not owned_supports.has(id):
		return {"ok": false, "msg": "还没买这颗宝石"}
	if supports.has(id):
		return {"ok": false, "msg": "已经在连接槽里"}
	if not GEMS.fits(active_skill, id):
		return {"ok": false, "msg": "%s %s" % [GEMS.support_name(id), GEMS.fits_desc(active_skill, id)]}
	if supports.size() >= max_supports:
		return {"ok": false, "msg": "辅助槽已满（%d 个），先卸一颗" % max_supports}
	supports.append(id)
	if int(support_levels.get(id, 0)) <= 0:
		support_levels[id] = 1
	queue_redraw()
	return {"ok": true, "msg": "装入 %s" % GEMS.support_name(id)}

func unequip_support(id: String) -> Dictionary:
	if not supports.has(id):
		return {"ok": false, "msg": "没有装在槽里"}
	supports.erase(id)
	queue_redraw()
	return {"ok": true, "msg": "卸下 %s（宝石还在库存）" % GEMS.support_name(id)}

## 切换主技能（需已拥有）
func set_active_skill(id: String) -> Dictionary:
	if not GEMS.ACTIVE.has(id):
		return {"ok": false, "msg": "未知技能"}
	if not owned_actives.has(id):
		return {"ok": false, "msg": "还没买这颗技能石"}
	if active_skill == id:
		return {"ok": false, "msg": "已经在用了"}
	active_skill = id
	queue_redraw()
	var keep: Array = []
	for s in supports:
		if GEMS.fits(id, str(s)):
			keep.append(s)
	var dropped: int = supports.size() - keep.size()
	supports = keep
	var msg := "主技能换成 %s" % GEMS.active_name(id)
	if dropped > 0:
		msg += "，%d 颗不兼容辅助自动卸下" % dropped
	return {"ok": true, "msg": msg}

func link_support(id: String) -> Dictionary:
	if not GEMS.SUPPORT.has(id):
		return {"ok": false, "msg": "未知辅助"}
	if not GEMS.fits(active_skill, id):
		return {"ok": false, "msg": "%s %s，换主技能再用" % [GEMS.support_name(id), GEMS.fits_desc(active_skill, id)]}
	var lv := support_lv(id)
	if lv > 0:
		var next := mini(lv + 1, 5)
		support_levels[id] = next
		queue_redraw()
		return {"ok": true, "msg": "%s 强化到 Lv%d" % [GEMS.support_name(id), next], "upgrade": true}
	if supports.size() >= max_supports:
		return {"ok": false, "msg": "辅助槽已满（%d 个）" % max_supports}
	supports.append(id)
	support_levels[id] = 1
	queue_redraw()
	return {"ok": true, "msg": "连接 %s，技能形态改变" % GEMS.support_name(id), "upgrade": false}

func _element() -> String:
	return GEMS.active_element(active_skill)

# ---------------------------------------------------------------- mana & flasks

## Supports raise the mana cost, so a heavily linked skill drains the pool.
func mana_cost() -> float:
	var c := 4.0 * float(_sk().get("mana", 1.0))
	c *= 1.0 + 0.22 * float(_sup("multi"))
	c *= 1.0 + 0.20 * float(_sup("barrage"))
	c *= 1.0 + 0.18 * float(_sup("chain"))
	c *= 1.0 + 0.10 * float(_sup("huge"))
	c *= 1.0 + 0.08 * float(_sup("split"))
	c *= 1.0 + 0.10 * float(_sup("pierce"))
	c *= 1.0 + 0.30 * float(_sup("echo"))
	var infuse := _sup("fire_infuse") + _sup("cold_infuse") + _sup("lightning_infuse")
	c *= 1.0 + 0.15 * float(infuse)
	return c

func _init_potions() -> void:
	potions = []
	for d in POTION_DEFS:
		potions.append({
			"id": str(d["id"]),
			"name": str(d["name"]),
			"cap": int(d["cap"]),
			"cd": float(d["cd"]),
			"charges": int(d["cap"]),
			"cd_left": 0.0,
			"acc": 0.0,
		})

func _tick_potions(delta: float) -> void:
	for p in potions:
		p["cd_left"] = maxf(0.0, float(p["cd_left"]) - delta)

func potion_can_use(i: int) -> bool:
	if i < 0 or i >= potions.size():
		return false
	var p: Dictionary = potions[i]
	return int(p["charges"]) > 0 and float(p["cd_left"]) <= 0.0

func potion_label(i: int) -> String:
	if i < 0 or i >= potions.size():
		return ""
	var p: Dictionary = potions[i]
	if float(p["cd_left"]) > 0.0:
		return "%s %d／%d　%0.0fs" % [str(p["name"]), int(p["charges"]), int(p["cap"]), ceil(float(p["cd_left"]))]
	return "%s %d／%d" % [str(p["name"]), int(p["charges"]), int(p["cap"])]

func use_potion(i: int) -> String:
	if i < 0 or i >= potions.size():
		return ""
	var p: Dictionary = potions[i]
	if int(p["charges"]) <= 0:
		return "%s 没有充能" % str(p["name"])
	if float(p["cd_left"]) > 0.0:
		return "%s 还在冷却" % str(p["name"])
	p["charges"] = int(p["charges"]) - 1
	p["cd_left"] = float(p["cd"])
	var pid := str(p["id"])
	if has_ascend("ward2"):
		hp = minf(total_hp(), hp + total_hp() * 0.06)
	if pid == "life":
		hp = minf(total_hp(), hp + total_hp() * 0.35)
		if game != null:
			game.spawn_popup("+%d 生命" % int(round(total_hp() * 0.35)), global_position + Vector2(0, -40), Color(0.55, 1.0, 0.60), 22)
		return "饮下生命药剂"
	if pid == "mana":
		mana = minf(mana_cap(), mana + mana_cap() * 0.40)
		if game != null:
			game.spawn_popup("+%d 魔力" % int(round(mana_cap() * 0.40)), global_position + Vector2(0, -40), Color(0.55, 0.80, 1.0), 22)
		return "饮下魔力药剂"
	if pid == "iron":
		iron_time = IRON_DURATION
		if game != null:
			game.spawn_popup("坚钢　减伤 +20%", global_position + Vector2(0, -40), Color(1.0, 0.85, 0.45), 22)
		return "坚钢药剂生效"
	return ""

## Kills slowly refill flasks; elites and bosses give much more.
func gain_potion_charge(elite: bool = false) -> void:
	var charge_mult: float = 1.6 if has_ascend("ward2") else 1.0
	for p in potions:
		var rate := 0.16
		if str(p["id"]) == "iron":
			rate = 0.08 if not elite else 0.6
		elif elite:
			rate = 0.8
		p["acc"] = float(p["acc"]) + rate * charge_mult
		var whole := int(floor(float(p["acc"])))
		if whole > 0:
			p["acc"] = float(p["acc"]) - float(whole)
			p["charges"] = mini(int(p["cap"]), int(p["charges"]) + whole)

func refill_potions() -> void:
	for p in potions:
		p["charges"] = int(p["cap"])
		p["cd_left"] = 0.0
		p["acc"] = 0.0

func _elements() -> Array:
	var el := GEMS.active_element(active_skill)
	var list: Array = []
	if el != "none" and el != "chaos":
		list.append(el)
	for s in supports:
		var sid := str(s)
		if sid.ends_with("_infuse") and GEMS.fits(active_skill, sid):
			var e: String = sid.replace("_infuse", "")
			if not list.has(e):
				list.append(e)
	if fire_infuse and not list.has("fire"):
		list.append("fire")
	return list

func _effective_interval() -> float:
	var cast_mult: float = 1.0 + float(equip_bonus.get("cast_pct", 0.0)) / 100.0
	var sk: Dictionary = _sk()
	var v: float = fire_interval * float(sk.get("cast", 1.0)) / cast_mult
	v *= 1.0 - 0.14 * float(_sup("faster"))
	v /= 1.0 + float(quality_info()["cast"])
	return maxf(0.08, v)

func _effective_chain() -> int:
	return mini(chain_count + _sup("chain"), 12)

func _range_mult() -> float:
	var q: float = float(quality_info()["range"])
	var extra: float = 0.0
	if gem_quality >= 20 and GEMS.behavior_of(str(active_skill)) == "nova":
		extra = 0.15
	return 1.0 + 0.30 * float(_sup("wide")) + q + extra

func _proj_color() -> Color:
	var el := GEMS.active_element(active_skill)
	if el == "none":
		el = "none"
	for s in supports:
		var sid := str(s)
		if sid.ends_with("_infuse") and GEMS.fits(active_skill, sid):
			el = sid.replace("_infuse", "")
			break
	return GEMS.element_color(el)

func _sk() -> Dictionary:
	return GEMS.ACTIVE.get(active_skill, GEMS.ACTIVE["bolt"])

## 当前主技能的品质词条（0~20% 品质，仿 PoE 每颗宝石专属加成）
func quality_info() -> Dictionary:
	return GEMS.quality_info(str(active_skill), gem_quality)

## 元素异常倍率（点燃 / 冰缓 / 感电），宝石品质越高越强
func elem_ailment_mult(kind: String) -> float:
	var q := quality_info()
	match kind:
		"ignite":
			return 1.0 + float(q["ignite"])
		"chill":
			return 1.0 + float(q["chill"])
		"shock":
			return 1.0 + float(q["shock"])
	return 1.0

## 连在当前技能上的辅助石等级（连不上的辅助返回 0，不生效也不显示）
func _sup(id: String) -> int:
	if not GEMS.fits(active_skill, id):
		return 0
	return support_lv(id)

func _fire() -> void:
	var enemies := get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		return

	var nearest := _nearest_enemy(enemies, global_position)
	if nearest == null:
		return

	facing = (nearest.global_position - global_position).normalized()
	queue_redraw()

	var sk := _sk()
	var qinfo := quality_info()
	var lv := gem_level + 2 * _sup("empower")
	var dmg: float = damage * float(sk["dmg"]) * eff_damage_mult()
	dmg *= 1.0 + float(qinfo["dmg"])
	dmg *= 1.0 + 0.08 * float(lv - 1)
	dmg *= 1.0 + 0.05 * float(maxi(0, supports.size() - 1))
	dmg *= 1.0 + 0.52 * float(_sup("controlled"))
	dmg *= 1.0 + 0.45 * float(_sup("heavy_shot"))
	if _sup("echo") > 0:
		dmg *= 1.0 - 0.22 * float(_sup("echo"))

	var crit_c := eff_crit() + 0.07 * float(_sup("crit"))
	if _sup("controlled") > 0:
		crit_c = 0.0

	var aura_mult := 1.0
	if has_aura("aura_flame"):
		aura_mult *= 1.18
	if has_aura("aura_frost"):
		aura_mult *= 1.10
	dmg *= aura_mult

	var elems := _elements()
	if has_aura("aura_flame") and not elems.has("fire"):
		elems.append("fire")
	mana = maxf(0.0, mana - mana_cost())
	_emit_shots(dmg, crit_c, elems, nearest)

func _emit_shots(dmg: float, crit_c: float, elems: Array, nearest: Node2D) -> void:
	var reps := 1 + _sup("echo")
	for r in range(reps):
		if r > 0:
			# 回响：第二段稍微散开，肉眼能看出是两次
			pass
		match GEMS.behavior_of(active_skill):
			"melee":
				_cast_melee(dmg, crit_c, elems)
			"nova":
				_cast_nova(dmg, crit_c, elems)
			"ground":
				_cast_ground(dmg, elems, nearest, r)
			"beam":
				_cast_beam(dmg, crit_c, elems, nearest, r)
			_:
				_cast_proj(dmg, crit_c, elems, nearest, r)

# ---------------------------------------------------------------- cast shapes

func _cast_proj(dmg: float, crit_c: float, elems: Array, nearest: Node2D, rep: int) -> void:
	var huge := _sup("huge")
	var barrage := _sup("barrage")
	var shot_count := mini(1 + _sup("multi") + (4 if barrage > 0 else 0), 12)
	var spread_step := 0.0
	if shot_count > 1:
		spread_step = deg_to_rad(15.0 if barrage > 0 else 10.0)
	var shot_dmg := dmg * (1.0 - 0.07 * float(barrage))
	shot_dmg *= 1.0 + 0.15 * float(huge)

	var qmult: float = 1.0 + 0.01 * float(gem_quality)
	var spd := float(_sk().get("cast", 1.0))
	var proj_speed: float = 1020.0 / maxf(0.2, spd) * (1.0 - 0.12 * float(huge)) * qmult
	proj_speed *= 1.0 + 0.55 * float(_sup("swift_shot"))
	proj_speed *= 1.0 - 0.30 * float(_sup("heavy_shot"))
	var chains := mini(chain_count + _sup("chain"), 12)
	var base_angle := facing.angle() + deg_to_rad(4.0) * float(rep)
	var col := _proj_color()

	for i in range(shot_count):
		var offset := 0.0
		if shot_count > 1:
			offset = spread_step * (float(i) - float(shot_count - 1) * 0.5)
		var proj = PROJECTILE_SCRIPT.new()
		proj.damage = shot_dmg
		proj.chain_left = chains
		proj.crit_chance = minf(0.95, crit_c)
		proj.crit_mult = eff_critmult()
		proj.speed = proj_speed
		proj.elements = elems
		proj.hit_radius = 24.0 * _range_mult() * (1.0 + 0.55 * float(huge)) * qmult
		proj.chain_radius = 330.0 * _range_mult() * qmult
		proj.radius_scale = 1.0 + 0.55 * float(huge)
		proj.turn_rate = 0.12 + 0.22 * float(_sup("homing"))
		proj.split_left = 2 * _sup("split") + 2 * _sup("fork")
		proj.pierce_left = 2 * _sup("pierce")
		proj.tint = col
		proj.dir = Vector2.RIGHT.rotated(base_angle + offset)
		proj.target = nearest
		proj.game = game
		proj.position = global_position
		get_parent().add_child(proj)

## 近战：扇形（横扫/重击）或整圈（旋风）
func _cast_melee(dmg: float, crit_c: float, elems: Array) -> void:
	var is_whirl := active_skill == "whirl"
	var half_angle := PI if is_whirl else deg_to_rad(60.0)
	if active_skill == "slam":
		half_angle = deg_to_rad(32.0)
	var reach: float = 210.0 if is_whirl else 200.0
	reach *= _range_mult() * (1.0 + 0.20 * float(_sup("wide")))
	if active_skill == "slam":
		reach *= 1.25
	_summon_fx("arc", global_position, facing, reach, half_angle * 2.0, _proj_color())
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		var to: Vector2 = e.global_position - global_position
		if to.length() > reach + float(e.radius):
			continue
		if not is_whirl:
			if absf(facing.angle_to(to)) > half_angle:
				continue
		var crit := randf() < crit_c
		e.take_damage(dmg * (crit_mult if crit else 1.0), crit, elems)
		_apply_leech(dmg)

## 环形爆发：以自身为中心
func _cast_nova(dmg: float, crit_c: float, elems: Array) -> void:
	var radius := 250.0 * _range_mult() * (1.0 + 0.20 * float(_sup("wide")))
	_summon_fx("ring", global_position, facing, radius, 0.0, _proj_color())
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if e.global_position.distance_to(global_position) > radius + float(e.radius):
			continue
		var crit := randf() < crit_c
		e.take_damage(dmg * (crit_mult if crit else 1.0), crit, elems)
		_apply_leech(dmg)

## 地面：在目标脚下铺一块持续伤害区
func _cast_ground(dmg: float, elems: Array, nearest: Node2D, rep: int) -> void:
	var radius := 130.0 * _range_mult() * (1.0 + 0.20 * float(_sup("lasting")))
	var qd: float = float(quality_info()["duration"])
	var life := 4.5 * (1.0 + 0.60 * float(_sup("lasting")) + qd)
	if gem_quality >= 20 and GEMS.behavior_of(str(active_skill)) == "ground":
		life += 2.0
	var pos: Vector2 = nearest.global_position
	if rep > 0:
		pos += Vector2(randf_range(-70, 70), randf_range(-70, 70))
	var z = ZONE_SCRIPT.new()
	z.game = game
	z.damage = dmg * 0.42
	z.radius = radius
	z.life = life
	z.total = life
	z.elements = elems
	z.tint = _proj_color()
	z.position = pos
	get_parent().add_child(z)

## 射线：一条直线穿透
func _cast_beam(dmg: float, crit_c: float, elems: Array, nearest: Node2D, rep: int) -> void:
	var length := 760.0 * _range_mult()
	var half_w := 26.0 + 10.0 * float(_sup("wide"))
	var dir := facing
	if rep > 0:
		dir = dir.rotated(deg_to_rad(7.0))
	_summon_fx("line", global_position, dir, length, half_w, _proj_color())
	var from := global_position
	var to := global_position + dir * length
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		var p: Vector2 = e.global_position
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(p, from, to)
		if closest.distance_to(p) > half_w + float(e.radius):
			continue
		var crit := randf() < crit_c
		e.take_damage(dmg * (crit_mult if crit else 1.0), crit, elems)
		_apply_leech(dmg)

func _apply_leech(amount: float) -> void:
	var lv := _sup("leech")
	if lv <= 0:
		return
	heal(amount * 0.04 * float(lv))

func _summon_fx(kind: String, pos: Vector2, dir: Vector2, size: float, spread: float, col: Color) -> void:
	var fx = FX_SCRIPT.new()
	fx.kind = kind
	fx.dir = dir
	fx.size_len = size
	fx.spread = spread
	fx.tint = col
	fx.position = pos
	get_parent().add_child(fx)


func add_gem(gem_type: String, gem_id: String) -> void:
	var res := link_support(gem_id)
	if bool(res["ok"]):
		if game != null:
			game.spawn_popup(str(res["msg"]), global_position + Vector2(0, -46), Color(0.5, 1.0, 0.85), 25)
	else:
		add_currency("transmute", 1)
		if game != null:
			game.spawn_popup("辅助槽已满 → 1 蜕变石", global_position + Vector2(0, -46), Color(1.0, 0.82, 0.3), 24)
	queue_redraw()


func add_gem_xp() -> void:
	if gem_level >= 20:
		return
	gem_xp += 1
	var need: int = 24 + gem_level * 12
	if gem_xp >= need:
		gem_xp = 0
		gem_level += 1
		if game != null:
			game.spawn_popup("技能宝石 %d 级" % gem_level, global_position + Vector2(0, -58), Color(0.7, 0.9, 1.0), 24)

## 棱镜：技能石品质 +5%（上限 20%），提升弹速与命中/连锁范围
func add_gem_quality() -> void:
	if gem_quality >= 20:
		add_currency("wisdom", 2)
		if game != null:
			game.spawn_popup("品质已满 → 2 鉴定卷轴", global_position + Vector2(0, -58), Color(1.0, 0.82, 0.3), 24)
		return
	gem_quality = mini(20, gem_quality + 5)
	if game != null:
		game.spawn_popup("技能品质 +%d%%" % gem_quality, global_position + Vector2(0, -58), Color(0.7, 0.95, 0.85), 25)

# ---------------------------------------------------------------- passives (permanent)

func apply_passive(id: String) -> void:
	passives[id] = true
	recalc_passives()
	recalc_equipment()
	queue_redraw()

## 把职业起始加成 + 所有已点亮节点的 mods 汇总成 passive_bonus，
## 并把力/敏/智换算成生命/攻速/魔力（照 PoE：力加生命、敏加攻速、智加魔力）。
func recalc_passives() -> void:
	var acc := {"hp_pct": 0.0, "dmg_taken_pct": 0.0}
	var st := 0
	var dx := 0
	var it := 0
	var cls: Dictionary = CLASSES.get_def(class_id)
	if not cls.is_empty():
		st += int(cls["str"]) - 14
		dx += int(cls["dex"]) - 14
		it += int(cls["int"]) - 14
		var cb: Dictionary = cls["bonus"]
		for k in cb.keys():
			acc[k] = float(acc.get(k, 0.0)) + float(cb[k])
	for id in passives.keys():
		var mods: Dictionary = TALENT.mods_of(str(id))
		for k in mods.keys():
			var key := str(k)
			var val := float(mods[k])
			if key == "str":
				st += int(val)
			elif key == "dex":
				dx += int(val)
			elif key == "int":
				it += int(val)
			else:
				acc[key] = float(acc.get(key, 0.0)) + val
	pas_str = st
	pas_dex = dx
	pas_int = it
	acc["life_add"] = float(acc.get("life_add", 0.0)) + float(st) * 0.6
	acc["mana_add"] = float(acc.get("mana_add", 0.0)) + float(it) * 0.5
	acc["cast_pct"] = float(acc.get("cast_pct", 0.0)) + float(dx) * 0.15
	passive_bonus = acc

## 洗点：清掉已点亮节点，点数全退（职业起点保留）
func reset_passives() -> int:
	var back := 0
	var keep: Dictionary = {}
	var sid := TALENT.start_id(CLASSES.sector_of(class_id))
	for id in passives.keys():
		if str(id) == sid:
			keep[str(id)] = true
		else:
			back += 1
	passives = keep
	passive_points += back
	recalc_passives()
	recalc_equipment()
	queue_redraw()
	return back

func can_buy_passive(id: String) -> bool:
	return passive_points > 0 and not passives.has(id)

# ---------------------------------------------------------------- temporary run buffs

func apply_buff(id: String) -> void:
	buffs[id] = int(buffs.get(id, 0)) + 1
	match id:
		"power":
			damage *= 1.12
		"haste":
			fire_interval = maxf(0.08, fire_interval * 0.92)
		"multi":
			shots = mini(shots + 1, 8)
		"chain":
			chain_count = mini(chain_count + 1, 12)
		"vitality":
			max_hp += 25.0
			hp = minf(total_hp(), hp + 25.0)
		"swift":
			move_speed = minf(move_speed * 1.07, 640.0)
		"crit":
			crit_chance = minf(crit_chance + 0.06, 0.85)
		"critdmg":
			crit_mult += 0.35
		"pickup":
			pickup_range = minf(pickup_range + 45.0, 900.0)
		"greed":
			gold_mult += 0.25
		"regen":
			hp_regen += 0.6
		"leech":
			kill_leech += 1.5
		"ignite":
			fire_infuse = true
	queue_redraw()

func on_kill() -> void:
	if kill_leech > 0.0:
		hp = minf(total_hp(), hp + kill_leech)
	add_gem_xp()

# ---------------------------------------------------------------- core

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
	if game != null and (game.is_over or game.is_paused):
		return
	var taken: float = amount * (1.0 - eff_dr())
	if shield_hp > 0.0:
		var absorb: float = minf(shield_hp, taken)
		shield_hp -= absorb
		taken -= absorb
		if game != null:
			game.spawn_popup("护盾吸收 %d" % int(round(absorb)), global_position + Vector2(0, -26), Color(0.62, 0.9, 1.0), 20)
	if taken <= 0.0:
		hurt_flash = 0.10
		queue_redraw()
		return
	hp -= taken
	hurt_flash = 0.12
	queue_redraw()
	if game != null:
		game.spawn_popup("-%d" % int(round(taken)), global_position, Color(1.0, 0.45, 0.45), 26)
	if hp <= 0.0:
		hp = 0.0
		joystick_active = false
		if stick != null:
			stick.visible_stick = false
			stick.queue_redraw()
		died.emit()

func heal(amount: float) -> void:
	hp = minf(total_hp(), hp + amount)

## v11 起没有局内临时等级了：击杀经验全部喂给技能石，永久等级在结算时结算
func add_run_xp(_amount: int) -> void:
	pass

func add_xp(amount: int) -> void:
	for i in range(clampi(amount, 0, 4)):
		add_gem_xp()

func _unhandled_input(event: InputEvent) -> void:

	# 手机上手指导摸会被系统同时合成一个鼠标事件，这里只认一份，避免一次点击触发两次
	# （辅助石/战术石是“切换”语义，触发两次等于装上又立刻卸下）
	if event is InputEventMouseButton and event.device == -1:
		return
	if game != null and (game.is_over or game.is_paused):
		return

	var pressed := false
	var released := false
	var pos := Vector2.ZERO
	var moved := false

	if event is InputEventScreenTouch:
		pos = make_input_local(event).position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pos = make_input_local(event).position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventScreenDrag:
		pos = make_input_local(event).position
		moved = true
	elif event is InputEventMouseMotion and joystick_active:
		pos = make_input_local(event).position
		moved = true

	if pressed:
		if pos.x < 620.0 and pos.y > 120.0:
			joystick_active = true
			joystick_origin = pos
			joystick_dir = Vector2.ZERO
			stick.position = pos
			stick.knob = Vector2.ZERO
			stick.visible_stick = true
			stick.queue_redraw()

	if moved and joystick_active:
		var offset := pos - joystick_origin
		var limit := 82.0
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
