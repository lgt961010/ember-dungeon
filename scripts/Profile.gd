extends Node2D

## Profile: out-of-run data model so the bag / currency panels and talent tree
## can run on the home screen without a live player.

const ITEMS := preload("res://scripts/Items.gd")
const GEMS := preload("res://scripts/Gems.gd")

var host = null

var equipment: Dictionary = {}
var stash: Array = []
var currency: Dictionary = {}
var passives: Dictionary = {}
var passive_points := 0
var active_skill := GEMS.START_SKILL
var supports: Array = []
var support_levels: Dictionary = {}
var max_supports := GEMS.MAX_SUPPORTS
var gem_level := 1
var equip_bonus: Dictionary = {}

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

func support_lv(id: String) -> int:
	if not supports.has(id):
		return 0
	return maxi(1, int(support_levels.get(id, 1)))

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

func apply_passive(_id: String) -> void:
	pass

func bonus(key: String) -> float:
	return float(equip_bonus.get(key, 0.0))
