extends RefCounted

## Cards: 命运卡（v16）。击杀掉落卡牌，凑满一套在"命运卡"面板兑换奖励。
## 卡的档位跟着地图阶级走：T1-4 只掉一档，T5-8 掉到二档，T9+ 三档全开。

const ITEMS := preload("res://scripts/Items.gd")

const NEED := 8

const CARDS := {
	"c_flame": {"name": "余烬之约", "tier": 1, "color": [1.0, 0.62, 0.32], "reward": {"kind": "currency", "id": "chaos", "n": 8}, "text": "混沌石 ×8"},
	"c_wisdom": {"name": "智慧之泉", "tier": 1, "color": [0.90, 0.93, 1.0], "reward": {"kind": "currency", "id": "wisdom", "n": 20}, "text": "鉴定卷轴 ×20"},
	"c_gold": {"name": "金币之河", "tier": 1, "color": [1.0, 0.85, 0.40], "reward": {"kind": "gold", "n": 3000}, "text": "金币 3000"},
	"c_essence": {"name": "精华之瓶", "tier": 1, "color": [0.55, 0.90, 0.78], "reward": {"kind": "essence", "n": 3}, "text": "随机精华 ×3"},

	"c_chaos": {"name": "混沌轮回", "tier": 2, "color": [0.88, 0.78, 0.45], "reward": {"kind": "currency", "id": "chaos", "n": 20}, "text": "混沌石 ×20"},
	"c_quality": {"name": "匠人之誓", "tier": 2, "color": [0.62, 0.95, 0.72], "reward": {"kind": "kit", "n": 1}, "text": "品质石 ×6 + 制图钉 ×2"},
	"c_six": {"name": "星象仪", "tier": 2, "color": [0.85, 0.70, 1.0], "reward": {"kind": "currency", "id": "sextant", "n": 4}, "text": "六分仪 ×4"},
	"c_map": {"name": "舆图残页", "tier": 2, "color": [0.55, 0.88, 1.0], "reward": {"kind": "atlas", "n": 2}, "text": "图鉴点 +2"},

	"c_unique": {"name": "暗金回响", "tier": 3, "color": [0.95, 0.62, 0.30], "reward": {"kind": "unique", "n": 1}, "text": "随机暗金装备 ×1"},
	"c_exalt": {"name": "崇高之梦", "tier": 3, "color": [1.0, 0.72, 0.30], "reward": {"kind": "currency", "id": "exalt", "n": 2}, "text": "崇高石 ×2"},
	"c_divine": {"name": "神圣低语", "tier": 3, "color": [1.0, 0.95, 0.72], "reward": {"kind": "currency", "id": "divine", "n": 1}, "text": "神圣石 ×1"},
	"c_alch": {"name": "点金之术", "tier": 3, "color": [1.0, 0.82, 0.32], "reward": {"kind": "currency", "id": "alchemy", "n": 12}, "text": "点金石 ×12"},
}

const ORDER := ["c_flame", "c_wisdom", "c_gold", "c_essence", "c_chaos", "c_quality", "c_six", "c_map", "c_unique", "c_exalt", "c_divine", "c_alch"]

const ESSENCES := ["ess_life", "ess_dmg", "ess_crit", "ess_res", "ess_speed", "ess_gold"]

static func get_card(id: String) -> Dictionary:
	if CARDS.has(id):
		return CARDS[id]
	return {}

static func card_name(id: String) -> String:
	var c: Dictionary = get_card(id)
	if c.is_empty():
		return id
	return str(c["name"])

static func color_of(id: String) -> Color:
	var c: Dictionary = get_card(id)
	if c.is_empty():
		return Color(0.7, 0.8, 0.9)
	var arr: Array = c["color"]
	return Color(float(arr[0]), float(arr[1]), float(arr[2]))

static func pool_for_tier(map_tier: int) -> Array:
	var out: Array = []
	for id in ORDER:
		var c: Dictionary = CARDS[id]
		var t := int(c["tier"])
		if t == 1:
			out.append(id)
		elif t == 2 and map_tier >= 5:
			out.append(id)
		elif t == 3 and map_tier >= 9:
			out.append(id)
	if out.is_empty():
		out.append("c_flame")
	return out

static func roll_ids(map_tier: int, elite: bool, boss: bool) -> Array:
	var pool := pool_for_tier(map_tier)
	if pool.is_empty():
		return []
	var chance := 0.012
	if elite:
		chance = 0.06
	if boss:
		chance = 0.0
	var got: Array = []
	if boss:
		got.append(str(pool[randi() % pool.size()]))
		if randf() < 0.45:
			got.append(str(pool[randi() % pool.size()]))
		return got
	if randf() < chance:
		got.append(str(pool[randi() % pool.size()]))
		if elite and randf() < 0.25:
			got.append(str(pool[randi() % pool.size()]))
	return got

## 兑换：返回给玩家的文字说明（由面板弹提示）
static func claim(id: String, profile, data: Dictionary) -> String:
	var c: Dictionary = get_card(id)
	if c.is_empty():
		return ""
	var r: Dictionary = c["reward"]
	var kind := str(r.get("kind", ""))
	var n := int(r.get("n", 1))
	match kind:
		"currency":
			profile.add_currency(str(r["id"]), n)
			return "兑换成功：%s" % str(c["text"])
		"gold":
			data["gold"] = int(data.get("gold", 0)) + n
			return "兑换成功：金币 +%d" % n
		"essence":
			var names: Array = []
			for i in range(n):
				var eid := str(ESSENCES[randi() % ESSENCES.size()])
				profile.add_currency(eid, 1)
				names.append(currency_name(eid))
			return "兑换成功：%s" % "·".join(names)
		"kit":
			profile.add_currency("quality", 6)
			profile.add_currency("chisel", 2)
			return "兑换成功：品质石 ×6　制图钉 ×2"
		"atlas":
			data["atlas_points"] = int(data.get("atlas_points", 0)) + n
			return "兑换成功：图鉴点 +%d" % n
		"unique":
			var item: Dictionary = ITEMS.random_unique()
			if profile.add_equip_item(item):
				return "兑换成功：%s 已放入背包" % ITEMS.item_name(item)
			profile.add_currency("chaos", 6)
			return "背包满，改成混沌石 ×6"
	return ""

static func currency_name(eid: String) -> String:
	var c: Dictionary = ITEMS.CURRENCY.get(eid, {})
	return str(c.get("name", eid))
