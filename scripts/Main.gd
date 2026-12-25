extends Node2D

## Main: arena, HUD, spawning, drops, talent choices and the boss cycle.

const PLAYER_SCRIPT := preload("res://scripts/Player.gd")
const ENEMY_SCRIPT := preload("res://scripts/Enemy.gd")
const BOLT_SCRIPT := preload("res://scripts/Bolt.gd")
const POPUP_SCRIPT := preload("res://scripts/Popup.gd")
const DROP_SCRIPT := preload("res://scripts/Drop.gd")
const GRID_SCRIPT := preload("res://scripts/Grid.gd")
const UI := preload("res://scripts/Ui.gd")

const ARENA_HALF := Vector2(1500.0, 850.0)
const VIEW := Vector2(1280.0, 720.0)
const BOSS_INTERVAL := 45.0
const BOSS_START := 40.0

const TALENTS := [
	{"id": "dmg", "name": "雷刃强化", "desc": "闪电箭伤害 +25%"},
	{"id": "cast", "name": "迅捷施法", "desc": "施法速度 +15%"},
	{"id": "shot", "name": "多重雷矢", "desc": "弹道 +1（上限 5 道）"},
	{"id": "chain", "name": "连锁共鸣", "desc": "连锁次数 +1"},
	{"id": "move", "name": "猎手步伐", "desc": "移动速度 +12%"},
	{"id": "hp", "name": "钢铁体魄", "desc": "最大生命 +30 并回复 30"},
	{"id": "greed", "name": "贪婪之握", "desc": "拾取范围 +60，金币 +25%"},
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
var is_choosing := false

var player = null
var boss = null
var boss_tier := 0
var next_boss_time := BOSS_START

var hud: CanvasLayer = null
var hud_root: Control = null
var stat_label: Label = null
var hp_fill: ColorRect = null
var xp_fill: ColorRect = null
var boss_name: Label = null
var boss_back: ColorRect = null
var boss_fill: ColorRect = null
var tip_label: Label = null
var over_label: Label = null
var over_hint: Label = null

var choice_layer: CanvasLayer = null
var choice_title: Label = null
var choice_rects: Array = []
var choice_ids: Array = []
var card_nodes: Array = []

func _ready() -> void:
	randomize()
	_build_grid()
	_build_hud()
	_build_choice_ui()
	_spawn_player()

func _build_grid() -> void:
	var grid := Node2D.new()
	grid.name = "Grid"
	grid.set_script(GRID_SCRIPT)
	grid.z_index = -10
	add_child(grid)

# ---------------------------------------------------------------- HUD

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

	stat_label = UI.label("击杀 0   分数 0   金币 0   等级 1", 26, UI.C_TEXT)
	stat_label.position = Vector2(28, 16)
	stat_label.size = Vector2(900, 34)
	hud_root.add_child(stat_label)

	var hp_back := ColorRect.new()
	hp_back.position = Vector2(28, 60)
	hp_back.size = Vector2(430, 22)
	hp_back.color = Color(0.10, 0.12, 0.18, 0.9)
	hud_root.add_child(hp_back)

	hp_fill = ColorRect.new()
	hp_fill.position = Vector2(31, 63)
	hp_fill.size = Vector2(424, 16)
	hp_fill.color = Color(0.95, 0.33, 0.42)
	hud_root.add_child(hp_fill)

	var xp_back := ColorRect.new()
	xp_back.position = Vector2(28, 88)
	xp_back.size = Vector2(430, 10)
	xp_back.color = Color(0.10, 0.12, 0.18, 0.9)
	hud_root.add_child(xp_back)

	xp_fill = ColorRect.new()
	xp_fill.position = Vector2(30, 90)
	xp_fill.size = Vector2(0, 6)
	xp_fill.color = Color(0.35, 0.78, 1.0)
	hud_root.add_child(xp_fill)

	boss_back = ColorRect.new()
	boss_back.position = Vector2(280, 128)
	boss_back.size = Vector2(720, 20)
	boss_back.color = Color(0.09, 0.06, 0.10, 0.92)
	boss_back.visible = false
	hud_root.add_child(boss_back)

	boss_fill = ColorRect.new()
	boss_fill.position = Vector2(283, 131)
	boss_fill.size = Vector2(714, 14)
	boss_fill.color = Color(1.0, 0.52, 0.22)
	boss_fill.visible = false
	hud_root.add_child(boss_fill)

	boss_name = UI.label("", 24, UI.C_GOLD)
	boss_name.position = Vector2(280, 100)
	boss_name.size = Vector2(720, 30)
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name.visible = false
	hud_root.add_child(boss_name)

	tip_label = UI.label("左侧拖动移动　·　PC 用 WASD　·　自动攻击", 20, UI.C_DIM)
	tip_label.position = Vector2(0, VIEW.y - 44)
	tip_label.size = Vector2(VIEW.x, 30)
	tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_root.add_child(tip_label)

	over_label = UI.label("游戏结束", 72, UI.C_RED)
	over_label.position = Vector2(0, 200)
	over_label.size = Vector2(VIEW.x, 100)
	over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_label.visible = false
	hud_root.add_child(over_label)

	over_hint = UI.label("", 28, UI.C_TEXT)
	over_hint.position = Vector2(0, 320)
	over_hint.size = Vector2(VIEW.x, 120)
	over_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_hint.visible = false
	hud_root.add_child(over_hint)

	_make_click_through(hud_root)

# ---------------------------------------------------------------- talent cards

func _make_click_through(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_make_click_through(child)

func _build_choice_ui() -> void:
	choice_layer = CanvasLayer.new()
	choice_layer.layer = 5
	choice_layer.visible = false
	add_child(choice_layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UI.make_theme()
	choice_layer.add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.07, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)

	choice_title = UI.label("升 级 ！  选 择 一 项 天 赋", 44, UI.C_GOLD)
	choice_title.position = Vector2(0, 120)
	choice_title.size = Vector2(VIEW.x, 60)
	choice_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(choice_title)

	for i in range(3):
		var x := 190.0 + float(i) * 310.0
		var border := ColorRect.new()
		border.position = Vector2(x - 3, 227)
		border.size = Vector2(286, 306)
		border.color = Color(0.35, 0.65, 1.0, 0.55)
		root.add_child(border)

		var card := ColorRect.new()
		card.position = Vector2(x, 230)
		card.size = Vector2(280, 300)
		card.color = Color(0.09, 0.13, 0.24, 0.96)
		root.add_child(card)

		var name_lb := UI.label("", 34, UI.C_TEXT)
		name_lb.position = Vector2(x + 20, 258)
		name_lb.size = Vector2(240, 46)
		root.add_child(name_lb)

		var desc_lb := UI.label("", 21, UI.C_DIM)
		desc_lb.position = Vector2(x + 20, 320)
		desc_lb.size = Vector2(240, 140)
		desc_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		root.add_child(desc_lb)

		var tip := UI.label("点击选择", 18, Color(0.45, 0.72, 1.0, 0.85))
		tip.position = Vector2(x + 20, 482)
		tip.size = Vector2(240, 30)
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root.add_child(tip)

		choice_rects.append(Rect2(Vector2(x, 230), Vector2(280, 300)))
		choice_ids.append({})
		card_nodes.append({"name": name_lb, "desc": desc_lb})

	_make_click_through(root)

func _open_choices() -> void:
	var pool: Array = TALENTS.duplicate()
	pool.shuffle()
	is_choosing = true
	is_paused = true
	choice_layer.visible = true
	for i in range(3):
		var t: Dictionary = pool[i]
		choice_ids[i] = t
		card_nodes[i]["name"].text = t["name"]
		card_nodes[i]["desc"].text = t["desc"]

func _choose(index: int) -> void:
	if not is_choosing:
		return
	var t: Dictionary = choice_ids[index]
	player.apply_talent(t["id"])
	is_choosing = false
	choice_layer.visible = false
	if player.pending_choices > 0:
		_open_choices()
	else:
		is_paused = false

# ---------------------------------------------------------------- player

func _spawn_player() -> void:
	player = PLAYER_SCRIPT.new()
	player.name = "Player"
	player.game = self
	player.arena_half = ARENA_HALF
	add_child(player)
	player.died.connect(_on_player_died)

# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	if is_over:
		return

	if not is_paused:
		run_time += delta
		spawn_timer -= delta
		if spawn_timer <= 0.0:
			spawn_timer = max(0.12, spawn_interval - run_time * 0.009)
			_try_spawn()

		if run_time >= next_boss_time and boss == null:
			_spawn_boss()
			next_boss_time = run_time + BOSS_INTERVAL

	_update_hud()

	if player != null and not is_choosing and player.pending_choices > 0:
		player.pending_choices -= 1
		_open_choices()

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
	for i in range(3):
		_make_equip_drop(pos + Vector2(randf_range(-60, 60), randf_range(-50, 50)), 2 if i == 0 else -1)
	for i in range(10):
		_make_coin_drop(pos + Vector2(randf_range(-120, 120), randf_range(-90, 90)), 2 + tier)
	spawn_popup("首领已击杀", pos + Vector2(0, -80), UI.C_GOLD, 32)

# ---------------------------------------------------------------- drops

func _make_coin_drop(pos: Vector2, value: int) -> void:
	var d := DROP_SCRIPT.new()
	d.game = self
	d.kind = "coin"
	d.value = value
	d.position = pos
	add_child(d)

func _drop_loot(pos: Vector2, boss_loot: bool = false) -> void:
	if boss_loot or randf() < 0.10:
		_make_equip_drop(pos, -1)
	if randf() < 0.75:
		_make_coin_drop(pos + Vector2(randf_range(-26, 26), randf_range(-26, 26)), 1)

func _make_equip_drop(pos: Vector2, forced_rarity: int) -> void:
	var rarity := forced_rarity
	if rarity < 0:
		var r := randf()
		if r < 0.08:
			rarity = 2
		elif r < 0.38:
			rarity = 1
		else:
			rarity = 0
	var d := DROP_SCRIPT.new()
	d.game = self
	d.kind = "equip"
	d.rarity = rarity
	d.position = pos
	var built := _roll_equip(rarity)
	d.item_name = built["name"]
	d.affixes = built["affixes"]
	d.tint = built["color"]
	add_child(d)

func _roll_equip(rarity: int) -> Dictionary:
	var affix_count := 1 + rarity
	var pool: Array = ["锋锐", "急速", "疾风", "坚韧", "贪婪", "暴虐"]
	if rarity >= 1:
		pool.append("迅雷")
	if rarity >= 2:
		pool.append("散射")
	pool.shuffle()

	var affixes: Array = []
	for i in range(affix_count):
		affixes.append(pool[i % pool.size()])

	var base_names := ["短剑", "护符", "指环", "腰带", "战靴", "面具"]
	var base_name: String = base_names[randi() % base_names.size()]
	var colors := [Color(0.86, 0.88, 0.92), Color(0.40, 0.66, 1.0), Color(1.0, 0.78, 0.28)]
	var item_name := ""
	if rarity == 0:
		item_name = "%s之%s" % [affixes[0], base_name]
	else:
		item_name = "%s·%s之%s" % [affixes[0], affixes[1], base_name]
	return {"name": item_name, "affixes": affixes, "color": colors[rarity]}

func add_coin(amount: int) -> void:
	coins += amount

# ---------------------------------------------------------------- hud refresh

func _update_hud() -> void:
	if stat_label == null or player == null:
		return
	stat_label.text = "击杀 %d   分数 %d   金币 %d   等级 %d" % [kills, score, coins, player.level]
	var hp_ratio := clampf(player.hp / player.max_hp, 0.0, 1.0)
	hp_fill.size.x = 424.0 * hp_ratio
	var xp_ratio := clampf(float(player.xp) / float(player.xp_to_next), 0.0, 1.0)
	xp_fill.size.x = 424.0 * xp_ratio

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

# ---------------------------------------------------------------- end state

func _on_player_died() -> void:
	if is_over:
		return
	is_over = true
	is_paused = true
	over_label.visible = true
	over_hint.text = "击杀 %d    分数 %d    金币 %d    等级 %d\n点击屏幕重新开始" % [kills, score, coins, player.level]
	over_hint.visible = true
	tip_label.visible = false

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
		get_tree().reload_current_scene()
		return

	if is_choosing:
		for i in range(choice_rects.size()):
			if choice_rects[i].has_point(pos):
				_choose(i)
				return
