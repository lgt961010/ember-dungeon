
extends Node2D

## Main: one run inside a map. Temporary run level, permanent character from Save.

const PLAYER_SCRIPT := preload("res://scripts/Player.gd")
const ENEMY_SCRIPT := preload("res://scripts/Enemy.gd")
const BOLT_SCRIPT := preload("res://scripts/Bolt.gd")
const POPUP_SCRIPT := preload("res://scripts/Popup.gd")
const DROP_SCRIPT := preload("res://scripts/Drop.gd")
const GRID_SCRIPT := preload("res://scripts/Grid.gd")
const UI := preload("res://scripts/Ui.gd")
const ITEMS := preload("res://scripts/Items.gd")
const GEMS := preload("res://scripts/Gems.gd")
const BAG_SCRIPT := preload("res://scripts/BagPanel.gd")
const CUR_SCRIPT := preload("res://scripts/CurrencyPanel.gd")
const CARDS_SCRIPT := preload("res://scripts/CardPick.gd")
const SAVE := preload("res://scripts/Save.gd")

const ARENA_HALF := Vector2(1500.0, 850.0)
const VIEW := Vector2(1280.0, 720.0)
const BOSS_INTERVAL := 45.0
const BOSS_START := 40.0

const BTN_BAG := Rect2(1112, 10, 156, 42)
const BTN_CUR := Rect2(1112, 58, 156, 42)
const BTN_MAP := Rect2(1112, 106, 156, 42)
const BTN_HOME := Rect2(1112, 154, 156, 42)

const MAP_MODS := [
	{"name": "怪物生命", "kind": "hp", "min": 20.0, "max": 45.0},
	{"name": "怪物伤害", "kind": "dmg", "min": 15.0, "max": 35.0},
	{"name": "怪物数量", "kind": "count", "min": 25.0, "max": 55.0},
	{"name": "掉落数量", "kind": "loot", "min": 30.0, "max": 70.0},
	{"name": "物品稀有度", "kind": "rarity", "min": 40.0, "max": 90.0},
	{"name": "怪物速度", "kind": "speed", "min": 10.0, "max": 22.0},
]

@export var spawn_interval := 0.38
@export var max_enemies := 110
@export var spawn_radius := 790.0

var kills := 0
var score := 0
var coins := 0
var run_time := 0.0
var spawn_timer := 0.0
var is_over := false
var is_paused := false
var settled := false

var player = null
var boss = null
var boss_tier := 0
var next_boss_time := BOSS_START

var map_tier := 1
var maps_ready := 1
var map_lines: Array = []
var enemy_hp_mult := 1.0
var enemy_dmg_mult := 1.0
var enemy_speed_mult := 1.0
var loot_mult := 1.0
var rarity_mult := 1.0
var spawn_mult := 1.0

var save_data: Dictionary = {}
var char_level := 1

var hud: CanvasLayer = null
var hud_root: Control = null
var stat_label: Label = null
var level_label: Label = null
var map_label: Label = null
var skill_label: Label = null
var hp_fill: ColorRect = null
var xp_fill: ColorRect = null
var boss_name: Label = null
var boss_back: ColorRect = null
var boss_fill: ColorRect = null
var tip_label: Label = null
var over_label: Label = null
var over_back: ColorRect = null
var over_hint: Label = null
var bag_btn: Label = null
var btn_parts: Array = []
var cur_btn: Label = null
var map_btn: Label = null
var home_btn: Label = null

var bag_layer: CanvasLayer = null
var bag = null
var cur_layer: CanvasLayer = null
var cur = null
var cards_layer: CanvasLayer = null
var cards = null

var pending_levels := 0
var gain_xp := 0

func _ready() -> void:
	randomize()
	save_data = SAVE.load_data()
	char_level = maxi(1, int(save_data.get("char_level", 1)))
	map_tier = maxi(1, int(save_data.get("start_tier", 1)))
	maps_ready = maxi(0, int(save_data.get("maps_ready", 2)))
	_build_grid()
	_build_hud()
	_build_panels()
	_spawn_player()
	_apply_map_scaling()
	_update_hud()

func _build_grid() -> void:
	var grid := Node2D.new()
	grid.name = "Grid"
	grid.set_script(GRID_SCRIPT)
	grid.z_index = -10
	add_child(grid)

# ---------------------------------------------------------------- HUD

func _make_button(rect: Rect2, text: String, color: Color) -> Label:
	var back := ColorRect.new()
	back.position = rect.position
	back.size = rect.size
	back.color = Color(0.08, 0.13, 0.22, 0.92)
	hud_root.add_child(back)

	var edge := ColorRect.new()
	edge.position = rect.position
	edge.size = Vector2(rect.size.x, 2)
	edge.color = color
	hud_root.add_child(edge)

	btn_parts.append(back)
	btn_parts.append(edge)

	var lb := UI.label(text, 19, UI.C_TEXT)
	lb.position = Vector2(rect.position.x, rect.position.y + 11)
	lb.size = Vector2(rect.size.x, 26)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_root.add_child(lb)
	return lb

func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.name = "HUD"
	hud.layer = 1
	add_child(hud)

	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.theme = UI.make_theme()
	hud.add_child(hud_root)

	stat_label = UI.label("", 24, UI.C_TEXT)
	stat_label.position = Vector2(28, 12)
	stat_label.size = Vector2(900, 30)
	hud_root.add_child(stat_label)

	var hp_back := ColorRect.new()
	hp_back.position = Vector2(28, 48)
	hp_back.size = Vector2(430, 18)
	hp_back.color = Color(0.10, 0.12, 0.18, 0.9)
	hud_root.add_child(hp_back)

	hp_fill = ColorRect.new()
	hp_fill.position = Vector2(31, 51)
	hp_fill.size = Vector2(424, 12)
	hp_fill.color = Color(0.95, 0.33, 0.42)
	hud_root.add_child(hp_fill)

	var xp_back := ColorRect.new()
	xp_back.position = Vector2(28, 72)
	xp_back.size = Vector2(430, 8)
	xp_back.color = Color(0.10, 0.12, 0.18, 0.9)
	hud_root.add_child(xp_back)

	xp_fill = ColorRect.new()
	xp_fill.position = Vector2(30, 74)
	xp_fill.size = Vector2(0, 4)
	xp_fill.color = Color(0.35, 0.78, 1.0)
	hud_root.add_child(xp_fill)

	level_label = UI.label("", 16, UI.C_DIM)
	level_label.position = Vector2(470, 46)
	level_label.size = Vector2(430, 26)
	hud_root.add_child(level_label)

	map_label = UI.label("", 16, UI.C_DIM)
	map_label.position = Vector2(28, 90)
	map_label.size = Vector2(1050, 24)
	hud_root.add_child(map_label)

	boss_name = UI.label("", 21, UI.C_GOLD)
	boss_name.position = Vector2(280, 118)
	boss_name.size = Vector2(720, 24)
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name.visible = false
	hud_root.add_child(boss_name)

	boss_back = ColorRect.new()
	boss_back.position = Vector2(280, 146)
	boss_back.size = Vector2(720, 16)
	boss_back.color = Color(0.09, 0.06, 0.10, 0.92)
	boss_back.visible = false
	hud_root.add_child(boss_back)

	boss_fill = ColorRect.new()
	boss_fill.position = Vector2(283, 149)
	boss_fill.size = Vector2(714, 10)
	boss_fill.color = Color(1.0, 0.52, 0.22)
	boss_fill.visible = false
	hud_root.add_child(boss_fill)

	btn_parts = []
	bag_btn = _make_button(BTN_BAG, "背包", Color(0.55, 0.9, 1.0))
	cur_btn = _make_button(BTN_CUR, "通货", UI.C_GOLD)
	map_btn = _make_button(BTN_MAP, "开启地图 1", Color(0.85, 0.45, 0.95))
	home_btn = _make_button(BTN_HOME, "结算退出", Color(0.55, 0.85, 1.0))

	skill_label = UI.label("", 17, UI.C_TEXT)
	skill_label.position = Vector2(28, 660)
	skill_label.size = Vector2(940, 24)
	hud_root.add_child(skill_label)

	tip_label = UI.label("左侧拖动移动　·　自动攻击　·　升级三选一　·　背包与通货在右上", 16, UI.C_DIM)
	tip_label.position = Vector2(0, 688)
	tip_label.size = Vector2(VIEW.x, 24)
	tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_root.add_child(tip_label)

	over_back = ColorRect.new()
	over_back.position = Vector2(0, 150)
	over_back.size = Vector2(VIEW.x, 300)
	over_back.color = Color(0.02, 0.03, 0.06, 0.86)
	over_back.visible = false
	hud_root.add_child(over_back)

	over_label = UI.label("游戏结束", 64, UI.C_RED)
	over_label.position = Vector2(0, 170)
	over_label.size = Vector2(VIEW.x, 90)
	over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_label.visible = false
	hud_root.add_child(over_label)

	over_hint = UI.label("", 24, UI.C_TEXT)
	over_hint.position = Vector2(0, 280)
	over_hint.size = Vector2(VIEW.x, 200)
	over_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_hint.visible = false
	hud_root.add_child(over_hint)

	_make_click_through(hud_root)

func _show_buttons(v: bool) -> void:
	for n in btn_parts:
		if is_instance_valid(n):
			n.visible = v
	bag_btn.visible = v
	cur_btn.visible = v
	map_btn.visible = v
	home_btn.visible = v

func _make_click_through(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_make_click_through(child)

func _build_panels() -> void:
	bag_layer = CanvasLayer.new()
	bag_layer.layer = 6
	bag_layer.visible = false
	add_child(bag_layer)
	bag = BAG_SCRIPT.new()
	bag.game = self
	bag_layer.add_child(bag)

	cur_layer = CanvasLayer.new()
	cur_layer.layer = 6
	cur_layer.visible = false
	add_child(cur_layer)
	cur = CUR_SCRIPT.new()
	cur.game = self
	cur_layer.add_child(cur)

	cards_layer = CanvasLayer.new()
	cards_layer.layer = 7
	cards_layer.visible = false
	add_child(cards_layer)
	cards = CARDS_SCRIPT.new()
	cards.game = self
	cards_layer.add_child(cards)

func open_bag() -> void:
	if player == null:
		return
	bag.player = player
	bag_layer.visible = true
	hud.visible = false
	is_paused = true
	bag.refresh()

func open_currency() -> void:
	if player == null:
		return
	cur.player = player
	cur_layer.visible = true
	hud.visible = false
	is_paused = true
	cur.refresh()

func close_panel() -> void:
	bag_layer.visible = false
	cur_layer.visible = false
	hud.visible = true
	is_paused = false
	flush_save()

## Persist gear / currency / supports without touching run XP or permanent XP,
## so crafting done in a run is never lost if the app is closed.
func flush_save() -> void:
	if player == null or not is_instance_valid(player):
		return
	var d: Dictionary = SAVE.load_data()
	d["equipment"] = player.equipment
	d["stash"] = player.stash
	d["currency"] = player.currency
	d["supports"] = player.supports
	d["support_levels"] = player.support_levels
	d["maps_ready"] = maps_ready
	d["active_skill"] = GEMS.START_SKILL
	SAVE.write_data(d)

func open_cards() -> void:
	cards.open_for(player)
	cards_layer.visible = true
	hud.visible = false
	is_paused = true

func close_cards(_name: String = "") -> void:
	pending_levels = maxi(0, pending_levels - 1)
	if pending_levels > 0:
		open_cards()
		return
	cards_layer.visible = false
	hud.visible = true
	is_paused = false
	_update_hud()

func _spawn_player() -> void:
	player = PLAYER_SCRIPT.new()
	player.name = "Player"
	player.game = self
	player.arena_half = ARENA_HALF
	add_child(player)
	player.died.connect(_on_player_died)
	player.level_up.connect(_on_level_up)
	char_level = player.char_level

func _on_level_up() -> void:
	pending_levels += 1
	if cards_layer.visible:
		return
	open_cards()

# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	if is_over:
		return

	if not is_paused:
		run_time += delta
		spawn_timer -= delta
		if spawn_timer <= 0.0:
			spawn_timer = max(0.10, (spawn_interval - run_time * 0.009) / spawn_mult)
			_try_spawn()

		if run_time >= next_boss_time and boss == null:
			_spawn_boss()
			next_boss_time = run_time + BOSS_INTERVAL

	_update_hud()

func _try_spawn() -> void:
	var living := get_tree().get_nodes_in_group("enemies")
	if living.size() >= max_enemies:
		return

	var enemy := ENEMY_SCRIPT.new()
	enemy.game = self
	var angle := randf() * TAU
	var dist := spawn_radius + randf() * 120.0
	enemy.position = player.position + Vector2(cos(angle), sin(angle)) * dist

	var elite_chance := clampf(0.05 + run_time * 0.0028, 0.0, 0.30)
	enemy.is_elite = randf() < elite_chance
	enemy.speed = randf_range(76.0, 112.0) + minf(run_time * 0.8, 60.0)
	add_child(enemy)

func _spawn_boss() -> void:
	boss_tier += 1
	var e := ENEMY_SCRIPT.new()
	e.game = self
	e.is_boss = true
	e.boss_tier = boss_tier
	var angle := randf() * TAU
	e.position = player.position + Vector2(cos(angle), sin(angle)) * (spawn_radius * 0.9)
	add_child(e)
	boss = e
	spawn_popup("首领来袭！", e.position + Vector2(0, -60), UI.C_GOLD, 34)

func on_boss_died(pos: Vector2, tier: int) -> void:
	boss = null
	_make_equip_drop(pos + Vector2(0, 10), 2)
	for i in range(2):
		_make_equip_drop(pos + Vector2(randf_range(-70, 70), randf_range(-60, 60)), -1)
	for i in range(10):
		_make_coin_drop(pos + Vector2(randf_range(-120, 120), randf_range(-90, 90)), 2 + tier)
	_make_currency_drop(pos + Vector2(-40, -30), true)
	_make_currency_drop(pos + Vector2(40, -30), false)
	_make_gem_drop(pos + Vector2(0, -50))
	maps_ready += 1
	spawn_popup("首领已击杀   地图 +1", pos + Vector2(0, -80), UI.C_GOLD, 30)

# ---------------------------------------------------------------- maps

func _apply_map_scaling() -> void:
	var step := float(map_tier - 1)
	enemy_hp_mult = 1.0 + 0.22 * step
	enemy_dmg_mult = 1.0 + 0.13 * step
	enemy_speed_mult = 1.0 + 0.04 * step
	loot_mult = 1.0 + 0.10 * step
	rarity_mult = 1.0 + 0.12 * step
	spawn_mult = 1.0 + 0.06 * step

	for mod in map_lines:
		var kind := str(mod["kind"])
		var value: float = float(mod["value"]) / 100.0
		if kind == "hp":
			enemy_hp_mult *= 1.0 + value
		elif kind == "dmg":
			enemy_dmg_mult *= 1.0 + value
		elif kind == "count":
			spawn_mult *= 1.0 + value
		elif kind == "loot":
			loot_mult *= 1.0 + value
		elif kind == "rarity":
			rarity_mult *= 1.0 + value
		elif kind == "speed":
			enemy_speed_mult *= 1.0 + value

func open_next_map() -> void:
	if maps_ready <= 0:
		spawn_popup("没有地图了，击杀首领掉落", player.position + Vector2(0, -60), Color(1.0, 0.6, 0.4), 24)
		return
	maps_ready -= 1
	map_tier += 1
	map_lines = []
	var pool: Array = MAP_MODS.duplicate()
	pool.shuffle()
	for i in range(2):
		var mod: Dictionary = pool[i]
		var value: float = randf_range(float(mod["min"]), float(mod["max"]))
		map_lines.append({"name": str(mod["name"]), "kind": str(mod["kind"]), "value": value})

	_apply_map_scaling()

	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.queue_free()
	boss = null
	next_boss_time = run_time + 6.0
	player.reset_run_progress()
	pending_levels = 0

	spawn_popup("进入地图 T%d　局内等级重置" % map_tier, player.position + Vector2(0, -70), Color(0.85, 0.6, 1.0), 30)
	_update_hud()
	flush_save()

# ---------------------------------------------------------------- drops

func _make_coin_drop(pos: Vector2, value: int) -> void:
	var d := DROP_SCRIPT.new()
	d.game = self
	d.kind = "coin"
	d.value = value
	d.position = pos
	add_child(d)

func _drop_loot(pos: Vector2, elite: bool = false) -> void:
	var equip_chance: float = 0.08 if not elite else 0.45
	equip_chance *= loot_mult
	if randf() < equip_chance:
		_make_equip_drop(pos, -1)

	var cur_chance: float = 0.14 if not elite else 0.70
	if randf() < cur_chance:
		_make_currency_drop(pos + Vector2(randf_range(-20, 20), randf_range(-20, 20)), false)

	var gem_chance: float = 0.02 if not elite else 0.16
	if randf() < gem_chance:
		_make_gem_drop(pos + Vector2(randf_range(-24, 24), randf_range(-24, 24)))

	if randf() < 0.75 * loot_mult:
		_make_coin_drop(pos + Vector2(randf_range(-26, 26), randf_range(-26, 26)), 1)

func _make_equip_drop(pos: Vector2, forced_rarity: int) -> void:
	var rarity := forced_rarity
	if rarity < 0:
		var r := randf()
		var magic_cut := 0.38 * rarity_mult
		var rare_cut := 0.08 * rarity_mult
		if r < rare_cut:
			rarity = 2
		elif r < rare_cut + magic_cut:
			rarity = 1
		else:
			rarity = 0
	var slot := str(ITEMS.SLOTS[randi() % ITEMS.SLOTS.size()])
	var ilvl := 8 + map_tier * 6 + int(run_time / 30.0)
	var item: Dictionary = ITEMS.make_item(slot, rarity, ilvl)

	var d := DROP_SCRIPT.new()
	d.game = self
	d.kind = "equip"
	d.item = item
	d.item_name = ITEMS.item_name(item)
	d.rarity = rarity
	d.tint = ITEMS.RARITY_COLORS[rarity]
	d.position = pos
	add_child(d)

func _make_currency_drop(pos: Vector2, good: bool) -> void:
	var cid := ""
	if good:
		var good_pool := ["chaos", "chaos", "exalt", "divine", "regal", "alchemy"]
		cid = str(good_pool[randi() % good_pool.size()])
	else:
		var pool := ["transmute", "transmute", "augment", "augment", "alteration", "alteration", "alchemy", "regal", "quality", "chance", "annul", "scour"]
		cid = str(pool[randi() % pool.size()])

	var d := DROP_SCRIPT.new()
	d.game = self
	d.kind = "currency"
	d.currency_id = cid
	d.tint = ITEMS.CURRENCY[cid]["color"]
	d.position = pos
	add_child(d)

func _make_gem_drop(pos: Vector2) -> void:
	var gem_id := GEMS.random_support()

	var d := DROP_SCRIPT.new()
	d.game = self
	d.kind = "gem"
	d.gem_type = "support"
	d.gem_id = gem_id
	d.tint = GEMS.support_color(gem_id)
	d.position = pos
	add_child(d)

func add_coin(amount: int) -> void:
	coins += amount

# ---------------------------------------------------------------- hud refresh

func _update_hud() -> void:
	if stat_label == null or player == null:
		return
	if is_over:
		return
	stat_label.text = "永久 Lv %d　·　局内 Lv %d　·　击杀 %d　·　金币 %d" % [char_level, player.run_level, kills, coins]

	var total: float = player.total_hp()
	var hp_ratio := clampf(player.hp / maxf(1.0, total), 0.0, 1.0)
	hp_fill.size.x = 424.0 * hp_ratio
	var xp_ratio := clampf(float(player.run_xp) / float(maxi(1, player.run_xp_next)), 0.0, 1.0)
	xp_fill.size.x = 424.0 * xp_ratio
	level_label.text = "生命 %d / %d　　本局经验 %d / %d" % [int(round(player.hp)), int(round(total)), player.run_xp, player.run_xp_next]

	var mods := ""
	for mod in map_lines:
		if mods != "":
			mods += " · "
		mods += "%s +%d%%" % [str(mod["name"]), int(round(float(mod["value"])))]
	map_label.text = "地图 T%d　怪物生命 +%d%%　掉落 +%d%%" % [map_tier, int(round((enemy_hp_mult - 1.0) * 100.0)), int(round((loot_mult - 1.0) * 100.0))] + ("　|　" + mods if mods != "" else "")

	var support_text := "无"
	if not player.supports.is_empty():
		var names: Array = []
		for s in player.supports:
			names.append("%s%d" % [GEMS.support_name(str(s)), int(player.support_lv(str(s)))])
		support_text = "·".join(names)
	var need: int = 24 + int(player.gem_level) * 12
	skill_label.text = "技能 %s Lv%d (%d/%d)　｜　辅助 %s　｜　增益 %d 层　｜　装备 %d/4" % [
		GEMS.active_name(player.active_skill), player.gem_level, player.gem_xp, need,
		support_text, _buff_stacks(), player.equipment.size()]

	if map_btn != null:
		map_btn.text = "开启地图 %d" % maps_ready

	if boss != null and is_instance_valid(boss) and not boss.is_dead:
		boss_name.visible = true
		boss_back.visible = true
		boss_fill.visible = true
		boss_name.text = "第 %d 位首领　深渊领主" % boss_tier
		boss_fill.size.x = 714.0 * clampf(boss.hp / boss.max_hp, 0.0, 1.0)
	else:
		boss_name.visible = false
		boss_back.visible = false
		boss_fill.visible = false

func _buff_stacks() -> int:
	if player == null:
		return 0
	var n := 0
	for k in player.buffs.keys():
		n += int(player.buffs[k])
	return n

func add_kill(score_value: int, coin_value: int) -> void:
	kills += 1
	score += score_value
	coins += coin_value
	_update_hud()

func spawn_bolt(from_pos: Vector2, to_pos: Vector2) -> void:
	var bolt := BOLT_SCRIPT.new()
	bolt.points = PackedVector2Array([from_pos, to_pos])
	add_child(bolt)

func spawn_popup(text: String, pos: Vector2, tint: Color, size: int = 24) -> void:
	var popup := POPUP_SCRIPT.new()
	popup.text = text
	popup.tint = tint
	popup.font_size = size
	popup.position = pos + Vector2(randf_range(-10.0, 10.0), randf_range(-6.0, 6.0))
	add_child(popup)

# ---------------------------------------------------------------- settle

func _char_xp_gain() -> int:
	return kills * 2 + map_tier * 12 + int(score / 20.0) + int(run_time / 8.0)

func settle() -> int:
	if settled:
		return gain_xp
	settled = true
	var d := SAVE.load_data()
	gain_xp = _char_xp_gain()

	d["gold"] = int(d.get("gold", 0)) + coins
	d["kills"] = int(d.get("kills", 0)) + kills
	d["runs"] = int(d.get("runs", 0)) + 1
	d["best_tier"] = maxi(int(d.get("best_tier", 1)), map_tier)
	d["maps_ready"] = maps_ready

	if player != null and is_instance_valid(player):
		d["equipment"] = player.equipment
		d["stash"] = player.stash
		d["currency"] = player.currency
		d["passives"] = player.passives
		d["talent_points"] = player.passive_points
		d["active_skill"] = GEMS.START_SKILL
		d["supports"] = player.supports
		d["support_levels"] = player.support_levels
		d["gem_level"] = player.gem_level

	var result: Dictionary = SAVE.level_up_loop(
		int(d.get("char_xp", 0)) + gain_xp,
		int(d.get("char_level", 1)),
		int(d.get("talent_points", 0))
	)
	d["char_xp"] = int(result["xp"])
	d["char_xp_next"] = int(result["xp_next"])
	d["talent_points"] = int(result["points"])

	d["char_level"] = int(result["level"])
	char_level = int(result["level"])
	SAVE.write_data(d)
	return gain_xp

func _go_home() -> void:
	get_tree().change_scene_to_file("res://Home.tscn")

func _finish_run(show_overlay: bool) -> void:
	if is_over:
		return
	is_over = true
	is_paused = true
	bag_layer.visible = false
	cur_layer.visible = false
	cards_layer.visible = false
	hud.visible = true
	var gained := settle()

	if show_overlay:
		over_back.visible = true
		over_label.text = "本局结束"
		over_label.visible = true
		over_hint.text = "击杀 %d　分数 %d　金币 %d　局内等级 %d　地图 T%d\n永久经验 +%d　永久等级 Lv %d\n\n点击屏幕返回主页" % [
			kills, score, coins, player.run_level, map_tier, gained, char_level]
		over_hint.visible = true
		tip_label.visible = false
		_show_buttons(false)
		skill_label.visible = false
		boss_name.visible = false
		boss_back.visible = false
		boss_fill.visible = false
		_update_hud()
	else:
		_go_home()

func _on_player_died() -> void:
	_finish_run(true)

# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	var pos := Vector2.ZERO
	var pressed := false
	if event is InputEventScreenTouch:
		pos = event.position
		pressed = event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
		pressed = event.pressed

	if not pressed:
		return

	if is_over:
		_go_home()
		return

	if is_paused:
		return

	if BTN_BAG.has_point(pos):
		open_bag()
		return
	if BTN_CUR.has_point(pos):
		open_currency()
		return
	if BTN_MAP.has_point(pos):
		open_next_map()
		return
	if BTN_HOME.has_point(pos):
		_finish_run(false)
		return
