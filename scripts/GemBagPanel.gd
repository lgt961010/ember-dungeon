extends Control

## GemBagPanel: 宝石背包（v13）。所有技能石一览：已拥有可一键装备 / 卸下，
## 未拥有的提示去宝石商人购买。纯粹换装，不花金币。

const UI := preload("res://scripts/Ui.gd")
const SKIN := preload("res://scripts/Skin.gd")
const GEMS := preload("res://scripts/Gems.gd")

const CLOSE_RECT := Rect2(1108, 26, 140, 46)
const TAB_RECTS := [
	Rect2(700, 104, 150, 36),
	Rect2(860, 104, 150, 36),
	Rect2(1020, 104, 150, 36),
]
const TABS := ["主动技能", "辅助石", "战术石"]
const COLS := 6
const GX0 := 46.0
const GY0 := 172.0
const CW := 196.0
const CH := 100.0
const GAPX := 8.0
const GAPY := 10.0
const BULK_RECT := Rect2(40, 610, 300, 50)

var game = null
var player = null
var tab := 0
var flash := ""
var flash_t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	queue_redraw()

func refresh() -> void:
	queue_redraw()

func _process(delta: float) -> void:
	if flash_t > 0.0:
		flash_t = maxf(0.0, flash_t - delta)
		queue_redraw()

# ---------------------------------------------------------------- data

func _say(msg: String) -> void:
	flash = msg
	flash_t = 2.6
	queue_redraw()

func _save() -> void:
	if game != null and game.has_method("save_now"):
		game.save_now()

func _gold() -> int:
	if game == null or game.data == null:
		return 0
	return int(game.data.get("gold", 0))

func _gem_lv() -> int:
	if player == null:
		return 1
	return int(player.gem_level)

## 未拥有的宝石：在背包里直接买下（扣金币），买成功返回 true。金币不够时给明确提示。
func _try_buy(id: String) -> bool:
	var cost: int = GEMS.price_of(id, _gem_lv())
	if _gold() < cost:
		_say("金币不够：%s 要 %d 金（现有 %d）" % [GEMS.gem_name(id), cost, _gold()])
		return false
	game.data["gold"] = _gold() - cost
	return true

## 买下后记录的拥有列表（按宝石类型分到对应数组）
func _own_list(id: String) -> Array:
	if GEMS.ACTIVE.has(id):
		return player.owned_actives
	if GEMS.SUPPORT.has(id):
		return player.owned_supports
	if GEMS.AURA.has(id):
		return player.owned_auras
	if GEMS.CURSE.has(id):
		return player.owned_curses
	return player.owned_summons

func _ids() -> Array:
	if tab == 0:
		return GEMS.ACTIVE_ORDER
	if tab == 1:
		return GEMS.SUPPORT_ORDER
	var out: Array = []
	out.append_array(GEMS.AURA_ORDER)
	out.append_array(GEMS.CURSE_ORDER)
	out.append_array(GEMS.SUMMON_ORDER)
	return out

func _card_rect(i: int) -> Rect2:
	var col := i % COLS
	var row := i / COLS
	return Rect2(Vector2(GX0 + float(col) * (CW + GAPX), GY0 + float(row) * (CH + GAPY)), Vector2(CW, CH))

func _owned_count() -> int:
	if player == null:
		return 0
	return player.owned_actives.size() + player.owned_supports.size() + player.owned_auras.size() + player.owned_curses.size() + player.owned_summons.size()

func _reserve_sum() -> float:
	if player == null:
		return 0.0
	var r := 0.0
	for a in player.auras:
		r += GEMS.aura_reserve(str(a))
	return r

# ---------------------------------------------------------------- actions

func _equip_active(id: String) -> void:
	if player == null:
		return
	var bought := false
	if not player.owned_actives.has(id):
		if not _try_buy(id):
			return
		player.owned_actives.append(id)
		bought = true
	if str(player.active_skill) == id:
		_save()
		_say("已经在用 %s" % GEMS.active_name(id))
		return
	var keep: Array = []
	for s in player.supports:
		if GEMS.fits(id, str(s)):
			keep.append(s)
	var dropped: int = player.supports.size() - keep.size()
	player.supports = keep
	player.active_skill = id
	game.data["active_skill"] = id
	game.data["supports"] = player.supports
	_save()
	var msg := ("买下并装上 " if bought else "主技能 → ") + GEMS.active_name(id)
	if dropped > 0:
		msg += "（%d 颗不兼容辅助卸下）" % dropped
	_say(msg)

func _toggle_support(id: String) -> void:
	if player == null:
		return
	if not player.owned_supports.has(id):
		if player.supports.size() >= GEMS.MAX_SUPPORTS:
			_say("辅助槽已满（%d 个）：先点一颗已装入的卸下，再买新的" % GEMS.MAX_SUPPORTS)
			return
		if not GEMS.fits(str(player.active_skill), id):
			_say("%s 不适合 %s，换主技能再买" % [GEMS.support_name(id), GEMS.active_name(player.active_skill)])
			return
		if not _try_buy(id):
			return
		player.owned_supports.append(id)
		var r0: Dictionary = player.equip_support(id)
		game.data["supports"] = player.supports
		_save()
		_say(("买下并装入 " if bool(r0["ok"]) else "买下 %s，但没装上：" % GEMS.support_name(id)) + str(r0["msg"]))
		return
	if player.supports.has(id):
		var res: Dictionary = player.unequip_support(id)
		game.data["supports"] = player.supports
		_save()
		_say(str(res["msg"]))
		return
	var res2: Dictionary = player.equip_support(id)
	if bool(res2["ok"]):
		game.data["supports"] = player.supports
		_save()
	_say(str(res2["msg"]))

func _toggle_tactical(id: String) -> void:
	if player == null:
		return
	if GEMS.AURA.has(id):
		if player.auras.has(id):
			player.auras.erase(id)
			game.data["auras"] = player.auras
			_save()
			_say("关闭 %s，魔力回归" % GEMS.aura_name(id))
			return
		var owned_a: bool = player.owned_auras.has(id)
		if _reserve_sum() + GEMS.aura_reserve(id) > 0.72:
			_say("魔力保留不够（已占 %d%%），先关一个光环" % int(round(_reserve_sum() * 100.0)))
			return
		if not owned_a:
			if not _try_buy(id):
				return
			player.owned_auras.append(id)
		player.auras.append(id)
		game.data["auras"] = player.auras
		_save()
		_say(("买下并开启 " if not owned_a else "开启 ") + "%s，保留 %d%% 魔力" % [GEMS.aura_name(id), int(round(GEMS.aura_reserve(id) * 100.0))])
		return

	if GEMS.CURSE.has(id):
		if player.equipped_curses.has(id):
			player.equipped_curses.erase(id)
			game.data["equipped_curses"] = player.equipped_curses
			_save()
			_say("卸下诅咒 %s" % GEMS.curse_name(id))
			return
		var owned_c: bool = player.owned_curses.has(id)
		if player.equipped_curses.size() >= GEMS.MAX_CURSES:
			_say("诅咒位已满（%d 个），先点已装备的卸一个" % GEMS.MAX_CURSES)
			return
		if not owned_c:
			if not _try_buy(id):
				return
			player.owned_curses.append(id)
		player.equipped_curses.append(id)
		game.data["equipped_curses"] = player.equipped_curses
		_save()
		_say(("买下并装备 " if not owned_c else "装备 ") + "诅咒 %s" % GEMS.curse_name(id))
		return

	if player.equipped_summons.has(id):
		player.equipped_summons.erase(id)
		game.data["equipped_summons"] = player.equipped_summons
		_save()
		_say("收起 %s" % GEMS.summon_name(id))
		return
	var owned_s: bool = player.owned_summons.has(id)
	if player.equipped_summons.size() >= GEMS.MAX_SUMMONS:
		_say("随从位已满（%d 个），先点已召唤的收一个" % GEMS.MAX_SUMMONS)
		return
	if not owned_s:
		if not _try_buy(id):
			return
		player.owned_summons.append(id)
	player.equipped_summons.append(id)
	game.data["equipped_summons"] = player.equipped_summons
	_save()
	_say(("买下并召唤 " if not owned_s else "装备召唤 ") + GEMS.summon_name(id))

func _bulk_clear() -> void:
	if player == null:
		return
	if tab < 2:
		player.supports = []
		game.data["supports"] = []
		_save()
		_say("辅助全部卸下（宝石还在背包）")
		return
	player.auras = []
	player.equipped_curses = []
	player.equipped_summons = []
	game.data["auras"] = []
	game.data["equipped_curses"] = []
	game.data["equipped_summons"] = []
	_save()
	_say("光环、诅咒、随从全部收起")

# ---------------------------------------------------------------- input

func _gui_input(event: InputEvent) -> void:

	# 手机上一次手指点击会同时产生“触摸事件”和一颗系统合成的鼠标事件，两者都送到这里。
	# 辅助石 / 战术石是“切换”语义，处理两次就会装上又立刻卸下，所以要严格只吃一份：
	# 统一只认鼠标事件（桌面鼠标 + 系统为触摸合成的鼠标），丢弃原生触摸事件。
	if event is InputEventScreenTouch:
		return
	var pressed := false
	var pos := Vector2.ZERO
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		pos = make_input_local(event).position
	elif event is InputEventScreenTouch:
		pressed = event.pressed
		pos = make_input_local(event).position
	if not pressed:
		return
	if CLOSE_RECT.has_point(pos):
		if game != null and game.has_method("close_gem_bag"):
			game.close_gem_bag()
		return
	for i in range(TAB_RECTS.size()):
		if TAB_RECTS[i].has_point(pos):
			tab = i
			queue_redraw()
			return
	if BULK_RECT.has_point(pos):
		_bulk_clear()
		return

	var ids := _ids()
	for i in range(ids.size()):
		if _card_rect(i).has_point(pos):
			var id := str(ids[i])
			if tab == 0:
				_equip_active(id)
			elif tab == 1:
				_toggle_support(id)
			else:
				_toggle_tactical(id)
			return

# ---------------------------------------------------------------- draw

func _draw() -> void:
	SKIN.backdrop(self, Rect2(Vector2.ZERO, Vector2(1280, 720)))
	SKIN.grid(self, Rect2(Vector2.ZERO, Vector2(1280, 720)), 64.0, Color(0.09, 0.14, 0.24, 0.20))
	SKIN.glow(self, Vector2(1180, 20), 320.0, Color(0.16, 0.44, 0.90))
	SKIN.glow(self, Vector2(50, 710), 320.0, Color(0.44, 0.20, 0.62))
	# 背景光晕
	draw_circle(Vector2(1120, 120), 260.0, Color(0.16, 0.42, 0.85, 0.10))
	draw_circle(Vector2(160, 640), 240.0, Color(0.42, 0.24, 0.86, 0.08))

	draw_string(UI.FONT, Vector2(40, 62), "宝石背包", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, UI.C_GOLD)
	var sub := "已拥有 %d 颗　·　已拥有的点一下装备 / 卸下　·　未拥有的点一下花金币买下" % _owned_count()
	draw_string(UI.FONT, Vector2(40, 94), sub, HORIZONTAL_ALIGNMENT_LEFT, 640, 15, UI.C_DIM)
	if player != null:
		var line2 := "金币 %d　·　魔力保留 %d%%　·　诅咒 %d/%d　·　随从 %d/%d　·　辅助 %d/%d" % [
			_gold(),
			int(round(_reserve_sum() * 100.0)),
			player.equipped_curses.size(), GEMS.MAX_CURSES,
			player.equipped_summons.size(), GEMS.MAX_SUMMONS,
			player.supports.size(), GEMS.MAX_SUPPORTS,
		]
		draw_string(UI.FONT, Vector2(672, 94), line2, HORIZONTAL_ALIGNMENT_LEFT, 600, 14, UI.C_BLUE)

	for i in range(TAB_RECTS.size()):
		var r: Rect2 = TAB_RECTS[i]
		var on := i == tab
		draw_rect(r, Color(0.12, 0.24, 0.42, 0.95) if on else Color(0.08, 0.14, 0.24, 0.9))
		draw_rect(r, UI.C_BLUE if on else Color(0.30, 0.45, 0.62, 0.8), false, 2.0)
		draw_string(UI.FONT, r.position + Vector2(0, 25), TABS[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 17, UI.C_TEXT if on else UI.C_DIM)

	# 当前主技能的品质词条（仿 PoE：品质越高这句加成就越大）
	if player != null:
		var qi := GEMS.quality_info(str(player.active_skill), int(player.gem_quality))
		var qtxt := "品质 %d%%　%s" % [int(player.gem_quality), str(qi["text"])]
		if int(player.gem_quality) >= 20:
			qtxt += "　·　" + GEMS.quality_max_bonus(str(player.active_skill))
		draw_string(UI.FONT, Vector2(40, 126), "%s：%s" % [GEMS.active_name(player.active_skill), qtxt], HORIZONTAL_ALIGNMENT_LEFT, 620, 14, UI.C_GOLD)

	var ids := _ids()
	for i in range(ids.size()):
		_draw_card(i, str(ids[i]))

	# 底部批量按钮
		SKIN.slab(self, BULK_RECT, 9.0, Color(0.10, 0.18, 0.30, 0.95), Color(0.55, 0.40, 0.85, 0.85), 2.0)
	draw_string(UI.FONT, BULK_RECT.position + Vector2(0, 32), "卸下全部辅助" if tab < 2 else "收起全部战术石", HORIZONTAL_ALIGNMENT_CENTER, BULK_RECT.size.x, 19, UI.C_TEXT)

	if flash_t > 0.0:
		draw_rect(Rect2(360, 600, 880, 62), Color(0.10, 0.26, 0.42, 0.96))
		draw_rect(Rect2(360, 600, 880, 62), Color(0.45, 0.85, 1.0, 0.75), false, 2.0)
		draw_string(UI.FONT, Vector2(372, 640), flash, HORIZONTAL_ALIGNMENT_CENTER, 856, 23, Color(0.62, 1.0, 0.78))

func _draw_card(i: int, id: String) -> void:
	var rect := _card_rect(i)
	var col := Color(0.45, 0.62, 0.85)
	var title := ""
	var sub := ""
	var state := ""
	var scol := UI.C_DIM
	var hot := false

	if tab == 0:
		col = GEMS.element_color(GEMS.active_element(id))
		title = GEMS.active_name(id)
		sub = GEMS.active_line(id)
		if player != null and str(player.active_skill) == id:
			state = "装备中"
			scol = UI.C_GREEN
			hot = true
		elif player != null and player.owned_actives.has(id):
			state = "已拥有 · 点击装备"
			scol = UI.C_BLUE
		else:
			state = "点击买下 %d 金" % GEMS.price_of(id, _gem_lv())
			scol = Color(0.55, 0.58, 0.64)
	elif tab == 1:
		col = GEMS.support_color(id)
		title = GEMS.support_name(id)
		sub = "需求 " + GEMS.need_cn(id)
		if player != null and player.supports.has(id):
			state = "已装入"
			scol = UI.C_GREEN
			hot = true
		elif player != null and player.owned_supports.has(id):
			state = "已拥有 · 点击装入"
			scol = UI.C_BLUE
		else:
			state = "点击买下 %d 金" % GEMS.price_of(id, _gem_lv())
			scol = Color(0.55, 0.58, 0.64)
	elif GEMS.AURA.has(id):
		col = GEMS.aura_color(id)
		title = GEMS.aura_name(id)
		sub = "保留 %d%% 魔力" % int(round(GEMS.aura_reserve(id) * 100.0))
		if player != null and player.auras.has(id):
			state = "开启中"
			scol = UI.C_GREEN
			hot = true
		elif player != null and player.owned_auras.has(id):
			state = "已拥有 · 点击开启"
			scol = UI.C_BLUE
		else:
			state = "点击买下 %d 金" % GEMS.price_of(id, _gem_lv())
			scol = Color(0.55, 0.58, 0.64)
	elif GEMS.CURSE.has(id):
		col = GEMS.curse_color(id)
		title = GEMS.curse_name(id)
		sub = "半径 260 · 8 秒"
		if player != null and player.equipped_curses.has(id):
			state = "装备中"
			scol = UI.C_GREEN
			hot = true
		elif player != null and player.owned_curses.has(id):
			state = "已拥有 · 点击装备"
			scol = UI.C_BLUE
		else:
			state = "点击买下 %d 金" % GEMS.price_of(id, _gem_lv())
			scol = Color(0.55, 0.58, 0.64)
	else:
		col = GEMS.summon_color(id)
		title = GEMS.summon_name(id)
		var cfg: Dictionary = GEMS.SUMMON.get(id, {})
		sub = "生命 %d · 伤害 %d" % [int(cfg.get("hp", 0)), int(cfg.get("dmg", 0))]
		if player != null and player.equipped_summons.has(id):
			state = "装备中"
			scol = UI.C_GREEN
			hot = true
		elif player != null and player.owned_summons.has(id):
			state = "已拥有 · 点击装备"
			scol = UI.C_BLUE
		else:
			state = "点击买下 %d 金" % GEMS.price_of(id, _gem_lv())
			scol = Color(0.55, 0.58, 0.64)

		SKIN.slab(self, rect, 9.0, Color(0.06, 0.12, 0.20, 0.95), col if hot else Color(col.r, col.g, col.b, 0.55), 2.0 if hot else 1.0)
	draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), Color(col.r, col.g, col.b, 0.95))

	draw_string(UI.FONT, Vector2(rect.position.x + 14, rect.position.y + 26), title, HORIZONTAL_ALIGNMENT_LEFT, 170, 17, UI.C_TEXT)
	draw_string(UI.FONT, Vector2(rect.position.x + 14, rect.position.y + 47), sub, HORIZONTAL_ALIGNMENT_LEFT, 175, 12, Color(col.r, col.g, col.b, 0.95))
	draw_string(UI.FONT, Vector2(rect.position.x + 14, rect.position.y + 66), GEMS.active_desc(id) if tab == 0 else (GEMS.support_desc(id) if tab == 1 else (GEMS.aura_desc(id) if GEMS.AURA.has(id) else (GEMS.curse_desc(id) if GEMS.CURSE.has(id) else GEMS.summon_desc(id)))), HORIZONTAL_ALIGNMENT_LEFT, 172, 11, UI.C_DIM)
	draw_string(UI.FONT, Vector2(rect.position.x + 14, rect.position.y + 86), state, HORIZONTAL_ALIGNMENT_LEFT, 175, 12, scol)
