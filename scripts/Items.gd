extends RefCounted

## Items: equipment with split prefix / suffix affixes, item level tiers and the
## currency crafting rules. Affix pools are our own; only the shape is genre.

const SLOTS := ["weapon", "armour", "ring", "amulet"]
const STASH_CAP := 72

const SLOT_NAMES := {
	"weapon": "武器",
	"armour": "护甲",
	"ring": "戒指",
	"amulet": "护符",
}

const RARITY_NAMES := ["普通", "魔法", "稀有", "暗金"]
const RARITY_COLORS := [Color(0.86, 0.88, 0.92), Color(0.36, 0.60, 1.0), Color(1.0, 0.80, 0.28), Color(1.0, 0.52, 0.16)]
const MAX_PREFIX := [0, 1, 3, 4]
const MAX_SUFFIX := [0, 1, 3, 4]

## 暗金装备：固定几组独有词条，不吃前后缀重洗，只能神圣石改数值 / 品质石加品质
const UNIQUES := {
	"eden_fang": {"name": "余烬之牙", "slot": "weapon", "base": "符文短剑", "ilvl": 60, "desc": "每一击都像刚从炉里夹出来",
		"mods": [
			{"name": "物理伤害", "stat": "damage_pct", "value": 35.0, "fmt": "伤害 +%d%%", "type": "prefix"},
			{"name": "攻击速度", "stat": "cast_pct", "value": 12.0, "fmt": "攻击速度 +%d%%", "type": "suffix"},
			{"name": "暴击伤害", "stat": "critmult_add", "value": 40.0, "fmt": "暴击伤害 +%d%%", "type": "suffix"}]},
	"storm_needle": {"name": "雷针", "slot": "weapon", "base": "雷纹法杖", "ilvl": 55, "desc": "听得见电流在骨头上走",
		"mods": [
			{"name": "元素伤害", "stat": "damage_pct", "value": 28.0, "fmt": "元素伤害 +%d%%", "type": "prefix"},
			{"name": "暴击率", "stat": "crit_add", "value": 7.0, "fmt": "暴击率 +%d%%", "type": "suffix"},
			{"name": "轻装", "stat": "move_pct", "value": 5.0, "fmt": "移动速度 +%d%%", "type": "suffix"}]},
	"grave_axe": {"name": "断罪巨斧", "slot": "weapon", "base": "锯齿战斧", "ilvl": 68, "desc": "沉得需要两只手，也只够砍一下",
		"mods": [
			{"name": "物理伤害", "stat": "damage_pct", "value": 48.0, "fmt": "伤害 +%d%%", "type": "prefix"},
			{"name": "最大生命", "stat": "life_add", "value": 20.0, "fmt": "最大生命 +%d", "type": "prefix"},
			{"name": "暴击伤害", "stat": "critmult_add", "value": 25.0, "fmt": "暴击伤害 +%d%%", "type": "suffix"}]},
	"stone_bulwark": {"name": "石心壁垒", "slot": "armour", "base": "秘银胸甲", "ilvl": 64, "desc": "里面那层不是铁，是石头",
		"mods": [
			{"name": "最大生命", "stat": "life_add", "value": 95.0, "fmt": "最大生命 +%d", "type": "prefix"},
			{"name": "护甲", "stat": "armour_add", "value": 9.0, "fmt": "受到伤害 -%d%%", "type": "prefix"},
			{"name": "全元素抗性", "stat": "res_add", "value": 18.0, "fmt": "元素抗性 +%d%%", "type": "suffix"}]},
	"ash_robe": {"name": "灰烬长袍", "slot": "armour", "base": "游侠皮衣", "ilvl": 50, "desc": "走过的地方会留下浅灰的脚印",
		"mods": [
			{"name": "轻装", "stat": "move_pct", "value": 12.0, "fmt": "移动速度 +%d%%", "type": "suffix"},
			{"name": "全元素抗性", "stat": "res_add", "value": 15.0, "fmt": "元素抗性 +%d%%", "type": "suffix"},
			{"name": "最大生命", "stat": "life_add", "value": 45.0, "fmt": "最大生命 +%d", "type": "prefix"},
			{"name": "生命回复", "stat": "regen_add", "value": 2.0, "fmt": "每秒回复 %d 生命", "type": "suffix"}]},
	"hollow_skin": {"name": "空壳胸甲", "slot": "armour", "base": "锁甲", "ilvl": 58, "desc": "穿上以后，你有点像它",
		"mods": [
			{"name": "最大生命", "stat": "life_add", "value": 120.0, "fmt": "最大生命 +%d", "type": "prefix"},
			{"name": "护甲", "stat": "armour_add", "value": 6.0, "fmt": "受到伤害 -%d%%", "type": "prefix"}]},
	"scavenger_ring": {"name": "拾荒者印记", "slot": "ring", "base": "铁指环", "ilvl": 45, "desc": "捡东西的人，最后都被东西捡走",
		"mods": [
			{"name": "金币获取", "stat": "gold_pct", "value": 60.0, "fmt": "金币 +%d%%", "type": "suffix"},
			{"name": "拾取范围", "stat": "pickup_add", "value": 90.0, "fmt": "拾取范围 +%d", "type": "suffix"},
			{"name": "最大生命", "stat": "life_add", "value": 20.0, "fmt": "最大生命 +%d", "type": "prefix"}]},
	"arc_ring": {"name": "弧光指环", "slot": "ring", "base": "宝石戒指", "ilvl": 62, "desc": "戴上以后手指会微微发麻",
		"mods": [
			{"name": "元素伤害", "stat": "damage_pct", "value": 12.0, "fmt": "元素伤害 +%d%%", "type": "prefix"},
			{"name": "暴击率", "stat": "crit_add", "value": 5.0, "fmt": "暴击率 +%d%%", "type": "suffix"},
			{"name": "暴击伤害", "stat": "critmult_add", "value": 28.0, "fmt": "暴击伤害 +%d%%", "type": "suffix"}]},
	"vigil_amulet": {"name": "守夜人", "slot": "amulet", "base": "血玉项圈", "ilvl": 57, "desc": "它替你熬过了很多个夜晚",
		"mods": [
			{"name": "最大生命", "stat": "life_add", "value": 55.0, "fmt": "最大生命 +%d", "type": "prefix"},
			{"name": "生命回复", "stat": "regen_add", "value": 2.0, "fmt": "每秒回复 %d 生命", "type": "suffix"},
			{"name": "全元素抗性", "stat": "res_add", "value": 16.0, "fmt": "元素抗性 +%d%%", "type": "suffix"}]},
	"hunter_sigil": {"name": "猎手徽记", "slot": "amulet", "base": "狼牙护符", "ilvl": 53, "desc": "挂上去的东西，最后都会跑起来",
		"mods": [
			{"name": "攻击力", "stat": "damage_pct", "value": 20.0, "fmt": "攻击力 +%d%%", "type": "prefix"},
			{"name": "移动速度", "stat": "move_pct", "value": 8.0, "fmt": "移动速度 +%d%%", "type": "suffix"},
			{"name": "金币获取", "stat": "gold_pct", "value": 35.0, "fmt": "金币 +%d%%", "type": "suffix"}]},
}

## 精华：普通 / 魔法 → 稀有，并保底一条指定词缀
const ESSENCES := {
	"ess_life": {"name": "生命精华", "slot_ids": ["p_a_life", "p_r_life", "p_m_life"]},
	"ess_dmg": {"name": "烈焰精华", "slot_ids": ["p_w_dmg", "p_r_elem", "p_m_elem"]},
	"ess_crit": {"name": "锋锐精华", "slot_ids": ["s_w_critdmg", "s_r_crit", "s_m_critdmg"]},
	"ess_res": {"name": "抗性精华", "slot_ids": ["s_a_res", "s_r_res", "s_m_res"]},
	"ess_speed": {"name": "疾行精华", "slot_ids": ["s_w_spd", "s_a_move", "s_m_move"]},
	"ess_gold": {"name": "贪欲精华", "slot_ids": ["s_r_gold", "s_r_pickup", "s_w_crit"]},
}

const BASES := {
	"weapon": ["符文短剑", "雷纹法杖", "锯齿战斧"],
	"armour": ["锁甲", "游侠皮衣", "秘银胸甲"],
	"ring": ["铁指环", "宝石戒指", "骨环"],
	"amulet": ["狼牙护符", "星辉吊坠", "血玉项圈"],
}

## type: prefix = 前缀（攻防数值），suffix = 后缀（速度 / 暴击 / 抗性 / 功能）
const AFFIXES := {
	# ---------------- weapon
	"p_w_dmg": {"name": "物理伤害", "stat": "damage_pct", "min": 8.0, "max": 20.0, "slot": "weapon", "type": "prefix", "fmt": "伤害 +%d%%"},
	"p_w_elem": {"name": "元素伤害", "stat": "damage_pct", "min": 7.0, "max": 18.0, "slot": "weapon", "type": "prefix", "fmt": "元素伤害 +%d%%"},
	"p_w_power": {"name": "攻击力", "stat": "damage_pct", "min": 5.0, "max": 14.0, "slot": "weapon", "type": "prefix", "fmt": "攻击力 +%d%%"},
	"s_w_spd": {"name": "攻击速度", "stat": "cast_pct", "min": 5.0, "max": 12.0, "slot": "weapon", "type": "suffix", "fmt": "攻击速度 +%d%%"},
	"s_w_crit": {"name": "暴击率", "stat": "crit_add", "min": 2.0, "max": 6.0, "slot": "weapon", "type": "suffix", "fmt": "暴击率 +%d%%"},
	"s_w_critdmg": {"name": "暴击伤害", "stat": "critmult_add", "min": 10.0, "max": 30.0, "slot": "weapon", "type": "suffix", "fmt": "暴击伤害 +%d%%"},
	# ---------------- armour
	"p_a_life": {"name": "最大生命", "stat": "life_add", "min": 18.0, "max": 46.0, "slot": "armour", "type": "prefix", "fmt": "最大生命 +%d"},
	"p_a_vitality": {"name": "生命强化", "stat": "life_add", "min": 9.0, "max": 26.0, "slot": "armour", "type": "prefix", "fmt": "生命 +%d"},
	"p_a_armour": {"name": "护甲", "stat": "armour_add", "min": 2.0, "max": 7.0, "slot": "armour", "type": "prefix", "fmt": "受到伤害 -%d%%"},
	"s_a_res": {"name": "全元素抗性", "stat": "res_add", "min": 5.0, "max": 15.0, "slot": "armour", "type": "suffix", "fmt": "元素抗性 +%d%%"},
	"s_a_regen": {"name": "生命回复", "stat": "regen_add", "min": 0.5, "max": 1.6, "slot": "armour", "type": "suffix", "fmt": "每秒回复 %d 生命"},
	"s_a_move": {"name": "轻装", "stat": "move_pct", "min": 2.0, "max": 6.0, "slot": "armour", "type": "suffix", "fmt": "移动速度 +%d%%"},
	# ---------------- ring
	"p_r_life": {"name": "最大生命", "stat": "life_add", "min": 12.0, "max": 34.0, "slot": "ring", "type": "prefix", "fmt": "最大生命 +%d"},
	"p_r_elem": {"name": "元素伤害", "stat": "damage_pct", "min": 6.0, "max": 15.0, "slot": "ring", "type": "prefix", "fmt": "元素伤害 +%d%%"},
	"p_r_power": {"name": "攻击力", "stat": "damage_pct", "min": 4.0, "max": 12.0, "slot": "ring", "type": "prefix", "fmt": "攻击力 +%d%%"},
	"s_r_crit": {"name": "暴击率", "stat": "crit_add", "min": 2.0, "max": 5.0, "slot": "ring", "type": "suffix", "fmt": "暴击率 +%d%%"},
	"s_r_gold": {"name": "金币获取", "stat": "gold_pct", "min": 10.0, "max": 28.0, "slot": "ring", "type": "suffix", "fmt": "金币 +%d%%"},
	"s_r_pickup": {"name": "拾取范围", "stat": "pickup_add", "min": 20.0, "max": 55.0, "slot": "ring", "type": "suffix", "fmt": "拾取范围 +%d"},
	"s_r_res": {"name": "全元素抗性", "stat": "res_add", "min": 4.0, "max": 12.0, "slot": "ring", "type": "suffix", "fmt": "元素抗性 +%d%%"},
	# ---------------- amulet
	"p_m_life": {"name": "最大生命", "stat": "life_add", "min": 12.0, "max": 32.0, "slot": "amulet", "type": "prefix", "fmt": "最大生命 +%d"},
	"p_m_elem": {"name": "元素伤害", "stat": "damage_pct", "min": 8.0, "max": 18.0, "slot": "amulet", "type": "prefix", "fmt": "元素伤害 +%d%%"},
	"p_m_power": {"name": "攻击力", "stat": "damage_pct", "min": 6.0, "max": 14.0, "slot": "amulet", "type": "prefix", "fmt": "攻击力 +%d%%"},
	"s_m_critdmg": {"name": "暴击伤害", "stat": "critmult_add", "min": 8.0, "max": 22.0, "slot": "amulet", "type": "suffix", "fmt": "暴击伤害 +%d%%"},
	"s_m_move": {"name": "移动速度", "stat": "move_pct", "min": 3.0, "max": 8.0, "slot": "amulet", "type": "suffix", "fmt": "移动速度 +%d%%"},
	"s_m_res": {"name": "全元素抗性", "stat": "res_add", "min": 4.0, "max": 11.0, "slot": "amulet", "type": "suffix", "fmt": "元素抗性 +%d%%"},
}

## v5 存档里的旧词缀 id → v6 的 前缀 / 后缀 id
const OLD_MAP := {
	"w_dmg": "p_w_dmg", "w_elem": "p_w_elem", "w_spd": "s_w_spd", "w_crit": "s_w_crit",
	"w_critdmg": "s_w_critdmg", "a_life": "p_a_life", "a_armour": "p_a_armour",
	"a_res": "s_a_res", "a_regen": "s_a_regen", "r_elem": "p_r_elem", "r_crit": "s_r_crit",
	"r_gold": "s_r_gold", "r_pickup": "s_r_pickup", "m_life": "p_m_life",
	"m_move": "s_m_move", "m_critdmg": "s_m_critdmg", "m_res": "s_m_res",
}

const CURRENCY := {
	"transmute": {"name": "蜕变石", "color": Color(0.55, 0.80, 1.0), "desc": "普通 → 魔法，1 条词缀"},
	"augment": {"name": "增幅石", "color": Color(0.45, 0.88, 0.95), "desc": "魔法物品补 1 条词缀"},
	"alteration": {"name": "改造石", "color": Color(0.42, 0.66, 1.0), "desc": "重洗魔法物品词缀"},
	"regal": {"name": "富豪石", "color": Color(0.70, 0.55, 1.0), "desc": "魔法 → 稀有并加 1 词缀"},
	"alchemy": {"name": "点金石", "color": Color(1.0, 0.82, 0.32), "desc": "普通 → 稀有（4 词缀）"},
	"chaos": {"name": "混沌石", "color": Color(0.88, 0.78, 0.45), "desc": "重洗稀有物品全部词缀"},
	"exalt": {"name": "崇高石", "color": Color(1.0, 0.72, 0.30), "desc": "稀有物品增加 1 条词缀"},
	"divine": {"name": "神圣石", "color": Color(1.0, 0.95, 0.72), "desc": "重掷词缀数值"},
	"annul": {"name": "剥离石", "color": Color(0.80, 0.85, 0.92), "desc": "随机移除 1 条词缀"},
	"scour": {"name": "重铸石", "color": Color(0.58, 0.62, 0.70), "desc": "清空词缀回到普通"},
	"chance": {"name": "机会石", "color": Color(0.95, 0.60, 0.85), "desc": "随机提升稀有度"},
	"quality": {"name": "品质石", "color": Color(0.62, 0.95, 0.72), "desc": "品质 +5%（上限 20%）"},
	"wisdom": {"name": "鉴定卷轴", "color": Color(0.90, 0.93, 1.0), "desc": "鉴定一件魔法/稀有/暗金装备"},
	"prism": {"name": "棱镜", "color": Color(0.70, 0.95, 0.85), "desc": "技能石品质 +5%（上限 20%，技能页使用）"},
	"ess_life": {"name": "生命精华", "color": Color(0.95, 0.45, 0.5), "desc": "普通/魔法 → 稀有，保底最大生命"},
	"ess_dmg": {"name": "烈焰精华", "color": Color(1.0, 0.62, 0.28), "desc": "普通/魔法 → 稀有，保底伤害"},
	"ess_crit": {"name": "锋锐精华", "color": Color(1.0, 0.86, 0.42), "desc": "普通/魔法 → 稀有，保底暴击"},
	"ess_res": {"name": "抗性精华", "color": Color(0.55, 0.90, 0.78), "desc": "普通/魔法 → 稀有，保底抗性"},
	"ess_speed": {"name": "疾行精华", "color": Color(0.55, 0.86, 1.0), "desc": "普通/魔法 → 稀有，保底移速/攻速"},
	"ess_gold": {"name": "贪欲精华", "color": Color(1.0, 0.78, 0.30), "desc": "普通/魔法 → 稀有，保底金币/拾取"},
	"chisel": {"name": "制图钉", "color": Color(0.72, 0.85, 0.62), "desc": "地图品质 +5%（上限 20%，地图面板使用）"},
	"sextant": {"name": "六分仪", "color": Color(0.85, 0.70, 1.0), "desc": "给地图区域加 1 条词缀（最多 3 条）"},
}

const CURRENCY_ORDER := ["transmute", "augment", "alteration", "regal", "alchemy", "chaos", "exalt", "divine", "annul", "scour", "chance", "quality", "wisdom", "prism",
	"ess_life", "ess_dmg", "ess_crit", "ess_res", "ess_speed", "ess_gold", "chisel", "sextant"]

# ---------------------------------------------------------------- basics

static func tier_for(ilvl: int) -> int:
	return clampi(1 + int(float(maxi(1, ilvl)) / 20.0), 1, 5)

static func tier_label(tier: int) -> String:
	return "T%d" % clampi(tier, 1, 5)

static func normalize_item(item: Dictionary) -> void:
	if not item.has("identified"):
		item["identified"] = true
	if item.has("prefixes") and item.has("suffixes"):
		if typeof(item["prefixes"]) == TYPE_ARRAY and typeof(item["suffixes"]) == TYPE_ARRAY:
			_clamp_affixes(item)
		return
	item["prefixes"] = []
	item["suffixes"] = []
	var old = item.get("affixes", [])
	if typeof(old) != TYPE_ARRAY:
		return
	for entry in old:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var old_id := str(entry.get("id", ""))
		var new_id := str(OLD_MAP.get(old_id, old_id))
		if not AFFIXES.has(new_id):
			continue
		var data: Dictionary = AFFIXES[new_id]
		var value: float = float(entry.get("value", 0.0))
		var tier: int = int(entry.get("tier", 1))
		var bucket: Array = item["prefixes"] if str(data["type"]) == "prefix" else item["suffixes"]
		bucket.append({"id": new_id, "tier": tier, "value": value})
	_clamp_affixes(item)
	item.erase("affixes")

## 旧存档没有前后缀配额：先互借位置，多出来的直接裁掉，避免出现“后缀 2／1”
static func _clamp_affixes(item: Dictionary) -> void:
	if int(item.get("rarity", 0)) == 3:
		return
	var pre: Array = []
	var suf: Array = []
	# 先按词缀本身的类型归类，放错桶的条目要纠正（旧存档会把后缀塞进前缀）
	for a in item["prefixes"]:
		if typeof(a) == TYPE_DICTIONARY and AFFIXES.has(str(a.get("id", ""))):
			if str(AFFIXES[str(a["id"])]["type"]) == "prefix":
				pre.append(a)
			else:
				suf.append(a)
	for a in item["suffixes"]:
		if typeof(a) == TYPE_DICTIONARY and AFFIXES.has(str(a.get("id", ""))):
			if str(AFFIXES[str(a["id"])]["type"]) == "suffix":
				suf.append(a)
			else:
				pre.append(a)
	var mp := max_prefix(item)
	var ms := max_suffix(item)
	while pre.size() > mp:
		pre.pop_back()
	while suf.size() > ms:
		suf.pop_back()
	item["prefixes"] = pre
	item["suffixes"] = suf

static func normalize_all(list: Array) -> void:
	for it in list:
		if typeof(it) == TYPE_DICTIONARY:
			normalize_item(it)

static func slot_of(item: Dictionary) -> String:
	return str(item.get("slot", "weapon"))

static func prefix_count(item: Dictionary) -> int:
	normalize_item(item)
	return (item["prefixes"] as Array).size()

static func suffix_count(item: Dictionary) -> int:
	normalize_item(item)
	return (item["suffixes"] as Array).size()

static func max_prefix(item: Dictionary) -> int:
	return MAX_PREFIX[clampi(int(item.get("rarity", 0)), 0, 2)]

static func max_suffix(item: Dictionary) -> int:
	return MAX_SUFFIX[clampi(int(item.get("rarity", 0)), 0, 2)]

## prefixes then suffixes, each entry keeps its id for lookups
static func all_affixes(item: Dictionary) -> Array:
	normalize_item(item)
	var out: Array = []
	for a in item["prefixes"]:
		out.append(a)
	for a in item["suffixes"]:
		out.append(a)
	return out

static func pool_for(slot: String, type: String) -> Array:
	var pool: Array = []
	for id in AFFIXES.keys():
		var data: Dictionary = AFFIXES[id]
		if str(data["slot"]) == slot and str(data["type"]) == type:
			pool.append(str(id))
	return pool

# ---------------------------------------------------------------- generate

static func make_item(slot: String, rarity: int, ilvl: int) -> Dictionary:
	var bases: Array = BASES[slot]
	var base_name := str(bases[randi() % bases.size()])
	var item := {
		"slot": slot,
		"base": base_name,
		"rarity": rarity,
		"ilvl": ilvl,
		"quality": 0,
		"prefixes": [],
		"suffixes": [],
		"identified": true,
	}
	var want := 0
	if rarity == 1:
		want = 1 + randi() % 2
	elif rarity == 2:
		want = 3 + randi() % 4
	for i in range(want):
		add_random_affix(item)
	return item

static func make_unique(uid: String) -> Dictionary:
	if not UNIQUES.has(uid):
		uid = str(UNIQUES.keys()[0])
	var u: Dictionary = UNIQUES[uid]
	var item := {
		"slot": str(u["slot"]), "base": str(u["base"]), "rarity": 3,
		"ilvl": int(u.get("ilvl", 60)), "quality": 0,
		"prefixes": [], "suffixes": [], "unique": uid,
		"identified": true,
	}
	for m in u["mods"]:
		var entry := {
			"name": str(m["name"]), "stat": str(m["stat"]),
			"value": float(m["value"]), "fmt": str(m["fmt"]), "type": str(m["type"]),
		}
		if str(entry["type"]) == "prefix":
			(item["prefixes"] as Array).append(entry)
		else:
			(item["suffixes"] as Array).append(entry)
	return item

static func random_unique() -> Dictionary:
	var keys := UNIQUES.keys()
	return make_unique(str(keys[randi() % keys.size()]))

static func is_unique(item: Dictionary) -> bool:
	return int(item.get("rarity", 0)) == 3

## 未鉴定的装备词缀不生效、名字只显示底子，需要鉴定卷轴
static func is_identified(item: Dictionary) -> bool:
	return bool(item.get("identified", true))

static func unique_desc(item: Dictionary) -> String:
	var uid := str(item.get("unique", ""))
	if UNIQUES.has(uid):
		return str(UNIQUES[uid]["desc"])
	return ""

## Adds one affix; prefers a prefix while the prefix slot is free.
static func add_random_affix(item: Dictionary) -> bool:
	var want := "prefix"
	if prefix_count(item) >= max_prefix(item):
		want = "suffix"
	elif suffix_count(item) < max_suffix(item) and randf() < 0.45:
		want = "suffix"
	return add_affix(item, want)

static func add_affix(item: Dictionary, type: String) -> bool:
	var is_prefix := type == "prefix"
	var bucket: Array = item["prefixes"] if is_prefix else item["suffixes"]
	var room: int = max_prefix(item) if is_prefix else max_suffix(item)
	if bucket.size() >= room:
		return false

	var used: Array = []
	for a in item["prefixes"]:
		used.append(str(a["id"]))
	for a in item["suffixes"]:
		used.append(str(a["id"]))

	var free: Array = []
	for id in pool_for(slot_of(item), type):
		if not used.has(str(id)):
			free.append(str(id))
	if free.is_empty():
		return false

	var pick := str(free[randi() % free.size()])
	var data: Dictionary = AFFIXES[pick]
	var tier := tier_for(int(item["ilvl"]))
	var scale := 0.55 + 0.11 * float(tier)
	var value: float = lerpf(float(data["min"]), float(data["max"]), randf()) * scale
	value *= 1.0 + 0.05 * float(item.get("quality", 0))
	bucket.append({"id": pick, "tier": tier, "value": value})
	return true

## 工艺台：列出这件装备还能被指定附加的词缀（不含已满类型与已有词缀）
static func craft_options(item: Dictionary) -> Array:
	normalize_item(item)
	var out: Array = []
	if is_unique(item) or not is_identified(item):
		return out
	var slot := slot_of(item)
	var used: Array = []
	for a in item["prefixes"]:
		used.append(str(a.get("id", "")))
	for a in item["suffixes"]:
		used.append(str(a.get("id", "")))
	var tier := maxi(1, tier_for(int(item.get("ilvl", 1))))
	for type in ["prefix", "suffix"]:
		var room: bool = prefix_count(item) < max_prefix(item) if type == "prefix" else suffix_count(item) < max_suffix(item)
		if not room:
			continue
		for aid in pool_for(slot, type):
			if used.has(str(aid)):
				continue
			var data: Dictionary = AFFIXES[str(aid)]
			var scale := 0.55 + 0.11 * float(tier)
			var lo: float = float(data["min"]) * scale
			var hi: float = float(data["max"]) * scale
			out.append({
				"id": str(aid),
				"type": type,
				"name": str(data.get("name", aid)),
				"lo": lo,
				"hi": hi,
				"fmt": str(data.get("fmt", "%.0f")),
				"stat": str(data.get("stat", "")),
			})
	return out

## 工艺台落子：按真实 ilvl 档（不保底 T3）写入指定词缀
static func craft_affix(item: Dictionary, aid: String) -> bool:
	if not AFFIXES.has(aid) or is_unique(item) or not is_identified(item):
		return false
	var data: Dictionary = AFFIXES[aid]
	var is_pre := str(data["type"]) == "prefix"
	var bucket: Array = item["prefixes"] if is_pre else item["suffixes"]
	for a in bucket:
		if str(a.get("id", "")) == aid:
			return false
	var room: int = max_prefix(item) if is_pre else max_suffix(item)
	if bucket.size() >= room:
		return false
	var tier := maxi(1, tier_for(int(item.get("ilvl", 1))))
	var scale := 0.55 + 0.11 * float(tier)
	var value: float = lerpf(float(data["min"]), float(data["max"]), randf_range(0.72, 1.0)) * scale
	value *= 1.0 + 0.05 * float(item.get("quality", 0))
	bucket.append({"id": aid, "tier": tier, "value": value})
	return true

static func _essence_affix_id(cid: String, slot: String) -> String:
	if not ESSENCES.has(cid):
		return ""
	var ids: Array = ESSENCES[cid]["slot_ids"]
	for id in ids:
		if AFFIXES.has(str(id)) and str(AFFIXES[str(id)]["slot"]) == slot:
			return str(id)
	return ""

static func _add_specific_affix(item: Dictionary, aid: String) -> bool:
	if not AFFIXES.has(aid):
		return false
	var data: Dictionary = AFFIXES[aid]
	var is_pre := str(data["type"]) == "prefix"
	var bucket: Array = item["prefixes"] if is_pre else item["suffixes"]
	for a in bucket:
		if str(a.get("id", "")) == aid:
			return false
	var room: int = max_prefix(item) if is_pre else max_suffix(item)
	if bucket.size() >= room:
		return false
	var tier := maxi(3, tier_for(int(item["ilvl"])))
	var value: float = lerpf(float(data["min"]), float(data["max"]), randf_range(0.72, 1.0)) * (0.55 + 0.11 * float(tier))
	bucket.append({"id": aid, "tier": tier, "value": value})
	return true

static func reroll_affixes(item: Dictionary) -> void:
	item["prefixes"] = []
	item["suffixes"] = []
	var want := 0
	if int(item["rarity"]) == 1:
		want = 1 + randi() % 2
	elif int(item["rarity"]) == 2:
		want = 3 + randi() % 4
	for i in range(want):
		add_random_affix(item)

# ---------------------------------------------------------------- read

static func item_name(item: Dictionary) -> String:
	var rarity: int = clampi(int(item.get("rarity", 0)), 0, 3)
	if not is_identified(item):
		return "未鉴定 · " + str(item.get("base", "装备"))
	if rarity == 3:
		var uid := str(item.get("unique", ""))
		if UNIQUES.has(uid):
			return str(UNIQUES[uid]["name"])
		return str(item.get("base", ""))
	if rarity == 0:
		return str(item.get("base", ""))
	var bits: Array = []
	if prefix_count(item) > 0:
		bits.append(str(AFFIXES[str(item["prefixes"][0]["id"])]["name"]))
	bits.append(str(item.get("base", "")))
	if suffix_count(item) > 0:
		bits.append(str(AFFIXES[str(item["suffixes"][0]["id"])]["name"]))
	return " · ".join(bits)

static func affix_text(a: Dictionary) -> String:
	if not a.has("id"):
		return str(a.get("fmt", "")) % int(round(float(a.get("value", 0.0))))
	var aid := str(a.get("id", ""))
	if not AFFIXES.has(aid):
		return ""
	var data: Dictionary = AFFIXES[aid]
	return str(data["fmt"]) % int(round(float(a.get("value", 0.0))))

static func affix_text_tagged(a: Dictionary) -> String:
	var mark := "前" if is_prefix(a) else "后"
	var tier := int(a.get("tier", 1))
	return "%s%d · %s" % [mark, tier, affix_text(a)]

static func affix_name(a: Dictionary) -> String:
	var aid := str(a.get("id", ""))
	if not AFFIXES.has(aid):
		return ""
	return str(AFFIXES[aid]["name"])

static func is_prefix(a: Dictionary) -> bool:
	if not a.has("id"):
		return str(a.get("type", "prefix")) == "prefix"
	var aid := str(a.get("id", ""))
	if not AFFIXES.has(aid):
		return true
	return str(AFFIXES[aid]["type"]) == "prefix"

static func bonus_of(item: Dictionary) -> Dictionary:
	var bonus := {
		"damage_pct": 0.0, "cast_pct": 0.0, "crit_add": 0.0, "critmult_add": 0.0,
		"life_add": 0.0, "armour_add": 0.0, "res_add": 0.0, "regen_add": 0.0,
		"gold_pct": 0.0, "pickup_add": 0.0, "move_pct": 0.0,
	}
	if not is_identified(item):
		return bonus
	for a in all_affixes(item):
		if not a.has("id"):
			var ustat := str(a.get("stat", ""))
			if ustat != "":
				bonus[ustat] = float(bonus.get(ustat, 0.0)) + float(a.get("value", 0.0))
			continue
		var aid := str(a["id"])
		if not AFFIXES.has(aid):
			continue
		var stat := str(AFFIXES[aid]["stat"])
		bonus[stat] = float(bonus.get(stat, 0.0)) + float(a["value"])
	return bonus

# ---------------------------------------------------------------- crafting

static func apply_currency(cid: String, item: Dictionary) -> Dictionary:
	normalize_item(item)
	var rarity: int = int(item["rarity"])
	var p_max := max_prefix(item)
	var s_max := max_suffix(item)

	if cid == "wisdom":
		if is_identified(item):
			return {"ok": false, "msg": "这件装备已经鉴定过了"}
		item["identified"] = true
		return {"ok": true, "msg": "鉴定完成"}
	if cid == "prism":
		return {"ok": false, "msg": "棱镜只能用在技能石上，去技能页使用"}
	if not is_identified(item):
		return {"ok": false, "msg": "装备未鉴定，先用鉴定卷轴"}

	if rarity == 3:
		if cid == "divine":
			for bucket in [item["prefixes"], item["suffixes"]]:
				for a in bucket:
					if not a.has("id"):
						a["value"] = maxf(1.0, float(a["value"]) * randf_range(0.9, 1.16))
			return {"ok": true, "msg": "暗金数值已重掷（±15%）"}
		if cid == "quality":
			var q: int = mini(20, int(item.get("quality", 0)) + 5)
			item["quality"] = q
			return {"ok": true, "msg": "品质提升到 %d%%" % q}
		return {"ok": false, "msg": "暗金装备只能用神圣石改数值、品质石加品质"}

	if cid.begins_with("ess_"):
		if rarity > 1:
			return {"ok": false, "msg": "精华只能用在普通或魔法装备上"}
		var picked := _essence_affix_id(cid, slot_of(item))
		if picked == "":
			return {"ok": false, "msg": "这件装备没有对应的精华词缀"}
		item["rarity"] = 2
		_add_specific_affix(item, picked)
		add_random_affix(item)
		return {"ok": true, "msg": "精华 → 稀有装备，保底附上 %s" % str(AFFIXES[picked]["name"])}

	match cid:
		"transmute":
			if rarity != 0:
				return {"ok": false, "msg": "蜕变石只能用于普通装备"}
			item["rarity"] = 1
			item["prefixes"] = []
			item["suffixes"] = []
			add_affix(item, "prefix" if randf() < 0.6 else "suffix")
			return {"ok": true, "msg": "升级为魔法装备（1 条词缀）"}
		"augment":
			if rarity != 1:
				return {"ok": false, "msg": "增幅石只能用于魔法装备"}
			if prefix_count(item) >= p_max and suffix_count(item) >= s_max:
				return {"ok": false, "msg": "该装备前缀和后缀都已满"}
			if not add_random_affix(item):
				return {"ok": false, "msg": "没有可用词缀空间"}
			return {"ok": true, "msg": "补上 1 条词缀"}
		"alteration":
			if rarity != 1:
				return {"ok": false, "msg": "改造石只能用于魔法装备"}
			reroll_affixes(item)
			return {"ok": true, "msg": "重洗魔法词缀"}
		"regal":
			if rarity != 1:
				return {"ok": false, "msg": "富豪石只能用于魔法装备"}
			item["rarity"] = 2
			var gained := add_random_affix(item)
			return {"ok": true, "msg": "升级为稀有装备，新增 1 条词缀" if gained else "升级为稀有装备（词缀已满）"}
		"alchemy":
			if rarity != 0:
				return {"ok": false, "msg": "点金石只能用于普通装备"}
			item["rarity"] = 2
			item["prefixes"] = []
			item["suffixes"] = []
			var got := 0
			for i in range(4):
				if add_random_affix(item):
					got += 1
			return {"ok": true, "msg": "升级为稀有装备（%d 条词缀）" % got}
		"chaos":
			if rarity != 2:
				return {"ok": false, "msg": "混沌石只能用于稀有装备"}
			reroll_affixes(item)
			return {"ok": true, "msg": "重洗稀有装备全部词缀"}
		"exalt":
			if rarity != 2:
				return {"ok": false, "msg": "崇高石只能用于稀有装备"}
			if prefix_count(item) < p_max:
				add_affix(item, "prefix")
				return {"ok": true, "msg": "新增 1 条前缀"}
			if suffix_count(item) < s_max:
				add_affix(item, "suffix")
				return {"ok": true, "msg": "新增 1 条后缀"}
			return {"ok": false, "msg": "前缀和后缀均已满"}
		"divine":
			if rarity == 0:
				return {"ok": false, "msg": "普通装备没有词缀"}
			for a in all_affixes(item):
				var data: Dictionary = AFFIXES[str(a["id"])]
				var tier: int = int(a["tier"])
				var scale := 0.55 + 0.11 * float(tier)
				a["value"] = lerpf(float(data["min"]), float(data["max"]), randf()) * scale
			return {"ok": true, "msg": "重掷全部词缀数值"}
		"annul":
			if all_affixes(item).is_empty():
				return {"ok": false, "msg": "没有词缀可以剥离"}
			var use_prefix := prefix_count(item) > 0 and (suffix_count(item) == 0 or randf() < 0.5)
			var bucket: Array = item["prefixes"] if use_prefix else item["suffixes"]
			bucket.remove_at(randi() % bucket.size())
			if all_affixes(item).is_empty():
				item["rarity"] = 0
			return {"ok": true, "msg": "移除 1 条%s" % ("前缀" if use_prefix else "后缀")}
		"scour":
			if rarity == 0:
				return {"ok": false, "msg": "装备已经是普通品质"}
			item["rarity"] = 0
			item["prefixes"] = []
			item["suffixes"] = []
			return {"ok": true, "msg": "清空词缀回到普通"}
		"chance":
			if rarity != 0:
				return {"ok": false, "msg": "机会石只能用于普通装备"}
			var r := randf()
			if r < 0.45:
				return {"ok": true, "msg": "没有发生变化"}
			if r < 0.85:
				item["rarity"] = 1
				item["prefixes"] = []
				item["suffixes"] = []
				add_random_affix(item)
				return {"ok": true, "msg": "升级为魔法装备"}
			item["rarity"] = 2
			item["prefixes"] = []
			item["suffixes"] = []
			for i in range(4):
				add_random_affix(item)
			return {"ok": true, "msg": "升级为稀有装备"}
		"quality":
			if int(item["quality"]) >= 20:
				return {"ok": false, "msg": "品质已达上限 20%"}
			var before := int(item["quality"])
			item["quality"] = mini(20, before + 5)
			if int(item["quality"]) % 10 == 0:
				for a in all_affixes(item):
					a["value"] = float(a["value"]) * 1.05
			return {"ok": true, "msg": "品质 %d%% → %d%%" % [before, int(item["quality"])]}
	return {"ok": false, "msg": "未知通货"}

# ---------------------------------------------------------------- economy

static func sell_value(item: Dictionary) -> int:
	var rarity: int = clampi(int(item.get("rarity", 0)), 0, 3)
	var base: float = float([6.0, 22.0, 68.0, 150.0][rarity])
	var ilvl := maxi(1, int(item.get("ilvl", 1)))
	var quality := int(item.get("quality", 0))
	var value: float = base * (1.0 + float(ilvl) * 0.05) * (1.0 + float(quality) * 0.03)
	if rarity > 0:
		value *= 1.0 + 0.04 * float(prefix_count(item) + suffix_count(item))
	if not is_identified(item):
		value *= 0.6
	return maxi(2, int(round(value)))

static func decompose_parts(item: Dictionary) -> Array:
	var rarity: int = clampi(int(item.get("rarity", 0)), 0, 3)
	var parts: Array = []
	if rarity == 3:
		parts.append({"id": "chaos", "count": 2})
		if randf() < 0.35:
			parts.append({"id": "exalt", "count": 1})
		return parts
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
