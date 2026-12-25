extends Node2D

## Profile: out-of-run data model so the crafting panel and talent tree
## can run on the home screen without a live player.

const ITEMS := preload("res://scripts/Items.gd")

var equipment: Dictionary = {}
var stash: Array = []
var currency: Dictionary = {}
var passives: Dictionary = {}
var passive_points := 0
var active_skill := "bolt"
var supports: Array = []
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
	if stash.size() > 8:
		stash.resize(8)
	recalc_equipment()

func unequip(slot: String) -> bool:
	if not equipment.has(slot):
		return false
	if stash.size() >= 8:
		return false
	var item = equipment[slot]
	equipment.erase(slot)
	stash.append(item)
	recalc_equipment()
	return true

func apply_passive(_id: String) -> void:
	pass

func bonus(key: String) -> float:
	return float(equip_bonus.get(key, 0.0))
