extends Control

## GemShopPanel: the gem merchant (v12). Three tabs:
##   主动技能 — buy / equip the main active skill
##   辅助石   — buy supports and socket / unsocket them
##   战术石   — auras (toggle, costs reserved mana), curses (auto-cast), summons

const UI := preload("res://scripts/Ui.gd")
const SKIN := preload("res://scripts/Skin.gd")
const GEMS := preload("res://scripts/Gems.gd")

const CLOSE_RECT := Rect2(1108, 26, 140, 46)
const LEFT_X := 40.0
const RIGHT_X := 660.0
const CARD_W := 580.0
const BIG_H := 94.0
const SMALL_H := 72.0
const CARD_Y0 := 176.0
const ROWS_BIG := 4
const ROWS_SMALL := 5
const REFRESH_RECT := Rect2(40, 612, 260, 54)
const UNEQUIP_ALL := Rect2(320, 612, 260, 54)
const REFRESH_COST := 50
const TAB_RECTS := [
	Rect2(700, 104, 150, 36),
	Rect2(860, 104, 150, 36),
	Rect2(1020, 104, 150, 36),
]
const TABS := ["主动技能", "辅助石", "战术石"]

var game = null
var player = null
var tab := 0
var actives: Array = []
var supports: Array = []
var aura_shelf: Array = []
var curse_shelf: Array = []
var summon_shelf: Array = []
var flash := ""
var flash_t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	_reroll()
	queue_redraw()

func refresh() -> void:
	if actives.is_empty():
		_reroll()
	queue_redraw()

func _process(delta: float) -> void:
	if flash_t > 0.0:
		flash_t = maxf(0.0, flash_t - delta)
		queue_redraw()

func _reroll() -> void:
	actives = []
	var guard := 0
	while actives.size() < ROWS_BIG and guard < 400:
		guard += 1
		var id: String = GEMS.random_active()
		if not actives.has(id):
			actives.append(id)
	supports = []
	guard = 0
	while supports.size() < ROWS_BIG and guard < 400:
		guard += 1
		var sid: String = GEMS.random_support()
		if not supports.has(sid):
			supports.append(sid)
	aura_shelf = GEMS.AURA_ORDER.duplicate()
	curse_shelf = GEMS.CURSE_ORDER.duplicate()
	summon_shelf = GEMS.SUMMON_ORDER.duplicate()

# ---------------------------------------------------------------- data

func _gold() -> int:
	if game == null:
		return 0
	return int(game.data.get("gold", 0))

func _owned_actives() -> Array:
	if player == null:
		return ["bolt"]
	return player.owned_actives

func _owned_supports() -> Array:
	if player == null:
		return []
	return player.owned_supports

func _lvl() -> int:
	if player == null:
		return 1
	return int(player.gem_level)

func _price_active(_id: String) -> int:
	return 120 + 20 * (_lvl() - 1)

func _price_support(_id: String) -> int:
	return 70 + 12 * (_lvl() - 1)

func _price_aura(_id: String) -> int:
	return 200 + 16 * (_lvl() - 1)

func _price_curse(_id: String) -> int:
	return 180 + 16 * (_lvl() - 1)

func _price_summon(_id: String) -> int:
	return 240 + 22 * (_lvl() - 1)

func _say(msg: String) -> void:
	flash = msg
	flash_t = 2.4
	queue_redraw()

func _save() -> void:
	if game != null and game.has_method("save_now"):
		game.save_now()

func _reserve_sum() -> float:
	if player == null:
		return 0.0
	var r := 0.0
	for a in player.auras:
		r += GEMS.aura_reserve(str(a))
	return r

# ---------------------------------------------------------------- actions

func _buy_or_equip_active(id: String) -> void:
	var owned := _owned_actives()
	if owned.has(id):
		if player == null:
			return
		if str(player.active_skill) == id:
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
		var msg := "主技能 → %s" % GEMS.active_name(id)
		if dropped > 0:
			msg += "（%d 颗不兼容辅助卸下）" % dropped
		_say(msg)
		return

	var cost := _price_active(id)
	if _gold() < cost:
		_say("金币不够，需要 %d" % cost)
		return
	game.data["gold"] = _gold() - cost
	owned.append(id)
	if player != null:
		var keep2: Array = []
		for s in player.supports:
			if GEMS.fits(id, str(s)):
				keep2.append(s)
		player.supports = keep2
		player.active_skill = id
		game.data["active_skill"] = id
		game.data["supports"] = player.supports
	_save()
	_say("买下 %s，已装备" % GEMS.active_name(id))

func _buy_or_socket_support(id: String) -> void:
	var owned := _owned_supports()
	if not owned.has(id):
		var cost := _price_support(id)
		if _gold() < cost:
			_say("金币不够，需要 %d" % cost)
			return
		game.data["gold"] = _gold() - cost
		owned.append(id)
		_save()
		_say("买下辅助 %s（再点一次装进槽）" % GEMS.support_name(id))
		return

	if player == null:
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

func _toggle_aura(id: String) -> void:
	if player == null:
		return
	if not player.owned_auras.has(id):
		var cost := _price_aura(id)
		if _gold() < cost:
			_say("金币不够，需要 %d" % cost)
			return
		game.data["gold"] = _gold() - cost
		player.owned_auras.append(id)
		_save()
		_say("买下光环 %s（再点一次开启）" % GEMS.aura_name(id))
		return
	if player.auras.has(id):
		player.auras.erase(id)
		game.data["auras"] = player.auras
		_save()
		_say("关闭 %s，魔力回归" % GEMS.aura_name(id))
		return
	var after: float = _reserve_sum() + GEMS.aura_reserve(id)
	if after > 0.72:
		_say("魔力保留不够（已占 %d%%），先关一个" % int(round(_reserve_sum() * 100.0)))
		return
	player.auras.append(id)
	game.data["auras"] = player.auras
	_save()
	_say("开启 %s，保留 %d%% 魔力" % [GEMS.aura_name(id), int(round(GEMS.aura_reserve(id) * 100.0))])

func _toggle_curse(id: String) -> void:
	if player == null:
		return
	if not player.owned_curses.has(id):
		var cost := _price_curse(id)
		if _gold() < cost:
			_say("金币不够，需要 %d" % cost)
			return
		game.data["gold"] = _gold() - cost
		player.owned_curses.append(id)
		_save()
		_say("买下诅咒 %s（再点一次装备）" % GEMS.curse_name(id))
		return
	if player.equipped_curses.has(id):
		player.equipped_curses.erase(id)
		game.data["equipped_curses"] = player.equipped_curses
		_save()
		_say("卸下诅咒 %s" % GEMS.curse_name(id))
		return
	if player.equipped_curses.size() >= GEMS.MAX_CURSES:
		_say("最多同时带 %d 个诅咒" % GEMS.MAX_CURSES)
		return
	player.equipped_curses.append(id)
	game.data["equipped_curses"] = player.equipped_curses
	_save()
	_say("装备诅咒 %s，局内每 4.5 秒自动释放" % GEMS.curse_name(id))

func _toggle_summon(id: String) -> void:
	if player == null:
		return
	if not player.owned_summons.has(id):
		var cost := _price_summon(id)
		if _gold() < cost:
			_say("金币不够，需要 %d" % cost)
			return
		game.data["gold"] = _gold() - cost
		player.owned_summons.append(id)
		_save()
		_say("买下召唤 %s（再点一次装备）" % GEMS.summon_name(id))
		return
	if player.equipped_summons.has(id):
		player.equipped_summons.erase(id)
		game.data["equipped_summons"] = player.equipped_summons
		_save()
		_say("收起 %s" % GEMS.summon_name(id))
		return
	if player.equipped_summons.size() >= GEMS.MAX_SUMMONS:
		_say("随从位已满（%d 个）" % GEMS.MAX_SUMMONS)
		return
	player.equipped_summons.append(id)
	game.data["equipped_summons"] = player.equipped_summons
	_save()
	_say("装备召唤 %s，进图自动跟随" % GEMS.summon_name(id))

func _refresh_shelf() -> void:
	if _gold() < REFRESH_COST:
		_say("刷新要 %d 金币" % REFRESH_COST)
		return
	game.data["gold"] = _gold() - REFRESH_COST
	_save()
	_reroll()
	_say("货架已刷新")

func _unequip_all() -> void:
	if player == null:
		return
	if tab == 0:
		player.supports = []
		game.data["supports"] = []
		_say("全部辅助已卸下（宝石留在库存）")
	elif tab == 1:
		player.auras = []
		game.data["auras"] = []
		_say("全部光环已关闭")
	else:
		player.equipped_curses = []
		player.equipped_summons = []
		game.data["equipped_curses"] = []
		game.data["equipped_summons"] = []
		_say("诅咒与随从全部收起")
	_save()

# ---------------------------------------------------------------- layout

func _row_h() -> float:
	if tab == 0:
		return BIG_H
	if tab == 2:
		return 78.0
	return SMALL_H

func _card_rect(side: int, i: int) -> Rect2:
	var x: float = LEFT_X if side == 0 else RIGHT_X
	var h := _row_h()
	return Rect2(Vector2(x, CARD_Y0 + float(i) * (h + 4.0)), Vector2(CARD_W, h))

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
		if game != null and game.has_method("close_gem_shop"):
			game.close_gem_shop()
		return
	for i in range(TAB_RECTS.size()):
		if TAB_RECTS[i].has_point(pos):
			tab = i
			flash = ""
			flash_t = 0.0
			queue_redraw()
			return
	if REFRESH_RECT.has_point(pos):
		_refresh_shelf()
		return
	if UNEQUIP_ALL.has_point(pos):
		_unequip_all()
		return

	if tab == 0:
		for i in range(actives.size()):
			if _card_rect(0, i).has_point(pos):
				_buy_or_equip_active(str(actives[i]))
				return
		for i in range(supports.size()):
			if _card_rect(1, i).has_point(pos):
				_buy_or_socket_support(str(supports[i]))
				return
	elif tab == 1:
		for i in range(aura_shelf.size()):
			if _card_rect(0, i).has_point(pos):
				_toggle_aura(str(aura_shelf[i]))
				return
		for i in range(curse_shelf.size()):
			if _card_rect(1, i).has_point(pos):
				_toggle_curse(str(curse_shelf[i]))
				return
	else:
		for i in range(summon_shelf.size()):
			if _card_rect(0, i).has_point(pos):
				_toggle_summon(str(summon_shelf[i]))
				return

# ---------------------------------------------------------------- draw

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.025, 0.035, 0.06, 0.98))
	draw_rect(Rect2(20, 20, 1240, 680), Color(0.05, 0.08, 0.14, 0.95))
	draw_rect(Rect2(20, 20, 1240, 680), Color(0.30, 0.55, 0.85, 0.7), false, 2.0)

	draw_string(UI.FONT, Vector2(44, 72), "技能宝石商人", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, UI.C_GOLD)
	draw_string(UI.FONT, Vector2(44, 96), "金币 %d　·　点卡片买下，已拥有的再点一次装备／卸下" % _gold(), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UI.C_DIM)

	for i in range(TAB_RECTS.size()):
		var r: Rect2 = TAB_RECTS[i]
		var on: bool = tab == i
		draw_rect(r, Color(0.10, 0.18, 0.30, 0.95) if on else Color(0.07, 0.11, 0.18, 0.9))
		draw_rect(r, Color(1.0, 0.82, 0.32, 0.95) if on else Color(0.32, 0.45, 0.62, 0.7), false, 2.0)
		draw_string(UI.FONT, Vector2(r.position.x, r.position.y + 25), TABS[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, UI.C_TEXT)

	var line := ""
	if tab == 0:
		line = "主技能 %s　·　连接槽 %d/%d　%s" % [GEMS.active_name(_cur_active()), _socket_count(), GEMS.MAX_SUPPORTS, _socket_names()]
	elif tab == 1:
		line = "光环 %d 个　·　魔力保留 %d%%　·　诅咒 %d/%d" % [
			player.auras.size() if player != null else 0,
			int(round(_reserve_sum() * 100.0)),
			player.equipped_curses.size() if player != null else 0, GEMS.MAX_CURSES]
	else:
		line = "随从 %d/%d　·　%s" % [
			player.equipped_summons.size() if player != null else 0, GEMS.MAX_SUMMONS, _summon_names()]
	draw_string(UI.FONT, Vector2(44, 168), line, HORIZONTAL_ALIGNMENT_LEFT, 1200, 17, UI.C_BLUE)

	if tab == 0:
		for i in range(actives.size()):
			_draw_active_card(i)
		for i in range(supports.size()):
			_draw_support_card(i)
	elif tab == 1:
		for i in range(aura_shelf.size()):
			_draw_aura_card(i)
		for i in range(curse_shelf.size()):
			_draw_curse_card(i)
		draw_string(UI.FONT, Vector2(RIGHT_X + 16, CARD_Y0 + 4.0 * (SMALL_H + 6.0) + 20.0), "诅咒局内自动释放，不用按键", HORIZONTAL_ALIGNMENT_LEFT, 540, 15, UI.C_DIM)
	else:
		for i in range(summon_shelf.size()):
			_draw_summon_card(i)
		_draw_summon_help()

		SKIN.slab(self, REFRESH_RECT, 9.0, Color(0.10, 0.16, 0.26, 0.95), Color(0.45, 0.70, 1.0, 0.7), 2.0)
	draw_string(UI.FONT, Vector2(REFRESH_RECT.position.x, REFRESH_RECT.position.y + 35), "刷新货架 %d 金" % REFRESH_COST, HORIZONTAL_ALIGNMENT_CENTER, REFRESH_RECT.size.x, 18, UI.C_TEXT)

	SKIN.slab(self, UNEQUIP_ALL, 9.0, Color(0.12, 0.12, 0.18, 0.95), Color(0.75, 0.55, 1.0, 0.65), 2.0)
	var off_txt := "全部卸下辅助"
	if tab == 1:
		off_txt = "关闭所有光环"
	elif tab == 2:
		off_txt = "收起所有随从"
	draw_string(UI.FONT, Vector2(UNEQUIP_ALL.position.x, UNEQUIP_ALL.position.y + 35), off_txt, HORIZONTAL_ALIGNMENT_CENTER, UNEQUIP_ALL.size.x, 18, UI.C_TEXT)

	var note := "同一颗宝石可反复装卸，换主技能不兼容的会自动卸下"
	if tab == 1:
		note = "光环占 20~30% 最大魔力，总保留不超过 72%"
	elif tab == 2:
		note = "随从死了会自动补，最多同时带 3 个"
	draw_string(UI.FONT, Vector2(604, 646), note, HORIZONTAL_ALIGNMENT_LEFT, 620, 15, UI.C_DIM)

	SKIN.slab(self, CLOSE_RECT, 9.0, Color(0.10, 0.16, 0.28, 0.95), Color(0.35, 0.65, 1.0, 0.6), 2.0)
	draw_string(UI.FONT, Vector2(CLOSE_RECT.position.x, CLOSE_RECT.position.y + 31), "关闭", HORIZONTAL_ALIGNMENT_CENTER, CLOSE_RECT.size.x, 20, UI.C_TEXT)

	if flash_t > 0.0 and flash != "":
		draw_rect(Rect2(40, 574, 1200, 30), Color(0.10, 0.20, 0.32, 0.92))
		draw_string(UI.FONT, Vector2(40, 595), flash, HORIZONTAL_ALIGNMENT_CENTER, 1200, 17, UI.C_GREEN)

func _cur_active() -> String:
	if player == null:
		return GEMS.START_SKILL
	return str(player.active_skill)

func _socket_count() -> int:
	if player == null:
		return 0
	return player.supports.size()

func _socket_names() -> String:
	if player == null or player.supports.is_empty():
		return "空"
	var names: Array = []
	for s in player.supports:
		names.append(GEMS.support_name(str(s)))
	return "·".join(names)

func _summon_names() -> String:
	if player == null or player.equipped_summons.is_empty():
		return "空"
	var names2: Array = []
	for s in player.equipped_summons:
		names2.append(GEMS.summon_name(str(s)))
	return "·".join(names2)

func _card_shell(rect: Rect2, col: Color, on: bool) -> void:
	SKIN.slab(self, rect, 9.0, Color(0.07, 0.11, 0.18, 0.96), Color(col.r, col.g, col.b, 0.85 if on else 0.42), 2.0)
	draw_rect(Rect2(rect.position, Vector2(5, rect.size.y)), col)

func _draw_active_card(i: int) -> void:
	var id: String = str(actives[i])
	var rect := _card_rect(0, i)
	var owned: bool = _owned_actives().has(id)
	var cur: bool = id == _cur_active()
	var col: Color = GEMS.element_color(GEMS.active_element(id))
	_card_shell(rect, col, cur)

	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 30), GEMS.active_name(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UI.C_TEXT)
	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 55), GEMS.active_line(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(col.r, col.g, col.b, 0.95))
	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 80), GEMS.active_desc(id), HORIZONTAL_ALIGNMENT_LEFT, 400, 14, UI.C_DIM)

	var right := ""
	var rc := UI.C_GOLD
	if cur:
		right = "装备中"
		rc = UI.C_GREEN
	elif owned:
		right = "已拥有 · 点击装备"
		rc = UI.C_BLUE
	else:
		right = "%d 金" % _price_active(id)
		rc = UI.C_GOLD if _gold() >= _price_active(id) else UI.C_RED
	draw_string(UI.FONT, Vector2(rect.position.x + rect.size.x - 210, rect.position.y + 36), right, HORIZONTAL_ALIGNMENT_RIGHT, 190, 17, rc)

func _draw_support_card(i: int) -> void:
	var id: String = str(supports[i])
	var rect := _card_rect(1, i)
	var owned: bool = _owned_supports().has(id)
	var socketed: bool = player != null and player.supports.has(id)
	var col: Color = GEMS.support_color(id)
	_card_shell(rect, col, socketed)

	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 30), GEMS.support_name(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UI.C_TEXT)
	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 55), "需求 " + GEMS.need_cn(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(col.r, col.g, col.b, 0.95))
	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 80), GEMS.support_desc(id), HORIZONTAL_ALIGNMENT_LEFT, 400, 14, UI.C_DIM)

	var fits: bool = GEMS.fits(_cur_active(), id)
	var right := ""
	var rc := UI.C_GOLD
	if socketed:
		right = "已装入 · 点击卸下"
		rc = UI.C_GREEN
	elif owned:
		right = "装卸" if fits else "当前技能不兼容"
		rc = UI.C_BLUE if fits else UI.C_RED
	else:
		right = "%d 金" % _price_support(id)
		rc = UI.C_GOLD if _gold() >= _price_support(id) else UI.C_RED
	draw_string(UI.FONT, Vector2(rect.position.x + rect.size.x - 230, rect.position.y + 36), right, HORIZONTAL_ALIGNMENT_RIGHT, 210, 17, rc)

func _draw_aura_card(i: int) -> void:
	var id: String = str(aura_shelf[i])
	var rect := _card_rect(0, i)
	var owned: bool = player != null and player.owned_auras.has(id)
	var on: bool = player != null and player.auras.has(id)
	var col: Color = GEMS.aura_color(id)
	_card_shell(rect, col, on)

	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 28), GEMS.aura_name(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, UI.C_TEXT)
	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 50), GEMS.aura_desc(id), HORIZONTAL_ALIGNMENT_LEFT, 380, 15, UI.C_DIM)
	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 68), "保留 %d%% 最大魔力" % int(round(GEMS.aura_reserve(id) * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(col.r, col.g, col.b, 0.9))

	var right := ""
	var rc := UI.C_GOLD
	if on:
		right = "开启中 · 点击关闭"
		rc = UI.C_GREEN
	elif owned:
		right = "已拥有 · 点击开启"
		rc = UI.C_BLUE
	else:
		right = "%d 金" % _price_aura(id)
		rc = UI.C_GOLD if _gold() >= _price_aura(id) else UI.C_RED
	draw_string(UI.FONT, Vector2(rect.position.x + rect.size.x - 220, rect.position.y + 34), right, HORIZONTAL_ALIGNMENT_RIGHT, 200, 16, rc)

func _draw_curse_card(i: int) -> void:
	var id: String = str(curse_shelf[i])
	var rect := _card_rect(1, i)
	var owned: bool = player != null and player.owned_curses.has(id)
	var eq: bool = player != null and player.equipped_curses.has(id)
	var col: Color = GEMS.curse_color(id)
	_card_shell(rect, col, eq)

	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 28), GEMS.curse_name(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, UI.C_TEXT)
	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 50), GEMS.curse_desc(id), HORIZONTAL_ALIGNMENT_LEFT, 380, 15, UI.C_DIM)
	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 68), "半径 260　持续 8 秒", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(col.r, col.g, col.b, 0.9))

	var right := ""
	var rc := UI.C_GOLD
	if eq:
		right = "装备中 · 点击卸下"
		rc = UI.C_GREEN
	elif owned:
		right = "已拥有 · 点击装备"
		rc = UI.C_BLUE
	else:
		right = "%d 金" % _price_curse(id)
		rc = UI.C_GOLD if _gold() >= _price_curse(id) else UI.C_RED
	draw_string(UI.FONT, Vector2(rect.position.x + rect.size.x - 220, rect.position.y + 34), right, HORIZONTAL_ALIGNMENT_RIGHT, 200, 16, rc)

func _draw_summon_card(i: int) -> void:
	var id: String = str(summon_shelf[i])
	var rect := _card_rect(0, i)
	var owned: bool = player != null and player.owned_summons.has(id)
	var eq: bool = player != null and player.equipped_summons.has(id)
	var col: Color = GEMS.summon_color(id)
	_card_shell(rect, col, eq)

	var cfg: Dictionary = GEMS.SUMMON.get(id, {})
	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 30), GEMS.summon_name(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, UI.C_TEXT)
	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 53), GEMS.summon_desc(id), HORIZONTAL_ALIGNMENT_LEFT, 380, 15, UI.C_DIM)
	var stat := "生命 %d　伤害 %d　%s" % [int(cfg.get("hp", 0)), int(cfg.get("dmg", 0)), "近战" if str(cfg.get("kind", "melee")) == "melee" else "远程"]
	draw_string(UI.FONT, Vector2(rect.position.x + 18, rect.position.y + 73), stat, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(col.r, col.g, col.b, 0.9))

	var right := ""
	var rc := UI.C_GOLD
	if eq:
		right = "已装备 · 点击收起"
		rc = UI.C_GREEN
	elif owned:
		right = "已拥有 · 点击装备"
		rc = UI.C_BLUE
	else:
		right = "%d 金" % _price_summon(id)
		rc = UI.C_GOLD if _gold() >= _price_summon(id) else UI.C_RED
	draw_string(UI.FONT, Vector2(rect.position.x + rect.size.x - 220, rect.position.y + 34), right, HORIZONTAL_ALIGNMENT_RIGHT, 200, 16, rc)

func _draw_summon_help() -> void:
	var r := Rect2(RIGHT_X, CARD_Y0, CARD_W, 330)
	SKIN.slab(self, r, 9.0, Color(0.06, 0.10, 0.16, 0.9), Color(0.35, 0.55, 0.85, 0.5), 2.0)
	draw_string(UI.FONT, Vector2(r.position.x + 18, r.position.y + 34), "随从怎么打", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UI.C_BLUE)
	var lines := [
		"· 进图后自动召唤，跟在身后绕圈",
		"· 自己找最近的敌人，近战贴身砍、远程放箭",
		"· 被精英和首领贴身会掉血，死了自动补",
		"· 随从吃你的装备与技能石等级加成",
		"· 最多带 3 个：骸骨扛、幽魂输出、魔像能打能抗",
	]
	for i in range(lines.size()):
		draw_string(UI.FONT, Vector2(r.position.x + 18, r.position.y + 74 + float(i) * 34), lines[i], HORIZONTAL_ALIGNMENT_LEFT, CARD_W - 36, 15, UI.C_DIM)
	draw_string(UI.FONT, Vector2(r.position.x + 18, r.position.y + 74 + float(lines.size()) * 34 + 18), "光环与诅咒在进图前配好，局内自动生效。", HORIZONTAL_ALIGNMENT_LEFT, CARD_W - 36, 15, Color(0.62, 0.85, 1.0))
