extends Node2D

## Profile: out-of-run data model so the bag / currency panels and talent tree
## can run on the home screen without a live player.

const ITEMS := preload("res://scripts/Items.gd")
const GEMS := preload("res://scripts/Gems.gd")
const PANTHEON := preload("res://scripts/Pantheon.gd")
const ASCEND := preload("res://scripts/Ascend.gd")
const TALENT := preload("res://scripts/Talent.gd")
const CLASSES := preload("res://scripts/Classes.gd")

var host = null

var equipment: Dictionary = {}
var stash: Array = []
var currency: Dictionary = {}
var passives: Dictionary = {}
var passive_points := 0
var class_id := ""
var passive_bonus: Dictionary = {}
var pas_str := 0
var pas_dex := 0
var pas_int := 0
var active_skill := GEMS.START_SKILL
var supports: Array = []
var support_levels: Dictionary = {}
var max_supports := GEMS.MAX_SUPPORTS
var owned_actives: Array = ["bolt"]
var owned_supports: Array = []
var auras: Array = []
var owned_auras: Array = []
var equipped_curses: Array = []
var owned_curses: Array = []
var equipped_summons: Array = []
var owned_summons: Array = []
var gem_level := 1
var gem_quality := 0
var equip_bonus: Dictionary = {}
var pantheon_main := ""
var pantheon_sub := ""
var ascend_ids: Array = []
var ascend_bonus: Dictionary = {}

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
	var pb: Dictionary = PANTHEON.bonus(pantheon_main, pantheon_sub)
	for key in pb.keys():
		acc[key] = float(acc.get(key, 0.0)) + float(pb[key])
	var ab: Dictionary = ASCEND.bonus({"ascend": ascend_ids})
	for key in ab.keys():
		acc[key] = float(acc.get(key, 0.0)) + float(ab[key])
	ascend_bonus = ab
	recalc_passives()
	for key in passive_bonus.keys():
		if key == "hp_pct" or key == "dmg_taken_pct":
			continue
		acc[key] = float(acc.get(key, 0.0)) + float(passive_bonus[key])
	equip_bonus = acc

func support_lv(id: String) -> int:
	if not supports.has(id):
		return 0
	return maxi(1, int(support_levels.get(id, 1)))

## 主页（非战斗状态）里装卸辅助石：宝石背包 / 宝石商人 / 图鉴面板共用。
## 逻辑与 Player.equip_support 一致，但不碰战斗数值。
func equip_support(id: String) -> Dictionary:
	if not GEMS.SUPPORT.has(id):
		return {"ok": false, "msg": "未知辅助"}
	if not owned_supports.has(id):
		return {"ok": false, "msg": "还没买这颗辅助石"}
	if supports.has(id):
		return {"ok": false, "msg": "已经在连接槽里"}
	if not GEMS.fits(str(active_skill), id):
		return {"ok": false, "msg": "%s %s" % [GEMS.support_name(id), GEMS.fits_desc(str(active_skill), id)]}
	if supports.size() >= GEMS.MAX_SUPPORTS:
		return {"ok": false, "msg": "辅助槽已满（%d 个），先点已装入的卸一颗" % GEMS.MAX_SUPPORTS}
	supports.append(id)
	if int(support_levels.get(id, 0)) <= 0:
		support_levels[id] = 1
	return {"ok": true, "msg": "装入 %s" % GEMS.support_name(id)}

func unequip_support(id: String) -> Dictionary:
	if not supports.has(id):
		return {"ok": false, "msg": "没有装在槽里"}
	supports.erase(id)
	return {"ok": true, "msg": "卸下 %s（宝石还在背包）" % GEMS.support_name(id)}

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

func unequip(slot: String) -> bool:
	if not equipment.has(slot):
		return false
	if stash.size() >= ITEMS.STASH_CAP:
		return false
	var item = equipment[slot]
	equipment.erase(slot)
	stash.append(item)
	recalc_equipment()
	return true

func add_equip_item(item: Dictionary) -> bool:
	if stash.size() >= ITEMS.STASH_CAP:
		return false
	stash.append(item)
	return true

func add_currency(cid: String, amount: int) -> void:
	currency[cid] = int(currency.get(cid, 0)) + amount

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

func apply_passive(id: String) -> void:
	passives[id] = true
	recalc_passives()
	recalc_equipment()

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
	return back

func choose_class(cid: String) -> void:
	class_id = cid
	var cls: Dictionary = CLASSES.get_def(cid)
	if cls.is_empty():
		return
	var sid := TALENT.start_id(int(cls["sector"]))
	passives[sid] = true
	recalc_passives()
	recalc_equipment()

func bonus(key: String) -> float:
	return float(equip_bonus.get(key, 0.0))
