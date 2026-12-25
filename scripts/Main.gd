extends Node2D

## Main: spawns waves, runs HUD, level-up choices, loot and boss encounters.

const PLAYER_SCRIPT := preload("res://scripts/Player.gd")
const ENEMY_SCRIPT := preload("res://scripts/Enemy.gd")
const POPUP_SCRIPT := preload("res://scripts/Popup.gd")
const BOLT_SCRIPT := preload("res://scripts/Bolt.gd")
const GRID_SCRIPT := preload("res://scripts/Grid.gd")
const DROP_SCRIPT := preload("res://scripts/Drop.gd")
const UI := preload("res://scripts/Ui.gd")

const VIEW := Vector2(1280.0, 720.0)
const ARENA_HALF := Vector2(1500.0, 850.0)
const BOSS_START := 40.0
const BOSS_INTERVAL := 45.0

const TALENTS := [
	{"id": "dmg", "name": "雷刃强化", "desc": "伤害 +25%"},
	{"id": "cast", "name": "迅捷施法", "desc": "施法速度 +15%"},
	{"id": "shot", "name": "多重雷矢", "desc": "弹道 +1（上限 5）"},
	{"id": "chain", "name": "连锁共鸣", "desc": "连锁次数 +1"},
	{"id": "move", "name": "猎手步伐", "desc": "移速 +12%"},
	{"id": "hp", "name": "钢铁体魄", "desc": "生命上限 +30 并回复"},
	{"id": "greed", "name": "贪婪之握", "desc": "拾取范围 +60，金币 +25%"},
]

const PREFIXES := ["锈蚀", "破碎", "微光", "闪电", "暗影", "嗜血", "苍穹", "绞杀"]
const SUFFIXES := ["残火", "闷雷", "疾风", "骸骨", "星辰", "血契"]
const BASES := ["短刃", "护腕", "指环", "护符", "皮甲", "法杖", "腰带"]
const RARITY_COLORS := [Color(0.82, 0.86, 0.92), Color(0.42, 0.72, 1.0), Color(1.0, 0.80, 0.30)]

var player = null
var grid = null

var score := 0
var kills := 0
var coins := 0
var time_alive := 0.0
var spawn_timer := 0.0
var spawn_interval := 0.95
var is_over := false
var is_paused := false
var is_choosing := false
var boss_timer := 0.0
var boss_tier := 0
var boss_alive = null
var pending_bosses := 0

var hud_layer: CanvasLayer = null
var hud_root: Control = null
var lbl_stats: Label = null
var lbl_hint: Label = null
var lbl_boss: Label = null
var hp_back: ColorRect = null
var hp_fill: ColorRect = null
var xp_back: ColorRect = null
var xp_fill: ColorRect = null
var boss_back: ColorRect = null
var boss_fill: ColorRect = null

var choice_layer: CanvasLayer = null
var choice_root: Control = null

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.02, 0.03, 0.06))

	grid = GRID_SCRIPT.new()
	add_child(grid)

	player = PLAYER_SCRIPT.new()
	player.game = self
	player.arena_half = ARENA_HALF
	player.position = Vector2.ZERO
	player.died.connect(_on_player_died)
	add_child(player)

	_build_hud()
	_update_hud()

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 2
	add_child(hud_layer)

	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.size = VIEW
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(hud_root)

	lbl_stats = UI.label("", 22, UI.C_TEXT)
	lbl_stats.position = Vector2(28, 16)
	hud_root.add_child(lbl_stats)

	hp_back = ColorRect.new()
	hp_back.color = Color(0.10, 0.05, 0.08, 0.85)
	hp_back.position = Vector2(28, 60)
	hp_back.size = Vector2(430, 22)
	hud_root.add_child(hp_back)

	hp_fill = ColorRect.new()
	hp_fill.color = Color(0.92, 0.28, 0.32)
	hp_fill.position = Vector2(31, 63)
	hp_fill.size = Vector2(424, 16)
	hud_root.add_child(hp_fill)

	xp_back = ColorRect.new()
	xp_back.color = Color(0.06, 0.10, 0.16, 0.85)
	xp_back.position = Vector2(28, 88)
	xp_back.size = Vector2(430, 8)
	hud_root.add_child(xp_back)

	xp_fill = ColorRect.new()
	xp_fill.color = Color(0.35, 0.75, 1.0)
	xp_fill.position = Vector2(30, 90)
	xp_fill.size = Vector2(0, 4)
	hud_root.add_child(xp_fill)

	boss_back = ColorRect.new()
	boss_back.color = Color(0.12, 0.04, 0.14, 0.9)
	boss_back.position = Vector2(280, 128)
	boss_back.size = Vector2(720, 20)
	boss_back.visible = false
	hud_root.add_child(boss_back)

	boss_fill = ColorRect.new()
	boss_fill.color = Color(0.85, 0.35, 0.95)
	boss_fill.position = Vector2(283, 131)
	boss_fill.size = Vector2(714, 14)
	boss_fill.visible = false
	hud_root.add_child(boss_fill)

	lbl_boss = UI.label("", 20, Color(0.95, 0.72, 1.0))
	lbl_boss.position = Vector2(280, 100)
	lbl_boss.visible = false
	hud_root.add_child(lbl_boss)

	lbl_hint = UI.label("左侧拖动移动 · PC 用 WASD · 自动攻击", 18, UI.C_DIM)
	lbl_hint.position = Vector2(28, VIEW.y - 44)
	hud_root.add_child(lbl_hint)

	_make_click_through(hud_root)

func _make_click_through(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_make_click_through(child)

func _process(delta: float) -> void:
	if is_over or is_paused:
		if is_choosing:
			_update_hud()
		return

	time_alive += delta
	_update_hud()

	if player.pending_choices > 0:
		_open_choices()
		return

	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_interval = maxf(0.22, 0.95 - time_alive * 0.006)
		spawn_timer = spawn_interval
		_spawn_wave()

	boss_timer += delta
	if boss_timer >= BOSS_START:
		boss_timer = 0.0
		boss_timer = -BOSS_INTERVAL + BOSS_INTERVAL
		pending_bosses += 1
		boss_timer = 0.0 - (BOSS_INTERVAL - 0.0) + BOSS_INTERVAL - BOSS_START
		boss_timer = 0.0
		boss_timer = -BOSS_INTERVAL
		boss_timer = 0.0
		_spawn_boss()

func _update_hud() -> void:
	if lbl_stats == null:
		return
	lbl_stats.text = "击杀 %d    分数 %d    金币 %d    等级 %d" % [kills, score, coins, player.level]
	var hp_ratio: float = clampf(player.hp / maxf(1.0, player.max_hp), 0.0, 1.0)
	hp_fill.size = Vector2(424.0 * hp_ratio, 16)
	var xp_ratio: float = clampf(float(player.xp) / float(maxi(1, player.xp_to_next)), 0.0, 1.0)
	xp_fill.size = Vector2(424.0 * xp_ratio, 4)

	if is_instance_valid(boss_alive) and not boss_alive.is_dead:
		boss_back.visible = true
		boss_fill.visible = true
		lbl_boss.visible = true
		var ratio: float = clampf(boss_alive.hp / maxf(1.0, boss_alive.max_hp), 0.0, 1.0)
		boss_fill.size = Vector2(714.0 * ratio, 14)
		lbl_boss.text = "第 %d 位首领 · 深渊领主" % boss_alive.boss_tier
	else:
		boss_back.visible = false
		boss_fill.visible = false
		lbl_boss.visible = false

func _spawn_wave() -> void:
	var count := 2 + int(time_alive / 12.0)
	count = mini(count, 7)
	for i in range(count):
		_spawn_enemy(false)
	if randf() < 0.12 + time_alive * 0.0015:
		_spawn_enemy(true)

func _spawn_point() -> Vector2:
	var ang := randf() * TAU
	return Vector2(cos(ang), sin(ang)) * randf_range(760.0, 900.0)

func _spawn_enemy(elite: bool) -> void:
	var e = ENEMY_SCRIPT.new()
	e.game = self
	e.is_elite = elite
	e.position = player.position + _spawn_point()
	add_child(e)

func _spawn_boss() -> void:
	boss_tier += 1
	var e = ENEMY_SCRIPT.new()
	e.game = self
	e.is_boss = true
	e.boss_tier = boss_tier
	e.position = player.position + Vector2(0, -620)
	add_child(e)
	boss_alive = e
	spawn_popup("首领来袭！", player.position + Vector2(0, -80), Color(1.0, 0.55, 0.95), 34)

func on_boss_died(pos: Vector2, tier: int) -> void:
	boss_alive = null
	spawn_popup("首领已击杀", pos + Vector2(0, -30), Color(1.0, 0.85, 0.4), 32)
	_drop_equip(pos + Vector2(0, 16), 2)
	_drop_equip(pos + Vector2(-40, -10), randf() < 0.6)
	_drop_equip(pos + Vector2(40, -10), randf() < 0.6)
	for i in range(10):
		var c = DROP_SCRIPT.new()
		c.kind = "coin"
		c.value = 3 + tier
		c.game = self
		c.position = pos + Vector2(randf_range(-70, 70), randf_range(-70, 70))
		add_child(c)

func _drop_loot(pos: Vector2, elite: bool) -> void:
	var coin_stacks := 1
	if elite:
		coin_stacks = 3
	for i in range(coin_stacks):
		var c = DROP_SCRIPT.new()
		c.kind = "coin"
		c.value = 1 + int(time_alive / 60.0)
		c.game = self
		c.position = pos + Vector2(randf_range(-18, 18), randf_range(-18, 18))
		add_child(c)

	var equip_chance: float = 0.06 if not elite else 0.45
	if randf() < equip_chance:
		_drop_equip(pos, 0)

func _drop_equip(pos: Vector2, min_rarity: int) -> void:
	var roll := randf()
	var rarity := 0
	if roll > 0.88:
		rarity = 2
	elif roll > 0.62:
		rarity = 1
	rarity = maxi(rarity, min_rarity)

	var affixes: Array = []
	var pool := ["锋锐", "急速", "疾风", "坚韧", "贪婪", "暴虐"]
	var count := rarity + 1
	if rarity >= 1:
		pool.append("迅雷")
	if rarity >= 2:
		pool.append("散射")
	pool.shuffle()
	for i in range(mini(count, pool.size())):
		affixes.append(pool[i])

	var base_name: String = BASES[randi() % BASES.size()]
	var item_name := base_name
	if rarity == 0:
		item_name = "%s之%s" % [PREFIXES[randi() % PREFIXES.size()], base_name]
	else:
		item_name = "%s·%s之%s" % [PREFIXES[randi() % PREFIXES.size()], SUFFIXES[randi() % SUFFIXES.size()], base_name]

	var d = DROP_SCRIPT.new()
	d.kind = "equip"
	d.item_name = item_name
	d.rarity = rarity
	d.tint = RARITY_COLORS[rarity]
	d.affixes = affixes
	d.game = self
	d.position = pos + Vector2(randf_range(-12, 12), randf_range(-12, 12))
	add_child(d)

func _open_choices() -> void:
	player.pending_choices -= 1
	is_choosing = true
	is_paused = true

	if choice_layer != null and is_instance_valid(choice_layer):
		choice_layer.queue_free()

	choice_layer = CanvasLayer.new()
	choice_layer.layer = 5
	add_child(choice_layer)

	choice_root = Control.new()
	choice_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	choice_root.size = VIEW
	choice_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	choice_layer.add_child(choice_root)

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.05, 0.72)
	dim.position = Vector2.ZERO
	dim.size = VIEW
	choice_root.add_child(dim)

	var title := UI.label("升级！选择一项天赋", 34, UI.C_GOLD)
	title.position = Vector2(0, 128)
	title.size = Vector2(VIEW.x, 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	choice_root.add_child(title)

	var sub := UI.label("点击卡片确认", 20, UI.C_DIM)
	sub.position = Vector2(0, 176)
	sub.size = Vector2(VIEW.x, 28)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	choice_root.add_child(sub)

	var picks: Array = TALENTS.duplicate()
	picks.shuffle()
	for i in range(3):
		var t: Dictionary = picks[i]
		var x := 190.0 + 310.0 * float(i)
		var card := ColorRect.new()
		card.color = Color(0.07, 0.12, 0.2, 0.96)
		card.position = Vector2(x, 230)
		card.size = Vector2(280, 300)
		choice_root.add_child(card)

		var edge := ColorRect.new()
		edge.color = UI.C_BLUE
		edge.position = Vector2(x, 230)
		edge.size = Vector2(280, 4)
		choice_root.add_child(edge)

		var name_lbl := UI.label(t["name"], 30, UI.C_TEXT)
		name_lbl.position = Vector2(x, 268)
		name_lbl.size = Vector2(280, 40)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		choice_root.add_child(name_lbl)

		var desc_lbl := UI.label(t["desc"], 22, UI.C_GREEN)
		desc_lbl.position = Vector2(x + 20, 330)
		desc_lbl.size = Vector2(240, 120)
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		choice_root.add_child(desc_lbl)

		var pick_lbl := UI.label("选择", 24, UI.C_GOLD)
		pick_lbl.position = Vector2(x, 470)
		pick_lbl.size = Vector2(280, 34)
		pick_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		choice_root.add_child(pick_lbl)

	_make_click_through(choice_root)

func _unhandled_input(event: InputEvent) -> void:
	if not is_choosing:
		return
	var pos := Vector2.ZERO
	var clicked := false
	if event is InputEventScreenTouch and event.pressed:
		pos = event.position
		clicked = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
		clicked = true
	if not clicked:
		return

	for i in range(3):
		var rect := Rect2(Vector2(190.0 + 310.0 * float(i), 230.0), Vector2(280, 300))
		if rect.has_point(pos):
			var pick = _last_picks[i] if i < _last_picks.size() else null
			if pick != null:
				player.apply_talent(pick)
			close_choices()
			return

var _last_picks: Array = []

func close_choices() -> void:
	is_choosing = false
	is_paused = false
	if choice_layer != null and is_instance_valid(choice_layer):
		choice_layer.queue_free()
		choice_layer = null
	if player.pending_choices > 0:
		_open_choices()

func add_kill(score_add: int, coin_add: int) -> void:
	kills += 1
	score += score_add

func add_coin(amount: int) -> void:
	coins += amount
	score += amount * 2

func spawn_popup(text: String, pos: Vector2, color: Color, size: int) -> void:
	var p = POPUP_SCRIPT.new()
	p.text = text
	p.tint = color
	p.font_size = size
	p.position = pos
	add_child(p)

func spawn_bolt(from_pos: Vector2, to_pos: Vector2) -> void:
	var b = BOLT_SCRIPT.new()
	b.from_pos = from_pos
	b.to_pos = to_pos
	b.position = Vector2.ZERO
	add_child(b)

func _on_player_died() -> void:
	is_over = true
	is_choosing = false
	is_paused = false
	if choice_layer != null and is_instance_valid(choice_layer):
		choice_layer.queue_free()
		choice_layer = null

	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.size = VIEW
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.05, 0.78)
	dim.size = VIEW
	root.add_child(dim)

	var t1 := UI.label("你倒下了", 46, UI.C_RED)
	t1.position = Vector2(0, 200)
	t1.size = Vector2(VIEW.x, 60)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(t1)

	var t2 := UI.label("击杀 %d    分数 %d    存活 %d 秒" % [kills, score, int(time_alive)], 26, UI.C_TEXT)
	t2.position = Vector2(0, 290)
	t2.size = Vector2(VIEW.x, 40)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(t2)

	var t3 := UI.label("点击屏幕重新开始", 24, UI.C_GOLD)
	t3.position = Vector2(0, 380)
	t3.size = Vector2(VIEW.x, 36)
	t3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(t3)

func _input(event: InputEvent) -> void:
	if not is_over:
		return
	var clicked := false
	if event is InputEventScreenTouch and event.pressed:
		clicked = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked = true
	if clicked:
		get_tree().reload_current_scene()
