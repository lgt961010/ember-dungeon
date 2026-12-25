extends RefCounted

## Pantheon: pick one major + one minor god for a permanent small buff.
## Pure stat packages, our own names and flavour.

const GODS := {
	"stone": {
		"name": "岩父", "color": Color(0.85, 0.72, 0.45),
		"desc": "山塌下来的时候，它只是换了个姿势",
		"stats": {"life_add": 46.0, "regen_add": 1.2},
		"text": "最大生命 +46　每秒回复 +1.2",
	},
	"war": {
		"name": "裂斧", "color": Color(1.0, 0.45, 0.40),
		"desc": "它从不瞄准，只是刚好都在前面",
		"stats": {"damage_pct": 12.0},
		"text": "伤害 +12%",
	},
	"night": {
		"name": "夜行", "color": Color(0.55, 0.82, 1.0),
		"desc": "脚印落在你身后半步，永远追不上",
		"stats": {"move_pct": 8.0, "pickup_add": 40.0},
		"text": "移动速度 +8%　拾取范围 +40",
	},
	"gold": {
		"name": "金喉", "color": Color(1.0, 0.82, 0.32),
		"desc": "它吞下去的东西，会从别人口袋里掉出来",
		"stats": {"gold_pct": 30.0, "loot_pct": 8.0},
		"text": "金币 +30%　掉落 +8%",
	},
	"ward": {
		"name": "壁垒", "color": Color(0.72, 0.80, 0.90),
		"desc": "挡不住的从不被提起，挡住的都被忘了",
		"stats": {"armour_add": 6.0, "life_add": 20.0},
		"text": "受到伤害 -6%　最大生命 +20",
	},
	"triad": {
		"name": "三相", "color": Color(0.62, 0.95, 0.80),
		"desc": "火、冰、雷在它手里是同一种东西",
		"stats": {"res_add": 12.0},
		"text": "元素抗性 +12%",
	},
}

const ORDER := ["stone", "war", "night", "gold", "ward", "triad"]

## 主神 100%，副神 50%（向下取整到整数，生命/抗性这种整数值也一样）
static func bonus(main_id: String, sub_id: String) -> Dictionary:
	var out: Dictionary = {}
	_merge(out, main_id, 1.0)
	if sub_id != "" and sub_id != main_id:
		_merge(out, sub_id, 0.5)
	return out

static func _merge(out: Dictionary, id: String, weight: float) -> void:
	if not GODS.has(id):
		return
	var stats: Dictionary = GODS[id]["stats"]
	for key in stats.keys():
		var v := float(stats[key]) * weight
		out[str(key)] = float(out.get(str(key), 0.0)) + v

static func god_name(id: String) -> String:
	if GODS.has(id):
		return str(GODS[id]["name"])
	return "无"
