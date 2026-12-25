extends RefCounted

## Items: equipment, affixes and currency crafting rules.

const SLOTS := ["weapon", "armour", "ring", "amulet"]
const STASH_CAP := 72

const SLOT_NAMES := {
	"weapon": "武器",
	"armour": "护甲",
	"ring": "戒指",
	"amulet": "护符",
}

const RARITY_NAMES := ["普通", "魔法", "稀有"]
const RARITY_COLORS := [Color(0.86, 0.88, 0.92), Color(0.36, 0.60, 1.0), Color(1.0, 0.80, 0.28)]
const RARITY_MAX_AFFIX := [0, 2, 6]

const BASES := {
	"weapon": ["符文短剑", "雷纹法杖", "锯齿战斧"],
	"armour": ["锁甲", "游侠皮衣", "秘银胸甲"],
	"ring": ["铁指环", "宝石戒指", "骨环"],
	"amulet": ["狼牙护符", "星辉吊坠", "血玉项圈"],
}

const AFFIXES := {
	"w_dmg": {"name": "物理伤害", "stat": "damage_pct", "min": 8.0, "max": 20.0, "slot": "weapon", "fmt": "伤害 +%d%%"},
	"w_elem": {"name": "元素伤害", "stat": "damage_pct", "min": 7.0, "max": 18.0, "slot": "weapon", "fmt": "元素伤害 +%d%%"},
	"w_spd": {"name": "攻击速度", "stat": "cast_pct", "min": 5.0, "max": 12.0, "slot": "weapon", "fmt": "攻击速度 +%d%%"},
	"w_crit": {"name": "暴击率", "stat": "crit_add", "min": 2.0, "max": 6.0, "slot": "weapon", "fmt": "暴击率 +%d%%"},
	"w_critdmg": {"name": "暴击伤害", "stat": "critmult_add", "min": 10.0, "max": 30.0, "slot": "weapon", "fmt": "暴击伤害 +%d%%"},
	"a_life": {"name": "最大生命", "stat": "life_add", "min": 15.0, "max": 42.0, "slot": "armour", "fmt": "最大生命 +%d"},
	"a_armour": {"name": "护甲", "stat": "armour_add", "min": 2.0, "max": 7.0, "slot": "armour", "fmt": "受到伤害 -%d%%"},
	"a_res": {"name": "全元素抗性", "stat": "res_add", "min": 5.0, "max": 15.0, "slot": "armour", "fmt": "元素抗性 +%d%%"},
	"a_regen": {"name": "生命回复", "stat": "regen_add", "min": 0.5, "max": 1.6, "slot": "armour", "fmt": "每秒回复 %d 生命"},
	"r_elem": {"name": "元素伤害", "stat": "damage_pct", "min": 6.0, "max": 15.0, "slot": "ring", "fmt": "元素伤害 +%d%%"},
	"r_crit": {"name": "暴击率", "stat": "crit_add", "min": 2.0, "max": 5.0, "slot": "ring", "fmt": "暴击率 +%d%%"},
	"r_gold": {"name": "金币获取", "stat": "gold_pct", "min": 10.0, "max": 28.0, "slot": "ring", "fmt": "金币 +%d%%"},
	"r_pickup": {"name": "拾取范围", "stat": "pickup_add", "min": 20.0, "max": 55.0, "slot": "ring", "fmt": "拾取范围 +%d"},
	"m_life": {"name": "最大生命", "stat": "life_add", "min": 12.0, "max": 32.0, "slot": "amulet", "fmt": "最大生命 +%d"},
	"m_move": {"name": "移动速度", "stat": "move_pct", "min": 3.0, "max": 8.0, "slot": "amulet", "fmt": "移动速度 +%d%%"},
	"m_critdmg": {"name": "暴击伤害", "stat": "critmult_add", "min": 8.0, "max": 22.0, "slot": "amulet", "fmt": "暴击伤害 +%d%%"},
	"m_res": {"name": "全元素抗性", "stat": "res_add", "min": 4.0, "max": 11.0, "slot": "amulet", "fmt": "元素抗性 +%d%%"},
}

const CURRENCY := {
	"transmute": {"name": "蜕变石", "color": Color(0.55, 0.80, 1.0), "desc": "普通升级为魔法（1 词缀）"},
	"augment": {"name": "增幅石", "color": Color(0.45, 0.88, 0.95), "desc": "魔法物品增加 1 条词缀"},
	"alteration": {"name": "改造石", "color": Color(0.42, 0.66, 1.0), "desc": "重洗魔法物品词缀"},
	"regal": {"name": "富豪石", "color": Color(0.70, 0.55, 1.0), "desc": "魔法升级为稀有并加 1 词缀"},
	"alchemy": {"name": "点金石", "color": Color(1.0, 0.82, 0.32), "desc": "普通升级为稀有（4 词缀）"},
	"chaos": {"name": "混沌石", "color": Color(0.88, 0.78, 0.45), "desc": "重洗稀有物品词缀"},
	"exalt": {"name": "崇高石", "color": Color(1.0, 0.72, 0.30), "desc": "稀有物品增加 1 条词缀"},
	"divine": {"name": "神圣石", "color": Color(1.0, 0.95, 0.72), "desc": "重掷所有词缀数值"},
	"annul": {"name": "剥离石", "color": Color(0.80, 0.85, 0.92), "desc": "随机移除 1 条词缀"},
	"scour": {"name": "重铸石", "color": Color(0.58, 0.62, 0.70), "desc": "清除全部词缀回到普通"},
	"chance": {"name": "机会石", "color": Color(0.95, 0.60, 0.85), "desc": "随机提升稀有度，可能没有变化"},
	"quality": {"name": "品质石", "color": Color(0.62, 0.95, 0.72), "desc": "品质 +5%（上限 20%）"},
}

const CURRENCY_ORDER := ["transmute", "augment", "alteration", "regal", "alchemy", "chaos", "exalt", "divine", "annul", "scour", "chance", "quality"]

static func make_item(slot: String, rarity: int, ilvl: int) -> Dictionary:
	var bases: Array = BASES[slot]
	var base_name := str(bases[randi() % bases.size()])
	var item := {
		"slot": slot,
		"base": base_name,
		"rarity": rarity,
		"ilvl": ilvl,
		"quality": 0,
		"affixes": [],
	}
	var want := 0
	if rarity == 1:
		want = 1 + randi() % 2
	elif rarity == 2:
		want = 3 + randi() % 4
	for i in range(want):
		add_random_affix(item)
	return item

static func affix_pool_for(slot: String) -> Array:
	var pool: Array = []
	for id in AFFIXES.keys():
		if str(AFFIXES[id]["slot"]) == slot:
			pool.append(id)
	return pool

static func add_random_affix(item: Dictionary) -> bool:
	var max_affix: int = RARITY_MAX_AFFIX[int(item["rarity"])]
	var affixes: Array = item["affixes"]
	if affixes.size() >= max_affix:
		return false
	var pool := affix_pool_for(str(item["slot"]))
	var used: Array = []
	for a in affixes:
		used.append(str(a["id"]))
	var free: Array = []
	for id in pool:
		if not used.has(str(id)):
			free.append(id)
	if free.is_empty():
		return false
	var pick := str(free[randi() % free.size()])
	var data: Dictionary = AFFIXES[pick]
	var tier := 1 + int(float(item["ilvl"]) / 12.0)
	tier = clampi(tier, 1, 5)
	var lo: float = float(data["min"])
	var hi: float = float(data["max"])
	var scale := 0.55 + 0.11 * float(tier)
	var value: float = lerpf(lo, hi, randf()) * scale
	value *= 1.0 + 0.05 * float(item["quality"])
	affixes.append({"id": pick, "tier": tier, "value": value})
	return true

static func reroll_affixes(item: Dictionary) -> void:
	item["affixes"] = []
	var want := 0
	if int(item["rarity"]) == 1:
		want = 1 + randi() % 2
	elif int(item["rarity"]) == 2:
		want = 3 + randi() % 4
	for i in range(want):
		add_random_affix(item)

static func item_name(item: Dictionary) -> String:
	var rarity: int = int(item["rarity"])
	if rarity == 0:
		return str(item["base"])
	var first := ""
	if not item["affixes"].is_empty():
		first = str(AFFIXES[str(item["affixes"][0]["id"])]["name"])
	if rarity == 1:
		return "%s · %s" % [first, str(item["base"])]
	var second := ""
	if item["affixes"].size() > 1:
		second = str(AFFIXES[str(item["affixes"][1]["id"])]["name"])
	return "%s · %s之%s" % [first, second, str(item["base"])]

static func affix_text(a: Dictionary) -> String:
	var data: Dictionary = AFFIXES[str(a["id"])]
	var tmpl := str(data["fmt"])
	return tmpl % int(round(float(a["value"])))

static func bonus_of(item: Dictionary) -> Dictionary:
	var bonus := {
		"damage_pct": 0.0, "cast_pct": 0.0, "crit_add": 0.0, "critmult_add": 0.0,
		"life_add": 0.0, "armour_add": 0.0, "res_add": 0.0, "regen_add": 0.0,
		"gold_pct": 0.0, "pickup_add": 0.0, "move_pct": 0.0,
	}
	for a in item["affixes"]:
		var stat := str(AFFIXES[str(a["id"])]["stat"])
		bonus[stat] = float(bonus[stat]) + float(a["value"])
	return bonus

static func apply_currency(cid: String, item: Dictionary) -> Dictionary:
	var rarity: int = int(item["rarity"])
	match cid:
		"transmute":
			if rarity != 0:
				return {"ok": false, "msg": "蜕变石只能用于普通物品"}
			item["rarity"] = 1
			item["affixes"] = []
			add_random_affix(item)
			return {"ok": true, "msg": "升级为魔法物品"}
		"augment":
			if rarity != 1:
				return {"ok": false, "msg": "增幅石只能用于魔法物品"}
			if item["affixes"].size() >= 2:
				return {"ok": false, "msg": "魔法物品词缀已满（2 条）"}
			if not add_random_affix(item):
				return {"ok": false, "msg": "没有可用词缀"}
			return {"ok": true, "msg": "增加 1 条词缀"}
		"alteration":
			if rarity != 1:
				return {"ok": false, "msg": "改造石只能用于魔法物品"}
			reroll_affixes(item)
			return {"ok": true, "msg": "重洗魔法词缀"}
		"regal":
			if rarity != 1:
				return {"ok": false, "msg": "富豪石只能用于魔法物品"}
			item["rarity"] = 2
			add_random_affix(item)
			return {"ok": true, "msg": "升级为稀有物品"}
		"alchemy":
			if rarity != 0:
				return {"ok": false, "msg": "点金石只能用于普通物品"}
			item["rarity"] = 2
			item["affixes"] = []
			for i in range(4):
				add_random_affix(item)
			return {"ok": true, "msg": "升级为 4 词缀稀有物品"}
		"chaos":
			if rarity != 2:
				return {"ok": false, "msg": "混沌石只能用于稀有物品"}
			reroll_affixes(item)
			return {"ok": true, "msg": "重洗稀有词缀"}
		"exalt":
			if rarity != 2:
				return {"ok": false, "msg": "崇高石只能用于稀有物品"}
			if item["affixes"].size() >= 6:
				return {"ok": false, "msg": "词缀已满（6 条）"}
			if not add_random_affix(item):
				return {"ok": false, "msg": "没有可用词缀"}
			return {"ok": true, "msg": "增加 1 条词缀"}
		"divine":
			if rarity == 0:
				return {"ok": false, "msg": "普通物品没有词缀"}
			for a in item["affixes"]:
				var data: Dictionary = AFFIXES[str(a["id"])]
				var tier: int = int(a["tier"])
				var scale := 0.55 + 0.11 * float(tier)
				a["value"] = lerpf(float(data["min"]), float(data["max"]), randf()) * scale
			return {"ok": true, "msg": "重掷词缀数值"}
		"annul":
			if item["affixes"].is_empty():
				return {"ok": false, "msg": "没有词缀可剥离"}
			var idx: int = randi() % int(item["affixes"].size())
			item["affixes"].remove_at(idx)
			if item["affixes"].is_empty():
				item["rarity"] = 0
			return {"ok": true, "msg": "移除 1 条词缀"}
		"scour":
			if rarity == 0:
				return {"ok": false, "msg": "物品已经是普通"}
			item["rarity"] = 0
			item["affixes"] = []
			return {"ok": true, "msg": "清空词缀回到普通"}
		"chance":
			if rarity != 0:
				return {"ok": false, "msg": "机会石只能用于普通物品"}
			var r := randf()
			if r < 0.45:
				return {"ok": true, "msg": "没有发生变化"}
			if r < 0.85:
				item["rarity"] = 1
				item["affixes"] = []
				add_random_affix(item)
				return {"ok": true, "msg": "升级为魔法物品"}
			item["rarity"] = 2
			item["affixes"] = []
			for i in range(4):
				add_random_affix(item)
			return {"ok": true, "msg": "升级为稀有物品"}
		"quality":
			if int(item["quality"]) >= 20:
				return {"ok": false, "msg": "品质已达上限 20%"}
			var before := int(item["quality"])
			item["quality"] = mini(20, before + 5)
			if int(item["quality"]) % 10 == 0:
				for a in item["affixes"]:
					a["value"] = float(a["value"]) * 1.05
			return {"ok": true, "msg": "品质 %d%% → %d%%" % [before, int(item["quality"])]}
	return {"ok": false, "msg": "未知通货"}

## Gold gained by selling an item. Rarity dominates, item level and quality help.
static func sell_value(item: Dictionary) -> int:
	var rarity: int = clampi(int(item.get("rarity", 0)), 0, 2)
	var base: float = float([6.0, 22.0, 68.0][rarity])
	var ilvl := maxi(1, int(item.get("ilvl", 1)))
	var quality := int(item.get("quality", 0))
	var value: float = base * (1.0 + float(ilvl) * 0.05) * (1.0 + float(quality) * 0.03)
	return maxi(2, int(round(value)))

static func quality_bonus(item: Dictionary) -> int:
	return int(item.get("quality", 0))

## Break an item down into currency shards.
static func decompose_parts(item: Dictionary) -> Array:
	var rarity: int = clampi(int(item.get("rarity", 0)), 0, 2)
	var parts: Array = []
	if rarity == 0:
		parts.append({"id": "transmute", "count": 1})
	elif rarity == 1:
		parts.append({"id": "alteration", "count": 1})
		if randf() < 0.35:
			parts.append({"id": "augment", "count": 1})
	else:
		parts.append({"id": "chaos", "count": 1})
		if randf() < 0.30:
			parts.append({"id": "regal", "count": 1})
		if randf() < 0.12:
			parts.append({"id": "exalt", "count": 1})
	if int(item.get("quality", 0)) >= 10:
		parts.append({"id": "quality", "count": 1})
	return parts

## Compact name for small cards: trims long affix names instead of clipping.
static func short_name(item: Dictionary, max_chars: int = 9) -> String:
	var full := item_name(item)
	if full.length() <= max_chars:
		return full
	return full.substr(0, max_chars - 1) + "…"

static func parts_text(parts: Array) -> String:
	var bits: Array = []
	for p in parts:
		var cid := str(p["id"])
		var name := cid
		if CURRENCY.has(cid):
			name = str(CURRENCY[cid]["name"])
		bits.append("%s x%d" % [name, int(p["count"])])
	return "、".join(bits)
