extends Node2D

## Main: one run inside a map. Temporary run level, permanent character from Save.

const PLAYER_SCRIPT := preload("res://scripts/Player.gd")
const ENEMY_SCRIPT := preload("res://scripts/Enemy.gd")
const ATLAS := preload("res://scripts/AtlasTree.gd")
const CARDS := preload("res://scripts/Cards.gd")
const PANTHEON := preload("res://scripts/Pantheon.gd")
const ASCEND := preload("res://scripts/Ascend.gd")
const BOLT_SCRIPT := preload("res://scripts/Bolt.gd")
const POPUP_SCRIPT := preload("res://scripts/Popup.gd")
const DROP_SCRIPT := preload("res://scripts/Drop.gd")
const HAZARD_SCRIPT := preload("res://scripts/Hazard.gd")
const GRID_SCRIPT := preload("res://scripts/Grid.gd")
const MAPS := preload("res://scripts/Maps.gd")
const UI := preload("res://scripts/Ui.gd")
const ITEMS := preload("res://scripts/Items.gd")
const GEMS := preload("res://scripts/Gems.gd")
const BAG_SCRIPT := preload("res://scripts/BagPanel.gd")
const CUR_SCRIPT := preload("res://scripts/CurrencyPanel.gd")
const CLEAR_SCRIPT := preload("res://scripts/ClearPanel.gd")
const BREACH_SCRIPT := preload("res://scripts/Breach.gd")
const HUDSKIN_SCRIPT := preload("res://scripts/HudSkin.gd")
const ABYSS_SCRIPT := preload("res://scripts/Abyss.gd")
const MIRROR_SCRIPT := preload("res://scripts/DeliriumMirror.gd")
const FOG_SCRIPT := preload("res://scripts/DeliriumFog.gd")
const SAVE := preload("res://scripts/Save.gd")

const ARENA_HALF := Vector2(1500.0, 850.0)
const VIEW := Vector2(1280.0, 720.0)
## 地图的首领：14 秒后必出第一只，杀掉即算通关；之后每 60 秒再刷一只（继续刷图用）
const BOSS_INTERVAL := 72.0
const BOSS_START := 46.0

const TRIAL := [
	{"name": "第一层 · 潮水", "count": 26, "elite": 0, "boss": 0, "time": 60.0, "hp": 0.75, "loot": 1.10},
	{"name": "第二层 · 双刃", "count": 20, "elite": 4, "boss": 0, "time": 75.0, "hp": 1.00, "loot": 1.35},
	{"name": "第三层 · 试炼者", "count": 12, "elite": 0, "boss": 1, "time": 90.0, "hp": 1.20, "loot": 1.75},
]

const BTN_BAG := Rect2(1112, 10, 156, 42)
const BTN_CUR := Rect2(1112, 58, 156, 42)
const BTN_HOME := Rect2(1112, 106, 156, 42)
const BTN_POT := [
	Rect2(1112, 158, 156, 42),
	Rect2(1112, 206, 156, 42),
	Rect2(1112, 254, 156, 42),
]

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
var atlas_bonus: Dictionary = {}
var boss_tier := 0
var next_boss_time := BOSS_START

var sel_map := "ford"
var map_tier := 1
var map_lines: Array = []
var map_quality := 0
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
var src_label: Label = null
var skill_label: Label = null
var hp_fill: ColorRect = null
var mana_fill: ColorRect = null
var xp_fill: ColorRect = null
var potion_labels: Array = []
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
var home_btn: Label = null

var bag_layer: CanvasLayer = null
var bag = null
var cur_layer: CanvasLayer = null
var cur = null
var clear_layer: CanvasLayer = null
var clear_panel = null

## 本张地图是否已经通关（击杀首领）。只结算一次图鉴点与最高层数。
var map_cleared := false

## 裂隙事件：每张图最多开一次
const BREACH_START := 8.0
const ABYSS_START := 24.0
const DELIRIUM_START := 13.0
const DELIRIUM_LIFE := 30.0
const DELIRIUM_DEPTH_STEP := 7.5
var breach = null
var breach_spawned := false
var breach_done := 0
var abyss = null
var abyss_started := false
var abyss_done := 0
var del_mirror = null
var del_started := false
var del_active := false
var del_time := 0.0
var del_depth := 1
var del_kills := 0
var del_fog = null

var gain_xp := 0

var trial := false
var trial_layer := 1
var trial_time_left := 60.0
var trial_quota := 0
var trial_spawned := 0
var trial_elites := 0
var trial_elites_spawned := 0
var trial_done := false
var trial_won := false
var trial_bonus_bit := ""
var blast_active := false

func _ready() -> void:
	randomize()
	save_data = SAVE.load_data()
	char_level = maxi(1, int(save_data.get("char_level", 1)))
	trial = str(save_data.get("run_mode", "normal")) == "trial"
	if trial:
		var d0: Dictionary = SAVE.load_data()
		d0["run_mode"] = "normal"
		SAVE.write_data(d0)
		save_data = d0
	sel_map = str(save_data.get("selected_map", "ford"))
	if not MAPS.ids().has(sel_map):
		sel_map = "ford"
	map_tier = MAPS.tier_of(sel_map)
	map_lines = []
	if not trial:
		_load_map_mods()
	_build_grid()
	_build_hud()
	_build_panels()
	_spawn_player()
	_apply_map_scaling()
	if trial:
		_setup_trial()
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
	back.color = Color(0.10, 0.16, 0.26, 0.42)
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
	hud_root.z_index = 100
	hud_root.position = Vector2.ZERO
	hud_root.size = Vector2(1280, 720)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.theme = UI.make_theme()
	hud.add_child(hud_root)

	var hskin := HUDSKIN_SCRIPT.new()
	hud_root.add_child(hskin)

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

	var mana_back := ColorRect.new()
	mana_back.position = Vector2(28, 68)
	mana_back.size = Vector2(430, 12)
	mana_back.color = Color(0.08, 0.10, 0.16, 0.9)
	hud_root.add_child(mana_back)

	mana_fill = ColorRect.new()
	mana_fill.position = Vector2(30, 70)
	mana_fill.size = Vector2(426, 8)
	mana_fill.color = Color(0.36, 0.62, 1.0)
	hud_root.add_child(mana_fill)

	var xp_back := ColorRect.new()
	xp_back.position = Vector2(28, 84)
	xp_back.size = Vector2(430, 5)
	xp_back.color = Color(0.10, 0.12, 0.18, 0.9)
	hud_root.add_child(xp_back)

	xp_fill = ColorRect.new()
	xp_fill.position = Vector2(29, 85)
	xp_fill.size = Vector2(0, 3)
	xp_fill.color = Color(0.35, 0.78, 1.0)
	hud_root.add_child(xp_fill)

	level_label = UI.label("", 16, UI.C_DIM)
	level_label.position = Vector2(470, 44)
	level_label.size = Vector2(600, 26)
	hud_root.add_child(level_label)

	map_label = UI.label("", 16, UI.C_DIM)
	map_label.position = Vector2(28, 92)
	map_label.size = Vector2(1050, 24)
	hud_root.add_child(map_label)

	src_label = UI.label("", 15, Color(0.68, 0.80, 0.95))
	src_label.position = Vector2(28, 112)
	src_label.size = Vector2(1050, 22)
	hud_root.add_child(src_label)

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
	home_btn = _make_button(BTN_HOME, "结算退出", Color(0.55, 0.85, 1.0))

	potion_labels = []
	for i in range(3):
		var pcol := Color(0.95, 0.45, 0.5)
		if i == 1:
			pcol = Color(0.45, 0.70, 1.0)
		elif i == 2:
			pcol = Color(1.0, 0.85, 0.45)
		potion_labels.append(_make_button(BTN_POT[i], "药剂", pcol))

	skill_label = UI.label("", 15, UI.C_TEXT)
	skill_label.position = Vector2(28, 660)
	skill_label.size = Vector2(1180, 22)
	hud_root.add_child(skill_label)

	tip_label = UI.label("左侧拖动移动　·　自动攻击　·　右上三瓶药剂　·　技能消耗魔力", 14, UI.C_DIM)
	tip_label.position = Vector2(0, 696)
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
	home_btn.visible = v
	for n in potion_labels:
		if is_instance_valid(n):
			n.visible = v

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

	clear_layer = CanvasLayer.new()
	clear_layer.layer = 8
	clear_layer.visible = false
	add_child(clear_layer)
	clear_panel = CLEAR_SCRIPT.new()
	clear_panel.game = self
	clear_layer.add_child(clear_panel)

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
	d["active_skill"] = str(player.active_skill)
	d["owned_actives"] = player.owned_actives
	d["owned_supports"] = player.owned_supports
	d["auras"] = player.auras
	d["owned_auras"] = player.owned_auras
	d["equipped_curses"] = player.equipped_curses
	d["owned_curses"] = player.owned_curses
	d["equipped_summons"] = player.equipped_summons
	d["owned_summons"] = player.owned_summons
	SAVE.write_data(d)

func _apply_atlas() -> void:
	var d: Dictionary = SAVE.load_data()
	var owned = d.get("atlas", {})
	if typeof(owned) != TYPE_DICTIONARY:
		owned = {}
	atlas_bonus = ATLAS.bonus(owned)

func _spawn_player() -> void:
	player = PLAYER_SCRIPT.new()
	player.name = "Player"
	player.game = self
	player.arena_half = ARENA_HALF
	add_child(player)
	player.died.connect(_on_player_died)
	char_level = player.char_level

# ---------------------------------------------------------------- trial tower

func _setup_trial() -> void:
	trial_layer = 1
	trial_done = false
	trial_won = false
	_begin_trial_layer()

func _begin_trial_layer() -> void:
	var cfg: Dictionary = TRIAL[clampi(trial_layer - 1, 0, TRIAL.size() - 1)]
	trial_quota = int(cfg["count"]) + int(cfg["boss"])
	trial_spawned = 0
	trial_elites = int(cfg["elite"])
	trial_elites_spawned = 0
	trial_time_left = float(cfg["time"])
	blast_active = false
	if player != null:
		player.refill_potions()
	_apply_map_scaling()
	spawn_popup("%s" % str(cfg["name"]), player.position + Vector2(0, -96), UI.C_GOLD, 32)
	if int(cfg["boss"]) > 0:
		_spawn_trial_boss()
	_update_hud()

func _spawn_trial_boss() -> void:
	boss_tier += 1
	var e := ENEMY_SCRIPT.new()
	e.game = self
	e.is_boss = true
	e.boss_tier = 3 + trial_layer
	var angle := randf() * TAU
	e.position = player.position + Vector2(cos(angle), sin(angle)) * 520.0
	add_child(e)
	boss = e
	trial_spawned += 1
	spawn_popup("试炼者登场", e.position + Vector2(0, -60), Color(1.0, 0.55, 0.85), 30)

func _trial_tick(delta: float) -> void:
	if trial_done:
		return
	trial_time_left = maxf(0.0, trial_time_left - delta)
	if trial_time_left <= 0.0:
		trial_done = true
		spawn_popup("时间耗尽　试炼失败", player.position + Vector2(0, -80), Color(1.0, 0.5, 0.5), 32)
		_finish_run(true)
		return
	if trial_spawned < trial_quota:
		return
	var alive := get_tree().get_nodes_in_group("enemies")
	if alive.size() == 0:
		_trial_layer_clear()

func _trial_layer_clear() -> void:
	trial_done = true
	var got := _trial_gain_point()
	var cfg: Dictionary = TRIAL[clampi(trial_layer - 1, 0, TRIAL.size() - 1)]
	spawn_popup("%s 通过%s" % [str(cfg["name"]), "　升华点 +1" if got else "　升华点已满"], player.position + Vector2(0, -80), Color(0.62, 1.0, 0.75), 30)
	if trial_layer >= TRIAL.size():
		trial_won = true
		_save_trial_best(TRIAL.size())
		_finish_run(true)
		return
	_save_trial_best(trial_layer)
	trial_layer += 1
	trial_done = false
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.queue_free()
	boss = null
	_begin_trial_layer()

func _trial_gain_point() -> bool:
	var d: Dictionary = SAVE.load_data()
	if ASCEND.owned_ids(d).size() + int(d.get("ascend_points", 0)) >= ASCEND.MAX_POINTS:
		return false
	d["ascend_points"] = int(d.get("ascend_points", 0)) + 1
	SAVE.write_data(d)
	save_data = d
	if player != null and is_instance_valid(player):
		player.ascend_ids = ASCEND.owned_ids(d)
	return true

func _save_trial_best(layer: int) -> void:
	var d: Dictionary = SAVE.load_data()
	d["trial_best"] = maxi(int(d.get("trial_best", 0)), layer)
	SAVE.write_data(d)

func on_kill_blast(pos: Vector2, base_hp: float) -> void:
	if blast_active:
		return
	blast_active = true
	var dmg: float = maxf(5.0, base_hp * 0.45)
	var tint := Color(1.0, 0.62, 0.30)
	spawn_bolt(pos, pos + Vector2(0, -1))
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.is_dead:
			continue
		if e.global_position.distance_to(pos) <= 150.0:
			e.take_damage(dmg, false, [])
	blast_active = false
	spawn_popup("断裂", pos + Vector2(0, -18), tint, 18)

func ignite_spread(pos: Vector2, dps: float) -> void:
	var power: float = maxf(4.0, dps)
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.is_dead:
			continue
		if e.global_position.distance_to(pos) <= 160.0:
			e.ignite_time = maxf(e.ignite_time, 3.0)
			e.ignite_dps = maxf(e.ignite_dps, power * 0.8)
			e.queue_redraw()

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

		if trial:
			_trial_tick(delta)
		else:
			if not breach_spawned and run_time >= BREACH_START:
				_open_breach()
			if not del_started and run_time >= DELIRIUM_START:
				_spawn_delirium_mirror()
			if not abyss_started and run_time >= ABYSS_START:
				_open_abyss()
			_tick_delirium(delta)
			if run_time >= next_boss_time and boss == null:
				_spawn_boss()
				next_boss_time = run_time + BOSS_INTERVAL

	_update_hud()

func _try_spawn() -> void:
	var living := get_tree().get_nodes_in_group("enemies")
	var cap: int = max_enemies + (30 if del_active else 0)
	if living.size() >= cap:
		return
	if trial and trial_spawned >= trial_quota:
		return

	var enemy := ENEMY_SCRIPT.new()
	enemy.game = self
	var angle := randf() * TAU
	var dist := spawn_radius + randf() * 120.0
	enemy.position = player.position + Vector2(cos(angle), sin(angle)) * dist

	if trial:
		var elite_left := trial_elites - trial_elites_spawned
		var slot_left := trial_quota - trial_spawned
		enemy.is_elite = elite_left > 0 and slot_left <= elite_left + 2
		enemy.speed = randf_range(80.0, 116.0)
		if enemy.is_elite:
			enemy.mods = _roll_mods(1)
			trial_elites_spawned += 1
		trial_spawned += 1
		add_child(enemy)
		return

	var elite_chance := clampf(0.05 + run_time * 0.0028 + float(atlas_bonus.get("elite_add", 0.0)), 0.0, 0.40)
	if del_active:
		elite_chance = clampf(elite_chance + 0.04 * float(del_depth), 0.0, 0.55)
	enemy.is_elite = randf() < elite_chance
	enemy.speed = randf_range(76.0, 112.0) + minf(run_time * 0.8, 60.0)
	if del_active:
		enemy.speed *= 1.0 + 0.05 * float(del_depth)
		enemy.extra_hp_mult = 1.0 + 0.14 * float(del_depth)

	# 盗贼流亡者：开局 45 秒后才可能出现，比普通精英更肉更肥
	if run_time > 45.0 and randf() < 0.022 * float(atlas_bonus.get("rogue_mult", 1.0)):
		enemy.is_elite = true
		enemy.is_rogue = true
		enemy.mods = _roll_mods(2 + (1 if randf() < 0.5 else 0))
		spawn_popup("盗贼流亡者现身", enemy.position + Vector2(0, -40), Color(1.0, 0.72, 0.2), 26)
	elif enemy.is_elite:
		enemy.mods = _roll_mods(1 + (1 if run_time > 150.0 and randf() < 0.35 else 0))

	add_child(enemy)

func _roll_mods(count: int) -> Array:
	var pool: Array = ENEMY_SCRIPT.MOD_IDS.duplicate()
	var out: Array = []
	for i in range(count):
		if pool.is_empty():
			break
		var idx := randi() % pool.size()
		out.append(str(pool[idx]))
		pool.remove_at(idx)
	return out

# ---------------------------------------------------------------- 裂隙

func _open_breach() -> void:
	breach_spawned = true
	if player == null or not is_instance_valid(player):
		return
	var ang := randf() * TAU
	var pos: Vector2 = player.position + Vector2(cos(ang), sin(ang)) * randf_range(260.0, 380.0)
	var b := BREACH_SCRIPT.new()
	b.game = self
	b.position = pos
	add_child(b)
	breach = b
	spawn_popup("裂隙撕开！", pos + Vector2(0, -230), Color(0.85, 0.62, 1.0), 34)

## 裂隙吐出来的怪：从裂隙边缘冒出来，比普通怪稍硬
func spawn_breach_enemy(pos: Vector2) -> void:
	var living := get_tree().get_nodes_in_group("enemies")
	if living.size() >= max_enemies + 20:
		return
	var e := ENEMY_SCRIPT.new()
	e.game = self
	e.position = pos
	e.speed = randf_range(88.0, 124.0)
	e.extra_hp_mult = 1.15
	add_child(e)

## 裂隙范围内的怪被击杀时打点推进
func _maybe_breach_kill(pos: Vector2) -> void:
	if breach == null or not is_instance_valid(breach):
		return
	if breach.global_position.distance_to(pos) > 340.0:
		return
	breach.on_kill()

func on_breach_closed(pos: Vector2, cleared: bool, kills: int) -> void:
	breach = null
	breach_done += 1
	var mult: float = 2.0 if cleared else 1.0
	for i in range(int(round(3.0 * mult))):
		_make_currency_drop(pos + Vector2(randf_range(-90, 90), randf_range(-70, 70)), true)
	for i in range(int(round(2.0 * mult))):
		_make_currency_drop(pos + Vector2(randf_range(-90, 90), randf_range(-70, 70)), false)
	_make_equip_drop(pos + Vector2(0, 40), 2 if cleared else 0)
	for i in range(int(round(6.0 * mult))):
		_make_coin_drop(pos + Vector2(randf_range(-110, 110), randf_range(-80, 80)), 6)
	if cleared and randf() < 0.30:
		_make_unique_drop(pos + Vector2(0, 74))
	if cleared:
		spawn_popup("裂隙稳定 · 掉落翻倍（%d 杀）" % kills, pos + Vector2(0, -120), Color(0.80, 1.0, 0.85), 30)
	else:
		spawn_popup("裂隙闭合（%d 杀）" % kills, pos + Vector2(0, -120), Color(0.85, 0.72, 1.0), 26)

# ---------------------------------------------------------------- 深渊（Abyss）

func _open_abyss() -> void:
	abyss_started = true
	if player == null or not is_instance_valid(player):
		return
	var ang := randf() * TAU
	var pos: Vector2 = player.position + Vector2(cos(ang), sin(ang)) * randf_range(300.0, 420.0)
	var a := ABYSS_SCRIPT.new()
	a.game = self
	a.position = pos
	add_child(a)
	abyss = a
	spawn_popup("地裂了 · 深渊在爬", pos + Vector2(0, -120), Color(0.84, 0.62, 1.0), 28)

func spawn_abyss_enemy(pos: Vector2) -> void:
	var living := get_tree().get_nodes_in_group("enemies")
	if living.size() >= max_enemies + 26:
		return
	var e := ENEMY_SCRIPT.new()
	e.game = self
	e.position = pos
	e.speed = randf_range(84.0, 120.0)
	e.extra_hp_mult = 1.25
	add_child(e)

func on_abyss_opened(pos: Vector2, depth: int) -> void:
	abyss = null
	abyss_done += 1
	var mult: float = 1.0 + 0.35 * float(depth)
	for i in range(int(round(4.0 * mult))):
		_make_currency_drop(pos + Vector2(randf_range(-80, 80), randf_range(-60, 60)), true)
	for i in range(3):
		_make_currency_drop(pos + Vector2(randf_range(-70, 70), randf_range(-50, 50)), false)
	_make_equip_drop(pos + Vector2(0, 30), 2)
	for i in range(int(round(8.0 * mult))):
		_make_coin_drop(pos + Vector2(randf_range(-100, 100), randf_range(-70, 70)), 7)
	if randf() < 0.26:
		_make_unique_drop(pos + Vector2(0, 64))
	spawn_popup("深渊宝箱开启 · %d 段深" % depth, pos + Vector2(0, -110), Color(1.0, 0.90, 0.55), 30)

# ---------------------------------------------------------------- 雾魇（Delirium）

func _spawn_delirium_mirror() -> void:
	del_started = true
	if player == null or not is_instance_valid(player):
		return
	var ang := randf() * TAU
	var pos: Vector2 = player.position + Vector2(cos(ang), sin(ang)) * randf_range(220.0, 320.0)
	var m := MIRROR_SCRIPT.new()
	m.game = self
	m.position = pos
	add_child(m)
	del_mirror = m
	spawn_popup("雾魇之镜浮现", pos + Vector2(0, -100), Color(0.86, 0.78, 1.0), 26)

func start_delirium() -> void:
	if del_active:
		return
	del_mirror = null
	del_active = true
	del_time = 0.0
	del_depth = 1
	del_kills = 0
	if del_fog == null or not is_instance_valid(del_fog):
		var fog := FOG_SCRIPT.new()
		hud_root.add_child(fog)
		hud_root.move_child(fog, 1)
		del_fog = fog
	if del_fog != null:
		del_fog.begin(DELIRIUM_LIFE)
	spawn_popup("雾魇降临 · 越深越肥", player.position + Vector2(0, -80), Color(0.86, 0.74, 1.0), 32)

func _tick_delirium(delta: float) -> void:
	if not del_active:
		return
	del_time += delta
	var want: int = 1 + int(del_time / DELIRIUM_DEPTH_STEP)
	var capped: int = mini(4, want)
	if capped != del_depth:
		del_depth = capped
		if player != null:
			spawn_popup("雾魇加深 · 第 %d 层" % del_depth, player.position + Vector2(0, -92), Color(0.90, 0.72, 1.0), 24)
	if del_fog != null and is_instance_valid(del_fog):
		del_fog.left = maxf(0.0, DELIRIUM_LIFE - del_time)
		del_fog.depth = del_depth
		del_fog.kills = del_kills
		del_fog.tick(delta)
	if del_time >= DELIRIUM_LIFE:
		_end_delirium()

func _maybe_delirium_kill(pos: Vector2) -> void:
	if not del_active:
		return
	if player != null and player.global_position.distance_to(pos) > 760.0:
		return
	del_kills += 1

func _end_delirium() -> void:
	if not del_active:
		return
	del_active = false
	if del_fog != null and is_instance_valid(del_fog):
		del_fog.finish()
	var pos: Vector2 = player.position if player != null else Vector2.ZERO
	var drops: int = clampi(2 + del_kills / 5, 2, 14)
	for i in range(drops):
		_make_currency_drop(pos + Vector2(randf_range(-140, 140), randf_range(-100, 100)), i % 3 == 0)
	if del_kills >= 25:
		_make_equip_drop(pos + Vector2(0, 40), 2)
	if randf() < 0.22 + 0.03 * float(del_kills) / 10.0:
		_make_unique_drop(pos + Vector2(0, 70))
	spawn_popup("雾魇散去 · 雾里杀 %d 只，掉落 %d 份" % [del_kills, drops], pos + Vector2(0, -110), Color(0.90, 0.95, 1.0), 28)

func _spawn_split(pos: Vector2, hp: float, count: int) -> void:
	for i in range(count):
		var e := ENEMY_SCRIPT.new()
		e.game = self
		e.is_elite = false
		e.speed = randf_range(92.0, 120.0)
		var ang := randf() * TAU
		e.position = pos + Vector2(cos(ang), sin(ang)) * randf_range(16.0, 34.0)
		add_child(e)
		e.max_hp = maxf(12.0, hp)
		e.hp = e.max_hp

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

## 首领半血进入二阶段：加速、变红、召唤小怪并在脚下留腐蚀地面
func boss_phase_two(target) -> void:
	if target == null or not is_instance_valid(target):
		return
	spawn_popup("首领暴怒！二阶段", target.global_position + Vector2(0, -80), Color(1.0, 0.45, 0.45), 32)
	for i in range(3):
		var d := HAZARD_SCRIPT.new()
		d.game = self
		var ang: float = randf() * TAU
		d.position = target.global_position + Vector2(cos(ang), sin(ang)) * randf_range(90.0, 170.0)
		d.radius = 110.0
		d.life = 10.0
		d.dps = 7.0 + 2.5 * float(maxi(1, boss_tier))
		add_child(d)
	_spawn_split(target.global_position, maxf(30.0, target.max_hp * 0.10), 3)

func on_boss_died(pos: Vector2, tier: int) -> void:
	boss = null
	if trial:
		_trial_boss_reward(pos)
		return
	_make_equip_drop(pos + Vector2(0, 10), 2)
	for i in range(2):
		_make_equip_drop(pos + Vector2(randf_range(-70, 70), randf_range(-60, 60)), -1)
	for i in range(10):
		_make_coin_drop(pos + Vector2(randf_range(-120, 120), randf_range(-90, 90)), 2 + tier)
	_make_currency_drop(pos + Vector2(-40, -30), true)
	_make_currency_drop(pos + Vector2(40, -30), false)
	if randf() < 0.28:
		_make_unique_drop(pos + Vector2(0, 48))
	_grant_cards(pos + Vector2(0, -84), CARDS.roll_ids(map_tier, false, true))
	var extra := int(round(float(atlas_bonus.get("boss_currency", 0.0))))
	for i in range(extra):
		_make_currency_drop(pos + Vector2(randf_range(-70, 70), randf_range(-40, 60)), true)
	if player != null and is_instance_valid(player):
		player.refill_potions()

	# 首领掉技能宝石的路子已经砍掉：宝石只在主页「宝石商人」里花金币买
	if map_cleared:
		spawn_popup("首领已击杀　继续刷图", pos + Vector2(0, -80), UI.C_GOLD, 26)
		return

	# 首次击杀地图首领 = 通关，只结算一次图鉴点与最高层
	map_cleared = true
	var d: Dictionary = SAVE.load_data()
	d["atlas_points"] = int(d.get("atlas_points", 0)) + 1 + (1 if map_tier >= 6 else 0)
	d["map_best"] = maxi(int(d.get("map_best", 1)), map_tier)
	d["maps_cleared"] = int(d.get("maps_cleared", 0)) + 1
	SAVE.write_data(d)
	save_data = d
	spawn_popup("地图通关！", pos + Vector2(0, -96), UI.C_GOLD, 40)
	_show_clear(pos)

## 通关面板：显示本图结算，两个出口（继续刷 / 回地图装置）
func _show_clear(_pos: Vector2) -> void:
	if clear_panel == null or player == null:
		return
	bag_layer.visible = false
	cur_layer.visible = false
	hud.visible = false
	is_paused = true
	var info := {
		"map": MAPS.name_of(sel_map),
		"tier": map_tier,
		"kills": kills,
		"coins": coins,
		"time": run_time,
		"quality": map_quality,
		"mods": map_lines.size(),
		"gem_lv": player.gem_level,
		"gem_quality": int(round(player.gem_quality)),
		"best": int(save_data.get("map_best", map_tier)),
		"atlas": int(save_data.get("atlas_points", 0)),
		"cleared": int(save_data.get("maps_cleared", 0)),
		"trial": trial,
		"fog_on": del_started,
		"fog_depth": del_depth,
		"fog_kills": del_kills,
		"abyss": abyss_done,
	}
	clear_panel.show_summary(info)
	clear_layer.visible = true

func close_clear() -> void:
	if clear_layer != null:
		clear_layer.visible = false
	hud.visible = true
	is_paused = false
	flush_save()

## 试炼首领：掉落照旧给，但不发地图与图鉴点，只推动层数
func _trial_boss_reward(pos: Vector2) -> void:
	_make_equip_drop(pos + Vector2(0, 12), 2)
	for i in range(2):
		_make_equip_drop(pos + Vector2(randf_range(-70, 70), randf_range(-50, 50)), -1)
	for i in range(8):
		_make_coin_drop(pos + Vector2(randf_range(-110, 110), randf_range(-80, 80)), 3)
	for i in range(2):
		_make_currency_drop(pos + Vector2(randf_range(-50, 50), randf_range(-40, 40)), true)
	if randf() < 0.45:
		_make_unique_drop(pos + Vector2(0, 52))
	if player != null and is_instance_valid(player):
		player.refill_potions()
	spawn_popup("试炼者倒下", pos + Vector2(0, -80), Color(1.0, 0.6, 0.9), 30)

# ---------------------------------------------------------------- maps

## v14：词缀绑在地图物品上（主页用通货掷好），进图只读取；再加六分仪的区域词缀
func _load_map_mods() -> void:
	map_lines = []
	var states = save_data.get("map_states", {})
	if typeof(states) != TYPE_DICTIONARY:
		states = {}
	var st: Dictionary = MAPS.state_of(states, sel_map)
	var mods: Array = st.get("mods", [])
	map_quality = clampi(int(st.get("quality", 0)), 0, MAPS.MAX_QUALITY)
	for m in mods:
		if typeof(m) == TYPE_DICTIONARY:
			map_lines.append(m)
	var sext = save_data.get("sextants", [])
	if typeof(sext) == TYPE_ARRAY:
		for m in sext:
			if typeof(m) == TYPE_DICTIONARY:
				map_lines.append(m)
	save_data["map_mods"] = map_lines
	SAVE.write_data(save_data)

func _apply_map_scaling() -> void:
	if trial:
		var cfg: Dictionary = TRIAL[clampi(trial_layer - 1, 0, TRIAL.size() - 1)]
		var cleared := float(maxi(0, int(save_data.get("trial_best", 0))))
		enemy_hp_mult = float(cfg["hp"]) * (1.0 + 0.06 * cleared)
		enemy_dmg_mult = 1.0 + 0.05 * cleared
		enemy_speed_mult = 1.0 + 0.02 * cleared
		loot_mult = float(cfg["loot"])
		rarity_mult = 1.0 + 0.10 * cleared
		spawn_mult = 1.0
		_apply_atlas()
		if player != null and is_instance_valid(player):
			loot_mult += player.eff_loot_pct() / 100.0
		loot_mult += float(atlas_bonus.get("loot_pct", 0.0)) / 100.0
		rarity_mult += float(atlas_bonus.get("rarity_pct", 0.0)) / 100.0
		max_enemies = maxi(max_enemies, int(round(110.0 * (1.0 + float(atlas_bonus.get("count_pct", 0.0)) / 100.0))))
		return

	var step := float(map_tier - 1)
	enemy_hp_mult = 1.0 + 0.22 * step
	enemy_dmg_mult = 1.0 + 0.13 * step
	enemy_speed_mult = 1.0 + 0.04 * step
	loot_mult = 1.0 + 0.10 * step
	rarity_mult = 1.0 + 0.12 * step
	spawn_mult = 1.0 + 0.06 * step

	var prof: Dictionary = MAPS.get_map(sel_map)
	spawn_mult *= float(prof["count"])
	loot_mult *= float(prof["loot"])
	rarity_mult *= float(prof["rarity"])
	max_enemies = int(round(float(max_enemies) * clampf(float(prof["count"]) * (1.0 + 0.05 * step), 1.0, 2.2)))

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

	_apply_atlas()
	loot_mult *= 1.0 + float(map_quality) / 100.0
	if player != null and is_instance_valid(player):
		loot_mult += player.eff_loot_pct() / 100.0
	loot_mult += float(atlas_bonus.get("loot_pct", 0.0)) / 100.0
	rarity_mult += float(atlas_bonus.get("rarity_pct", 0.0)) / 100.0
	max_enemies = maxi(max_enemies, int(round(110.0 * (1.0 + float(atlas_bonus.get("count_pct", 0.0)) / 100.0))))

# ---------------------------------------------------------------- cards

func _maybe_card_drop(pos: Vector2, elite: bool) -> void:
	_grant_cards(pos, CARDS.roll_ids(map_tier, elite, false))

func _grant_cards(pos: Vector2, ids: Array) -> void:
	if ids.is_empty():
		return
	var d: Dictionary = save_data
	var cm = d.get("cards", {})
	if typeof(cm) != TYPE_DICTIONARY:
		cm = {}
	for id in ids:
		var cid := str(id)
		cm[cid] = int(cm.get(cid, 0)) + 1
		spawn_popup("命运卡：%s" % CARDS.card_name(cid), pos, CARDS.color_of(cid), 19)
	d["cards"] = cm
	save_data = d
	SAVE.write_data(d)

# ---------------------------------------------------------------- drops

func _make_coin_drop(pos: Vector2, value: int) -> void:
	var d := DROP_SCRIPT.new()
	d.game = self
	d.kind = "coin"
	d.value = value
	d.position = pos
	add_child(d)

func _drop_loot(pos: Vector2, elite: bool = false, rogue: bool = false, mob_loot: float = 1.0) -> void:
	var lm := loot_mult * mob_loot
	if del_active:
		lm *= 1.0 + 0.22 * float(del_depth)
	var equip_chance: float = 0.08 if not elite else 0.45
	equip_chance *= lm
	if randf() < equip_chance:
		_make_equip_drop(pos, -1)

	# 暗金：普通怪 0.15%、精英 3%、盗贼 14%
	var unique_chance := 0.0015
	if rogue:
		unique_chance = 0.14
	elif elite:
		unique_chance = 0.03
	if randf() < unique_chance * lm * float(atlas_bonus.get("unique_mult", 1.0)):
		_make_unique_drop(pos + Vector2(randf_range(-26, 26), randf_range(-22, 22)))

	# 精华：精英 9%、盗贼 45%
	if randf() < (0.45 if rogue else (0.09 if elite else 0.0)) * lm * float(atlas_bonus.get("essence_mult", 1.0)):
		var ess_ids: Array = ["ess_life", "ess_dmg", "ess_crit", "ess_res", "ess_speed", "ess_gold"]
		_make_currency_drop(pos + Vector2(randf_range(-24, 24), randf_range(-20, 20)), str(ess_ids[randi() % ess_ids.size()]))

	var cur_chance: float = 0.14 if not elite else 0.70
	cur_chance *= lm * (1.0 + float(atlas_bonus.get("currency_pct", 0.0)) / 100.0)
	if randf() < cur_chance:
		_make_currency_drop(pos + Vector2(randf_range(-20, 20), randf_range(-20, 20)), false)

	# 鉴定卷轴：满地都是，魔法/稀有装备不鉴定不生效
	var wis_chance: float = 0.12 if not elite else 0.55
	if randf() < wis_chance:
		var wis_n := 1 + randi() % 2 + (1 if elite else 0)
		for i in range(wis_n):
			_make_currency_drop(pos + Vector2(randf_range(-30, 30), randf_range(-26, 26)), "wisdom")

	# 棱镜：给技能石加品质，稀有掉落
	var prism_chance := 0.002 if not elite else 0.05
	if randf() < prism_chance * lm:
		_make_currency_drop(pos + Vector2(randf_range(-26, 26), randf_range(-26, 26)), "prism")

	if randf() < 0.75 * loot_mult:
		_make_coin_drop(pos + Vector2(randf_range(-26, 26), randf_range(-26, 26)), 1)

func _make_unique_drop(pos: Vector2) -> void:
	var item: Dictionary = ITEMS.random_unique()
	item["identified"] = false
	var d := DROP_SCRIPT.new()
	d.game = self
	d.kind = "equip"
	d.item = item
	d.item_name = ITEMS.item_name(item)
	d.rarity = 3
	d.tint = Color(1.0, 0.52, 0.16)
	d.position = pos
	add_child(d)
	spawn_popup("暗金掉落！", pos + Vector2(0, -30), Color(1.0, 0.62, 0.2), 24)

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
	# 魔法/稀有装备掉出来是未鉴定的（PoE 规则：不鉴定不生效）
	if rarity >= 1 and randf() < 0.8:
		item["identified"] = false

	var d := DROP_SCRIPT.new()
	d.game = self
	d.kind = "equip"
	d.item = item
	d.item_name = ITEMS.item_name(item)
	d.rarity = rarity
	d.tint = ITEMS.RARITY_COLORS[rarity]
	d.position = pos
	add_child(d)

## good: true = 稀有通货池；也可以直接传通货 id 字符串（精华掉落用）
func _make_currency_drop(pos: Vector2, good) -> void:
	var cid := ""
	if typeof(good) == TYPE_STRING and ITEMS.CURRENCY.has(str(good)):
		cid = str(good)
	elif bool(good):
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

## 备用：地图内掉技能宝石。v17 起地图不再掉宝石（宝石只在主页「宝石商人」花金币买），
## 保留函数便于以后接特殊事件掉落。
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
	stat_label.text = "永久 Lv %d　·　技能石 Lv %d　·　击杀 %d　·　金币 %d" % [char_level, player.gem_level, kills, coins]

	var total: float = player.total_hp()
	var hp_ratio := clampf(player.hp / maxf(1.0, total), 0.0, 1.0)
	hp_fill.size.x = 424.0 * hp_ratio
	var mana_ratio := clampf(player.mana / maxf(1.0, player.mana_cap()), 0.0, 1.0)
	mana_fill.size.x = 426.0 * mana_ratio
	if mana_ratio < 0.25:
		mana_fill.color = Color(1.0, 0.45, 0.4)
	else:
		mana_fill.color = Color(0.36, 0.62, 1.0)

	var gem_need: int = 24 + int(player.gem_level) * 12
	var xp_ratio := clampf(float(player.gem_xp) / float(maxi(1, gem_need)), 0.0, 1.0)
	xp_fill.size.x = 428.0 * xp_ratio
	level_label.text = "生命 %d／%d　魔力 %d／%d　技能经验 %d／%d" % [
		int(round(player.hp)), int(round(total)),
		int(round(player.mana)), int(round(player.mana_cap())),
		player.gem_xp, gem_need]

	for i in range(potion_labels.size()):
		if is_instance_valid(potion_labels[i]):
			potion_labels[i].text = player.potion_label(i)

	if trial:
		var alive_now := get_tree().get_nodes_in_group("enemies").size()
		var cfg: Dictionary = TRIAL[clampi(trial_layer - 1, 0, TRIAL.size() - 1)]
		map_label.text = "试炼 %s　剩余 %0.0fs　敌人 场上 %d / 待出 %d" % [
			str(cfg["name"]), ceil(trial_time_left), alive_now, maxi(0, trial_quota - trial_spawned)]
		var ap: int = int(save_data.get("ascend_points", 0))
		var best: int = int(save_data.get("trial_best", 0))
		src_label.text = "升华点 %d　·　最高通关 %d/3 层　·　%s" % [ap, best, ASCEND.summary(save_data)]
		var support_text_t := "无"
		if not player.supports.is_empty():
			var names_t: Array = []
			for st in player.supports:
				names_t.append("%s%d" % [GEMS.support_name(str(st)), int(player.support_lv(str(st)))])
			support_text_t = "·".join(names_t)
		var need_t: int = 24 + int(player.gem_level) * 12
		skill_label.text = "技能 %s Lv%d (%d/%d) 品质%d%%　耗魔 %d　｜　辅助 %s　｜　光环 %d (%d%%) 诅咒 %d 随从 %d 装备 %d/4" % [
			GEMS.active_name(player.active_skill), player.gem_level, player.gem_xp, need_t,
			int(player.gem_quality), int(round(player.mana_cost())), support_text_t,
			player.auras.size(), player.equipped_curses.size(), player.equipped_summons.size(), player.equipment.size()]
		return

	var mods := ""
	for mod in map_lines:
		if mods != "":
			mods += " · "
		mods += "%s +%d%%" % [str(mod["name"]), int(round(float(mod["value"])))]
	var goal := "　|　已通关 · 可继续刷" if map_cleared else "　|　目标：击杀首领通关"
	if breach != null and is_instance_valid(breach):
		goal += "　|　裂隙 %0.0fs %d/%d" % [float(breach.life), int(breach.kills), int(BREACH_SCRIPT.NEED)]
	if del_active:
		goal += "　|　雾魇 %d层 %0.0fs 杀%d" % [del_depth, maxf(0.0, DELIRIUM_LIFE - del_time), del_kills]
	if abyss != null and is_instance_valid(abyss):
		goal += "　|　深渊 %d/%d 段" % [int(abyss.seg), int(ABYSS_SCRIPT.SEGMENTS)]
	map_label.text = "T%d %s　怪物生命 +%d%%　掉落 +%d%%" % [map_tier, MAPS.name_of(sel_map), int(round((enemy_hp_mult - 1.0) * 100.0)), int(round((loot_mult - 1.0) * 100.0))] + ("　|　" + mods if mods != "" else "") + goal

	var src_parts: Array = []
	if player != null:
		var gm: String = PANTHEON.god_name(player.pantheon_main)
		var gs: String = PANTHEON.god_name(player.pantheon_sub)
		if gm != "无" or gs != "无":
			src_parts.append("万神殿 %s/%s" % [gm, gs])
		var owned = save_data.get("atlas", {})
		var cnt := 0
		if typeof(owned) == TYPE_DICTIONARY:
			cnt = owned.size()
		if cnt > 0:
			src_parts.append("图鉴 %d 项" % cnt)
	src_label.text = "　".join(src_parts) if not src_parts.is_empty() else "无永久加成"

	var support_text := "无"
	if not player.supports.is_empty():
		var names: Array = []
		for s in player.supports:
			names.append("%s%d" % [GEMS.support_name(str(s)), int(player.support_lv(str(s)))])
		support_text = "·".join(names)
	var need: int = 24 + int(player.gem_level) * 12
	skill_label.text = "技能 %s Lv%d (%d/%d) 品质%d%%　耗魔 %d　｜　辅助 %s　｜　光环 %d (%d%%) 诅咒 %d 随从 %d 装备 %d/4" % [
		GEMS.active_name(player.active_skill), player.gem_level, player.gem_xp, need,
		int(player.gem_quality), int(round(player.mana_cost())),
		support_text, player.auras.size(), int(round(player.aura_reserve() * 100.0)),
		player.equipped_curses.size(), player.equipped_summons.size(), player.equipment.size()]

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

	if player != null and is_instance_valid(player):
		d["equipment"] = player.equipment
		d["stash"] = player.stash
		d["currency"] = player.currency
		d["passives"] = player.passives
		d["talent_points"] = player.passive_points
		d["class_id"] = player.class_id
		d["active_skill"] = str(player.active_skill)
		d["owned_actives"] = player.owned_actives
		d["owned_supports"] = player.owned_supports
		d["auras"] = player.auras
		d["owned_auras"] = player.owned_auras
		d["equipped_curses"] = player.equipped_curses
		d["owned_curses"] = player.owned_curses
		d["equipped_summons"] = player.equipped_summons
		d["owned_summons"] = player.owned_summons
		d["supports"] = player.supports
		d["support_levels"] = player.support_levels
		d["gem_level"] = player.gem_level
		d["gem_quality"] = player.gem_quality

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
	hud.visible = true
	var gained := settle()

	if show_overlay:
		over_back.visible = true
		if trial:
			over_label.text = "试炼通关" if trial_won else "试炼失败"
			over_label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.72) if trial_won else Color(1.0, 0.45, 0.5))
		else:
			over_label.text = "本局结束"
			over_label.add_theme_color_override("font_color", UI.C_RED)
		over_label.visible = true
		if trial:
			var head := ""
			if trial_won:
				head = "试炼通关　第 %d/3 层 全清" % TRIAL.size()
			else:
				head = "试炼失败　止步第 %d/%d 层" % [trial_layer, TRIAL.size()]
			over_hint.text = "%s\n击杀 %d　金币 %d　技能石 Lv%d 品质 %d%%\n永久经验 +%d　永久等级 Lv %d\n升华点 %d（主页「升华」里点）\n\n点击屏幕返回主页" % [
				head, kills, coins, player.gem_level, int(player.gem_quality), gained, char_level, int(save_data.get("ascend_points", 0))]
		else:
			over_hint.text = "击杀 %d　分数 %d　金币 %d　技能石 Lv%d　T%d %s\n永久经验 +%d　永久等级 Lv %d\n\n点击屏幕返回主页" % [
				kills, score, coins, player.gem_level, map_tier, MAPS.name_of(sel_map), gained, char_level]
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

	# 手机上一次手指点击会同时产生“触摸事件”和一颗系统合成的鼠标事件，两者都送到这里。
	# 辅助石 / 战术石是“切换”语义，处理两次就会装上又立刻卸下，所以要严格只吃一份：
	# 统一只认鼠标事件（桌面鼠标 + 系统为触摸合成的鼠标），丢弃原生触摸事件。
	if event is InputEventScreenTouch:
		return
	var pos := Vector2.ZERO
	var pressed := false
	if event is InputEventScreenTouch:
		pos = make_input_local(event).position
		pressed = event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pos = make_input_local(event).position
		pressed = event.pressed

	if not pressed:
		return

	if is_over:
		_go_home()
		return

	if clear_layer != null and clear_layer.visible:
		return

	if is_paused:
		return

	if BTN_BAG.has_point(pos):
		open_bag()
		return
	if BTN_CUR.has_point(pos):
		open_currency()
		return
	if BTN_HOME.has_point(pos):
		_finish_run(false)
		return
	for i in range(BTN_POT.size()):
		if BTN_POT[i].has_point(pos):
			var msg: String = player.use_potion(i)
			if msg != "":
				spawn_popup(msg, player.position + Vector2(0, -34), Color(0.75, 0.92, 1.0), 20)
			return
