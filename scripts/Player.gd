extends Node2D

## Player: movement, auto attack, gems, equipment, temporary run buffs.
## Permanent character data (level, gear, currency, passives, gems) lives in Save.

signal died
signal level_up

const PROJECTILE_SCRIPT := preload("res://scripts/Projectile.gd")
const JOYSTICK_SCRIPT := preload("res://scripts/Joystick.gd")
const GEMS := preload("res://scripts/Gems.gd")
const ITEMS := preload("res://scripts/Items.gd")
const SAVE := preload("res://scripts/Save.gd")

@export var move_speed := 320.0
@export var max_hp := 100.0
@export var attack_interval := 0.40
@export var base_damage := 26.0
@export var shots := 1
@export var chain_count := 2

var hp := 100.0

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
var damage_reduction := 0.0
var hp_regen := 0.0
var kill_leech := 0.0
var buffs: Dictionary = {}
var fire_infuse := false

var active_skill := GEMS.START_SKILL
var supports: Array = []
var support_levels: Dictionary = {}
var max_supports := GEMS.MAX_SUPPORTS
var gem_level := 1
var gem_xp := 0

var equipment: Dictionary = {}
var stash: Array = []
var currency: Dictionary = {}
var equip_bonus: Dictionary = {}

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
	for id in passives.keys():
		apply_passive(str(id))

	active_skill = GEMS.START_SKILL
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
	gem_level = maxi(1, int(d.get("gem_level", 1)))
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

	attack_timer -= delta
	if attack_timer <= 0.0:
		attack_timer = _effective_interval()
		_fire()

func _physics_process(delta: float) -> void:
	if game != null and (game.is_over or game.is_paused):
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

	position += dir * eff_move() * delta
	position.x = clampf(position.x, -arena_half.x, arena_half.x)
	position.y = clampf(position.y, -arena_half.y, arena_half.y)

# ---------------------------------------------------------------- derived stats

func total_hp() -> float:
	return max_hp + float(equip_bonus.get("life_add", 0.0))

func eff_move() -> float:
	return move_speed * (1.0 + float(equip_bonus.get("move_pct", 0.0)) / 100.0)

func eff_pickup() -> float:
	return pickup_range + float(equip_bonus.get("pickup_add", 0.0))

func eff_gold() -> float:
	return gold_mult * (1.0 + float(equip_bonus.get("gold_pct", 0.0)) / 100.0)

func eff_regen() -> float:
	return hp_regen + float(equip_bonus.get("regen_add", 0.0))

func eff_crit() -> float:
	return minf(crit_chance + float(equip_bonus.get("crit_add", 0.0)) / 100.0, 0.85)

func eff_critmult() -> float:
	return crit_mult + float(equip_bonus.get("critmult_add", 0.0)) / 100.0

func eff_damage_mult() -> float:
	return 1.0 + float(equip_bonus.get("damage_pct", 0.0)) / 100.0

func eff_dr() -> float:
	var dr: float = damage_reduction
	dr += float(equip_bonus.get("armour_add", 0.0)) / 100.0
	dr += float(equip_bonus.get("res_add", 0.0)) / 300.0
	return clampf(dr, 0.0, 0.75)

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
func link_support(id: String) -> Dictionary:
	if not GEMS.SUPPORT.has(id):
		return {"ok": false, "msg": "未知辅助"}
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
	var sk: Dictionary = GEMS.ACTIVE[active_skill]
	return str(sk["element"])

func _elements() -> Array:
	var list: Array = [_element()]
	for s in supports:
		if str(s).ends_with("_infuse"):
			var el: String = str(s).replace("_infuse", "")
			if not list.has(el):
				list.append(el)
	if fire_infuse and not list.has("fire"):
		list.append("fire")
	return list

func _effective_interval() -> float:
	var cast_mult: float = 1.0 + float(equip_bonus.get("cast_pct", 0.0)) / 100.0
	var v: float = fire_interval / cast_mult
	v *= 1.0 - 0.14 * float(support_lv("faster"))
	return maxf(0.08, v)

func _effective_chain() -> int:
	return mini(chain_count + support_lv("chain"), 12)

func _range_mult() -> float:
	return 1.0 + 0.30 * float(support_lv("wide"))

func _proj_color() -> Color:
	var el := _element()
	var sup_el := ""
	for s in supports:
		var sid := str(s)
		if sid.ends_with("_infuse"):
			sup_el = sid.replace("_infuse", "")
			break
	if sup_el != "":
		el = sup_el
	return GEMS.element_color(el)

func _fire() -> void:
	var enemies := get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		return

	var nearest := _nearest_enemy(enemies, global_position)
	if nearest == null:
		return

	facing = (nearest.global_position - global_position).normalized()
	queue_redraw()

	var sk: Dictionary = GEMS.ACTIVE.get(active_skill, GEMS.ACTIVE["bolt"])
	var dmg: float = damage * float(sk["dmg"]) * eff_damage_mult()
	dmg *= 1.0 + 0.08 * float(gem_level - 1)

	var multi := support_lv("multi")
	var barrage := support_lv("barrage")
	var huge := support_lv("huge")
	var split := support_lv("split")
	var homing_lv := support_lv("homing")
	var crit_sup := support_lv("crit")

	var shot_count := mini(1 + multi + (4 if barrage > 0 else 0) + maxi(0, shots - 1), 12)
	var spread_step := 0.0
	if shot_count > 1:
		spread_step = deg_to_rad(15.0 if barrage > 0 else 10.0)
	if barrage > 0:
		dmg *= 1.0 - 0.07 * float(barrage)
	dmg *= 1.0 + 0.15 * float(huge)
	dmg *= 1.0 + 0.05 * float(maxi(0, supports.size() - 1))

	var elems := _elements()
	var proj_speed: float = 1020.0 * float(sk["speed"]) * (1.0 - 0.12 * float(huge))
	var chains := _effective_chain()
	var base_angle := facing.angle()
	var col := _proj_color()

	for i in range(shot_count):
		var offset := 0.0
		if shot_count > 1:
			offset = spread_step * (float(i) - float(shot_count - 1) * 0.5)
		var proj = PROJECTILE_SCRIPT.new()
		proj.damage = dmg
		proj.chain_left = chains
		proj.crit_chance = minf(0.95, eff_crit() + 0.07 * float(crit_sup))
		proj.crit_mult = eff_critmult()
		proj.speed = proj_speed
		proj.elements = elems
		proj.hit_radius = 24.0 * _range_mult() * (1.0 + 0.55 * float(huge))
		proj.chain_radius = 330.0 * _range_mult()
		proj.radius_scale = 1.0 + 0.55 * float(huge)
		proj.turn_rate = 0.12 + 0.22 * float(homing_lv)
		proj.split_left = 2 * split
		proj.tint = col
		proj.dir = Vector2.RIGHT.rotated(base_angle + offset)
		proj.target = nearest
		proj.game = game
		proj.position = global_position
		get_parent().add_child(proj)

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

# ---------------------------------------------------------------- passives (permanent)

func apply_passive(id: String) -> void:
	match id:
		"t_dmg":
			damage *= 1.08
		"t_cast":
			fire_interval = maxf(0.08, fire_interval * 0.94)
		"t_crit":
			crit_chance = minf(crit_chance + 0.07, 0.80)
		"t_chain":
			chain_count = mini(chain_count + 1, 10)
		"t_critdmg":
			crit_mult += 0.30
		"t_key":
			damage *= 1.35
			crit_chance = minf(crit_chance + 0.10, 0.85)
		"r_move":
			move_speed = minf(move_speed * 1.06, 620.0)
		"r_pickup":
			pickup_range = minf(pickup_range + 30.0, 820.0)
		"r_cast":
			fire_interval = maxf(0.08, fire_interval * 0.94)
		"r_proj":
			shots = mini(shots + 1, 6)
		"r_evade":
			damage_reduction = minf(damage_reduction + 0.06, 0.65)
		"r_key":
			move_speed = minf(move_speed * 1.20, 700.0)
			fire_interval = maxf(0.08, fire_interval * 0.85)
		"g_hp":
			max_hp += 20.0
			hp = minf(total_hp(), hp + 20.0)
		"g_armor":
			damage_reduction = minf(damage_reduction + 0.06, 0.65)
		"g_regen":
			hp_regen += 1.0
		"g_leech":
			kill_leech += 1.0
		"g_key":
			max_hp += 80.0
			hp = minf(total_hp(), hp + 80.0)
			damage_reduction = minf(damage_reduction + 0.15, 0.65)
	queue_redraw()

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

## Only temporary run level grows here; permanent level is earned at settlement.
func add_run_xp(amount: int) -> void:
	run_xp += amount
	while run_xp >= run_xp_next:
		run_xp -= run_xp_next
		run_xp_next = int(round(run_xp_next * 1.36)) + 4
		run_level += 1
		if game != null:
			game.spawn_popup("局内 %d 级" % run_level, global_position + Vector2(0, -34), Color(0.6, 1.0, 0.72), 26)
		level_up.emit()

func add_xp(amount: int) -> void:
	add_run_xp(amount)

func _unhandled_input(event: InputEvent) -> void:
	if game != null and (game.is_over or game.is_paused):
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
