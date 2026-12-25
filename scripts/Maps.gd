extends RefCounted

## Maps: 12 selectable maps instead of one endless ladder.
## Each map has its own theme, density and loot profile; affixes are re-rolled
## every time you enter, so the same map still plays differently.

const MAPS := [
	{"id": "ford", "name": "干涸浅滩", "tier": 1, "theme": Color(0.10, 0.16, 0.22), "count": 1.00, "loot": 1.00, "rarity": 1.00, "boss": "浅滩守望", "desc": "开阔水洼，敌人稀但掉得稳，适合起手"},
	{"id": "forest", "name": "焦黑林道", "tier": 2, "theme": Color(0.09, 0.14, 0.12), "count": 1.10, "loot": 1.04, "rarity": 1.02, "boss": "烧林者", "desc": "窄道容易被围，火系敌人偏多"},
	{"id": "mine", "name": "碎石矿坑", "tier": 3, "theme": Color(0.13, 0.12, 0.14), "count": 1.15, "loot": 1.08, "rarity": 1.05, "boss": "矿坑监工", "desc": "掉通货更勤，精英密度高"},
	{"id": "swamp", "name": "腐叶沼泽", "tier": 4, "theme": Color(0.08, 0.15, 0.10), "count": 1.20, "loot": 1.10, "rarity": 1.06, "boss": "沼心", "desc": "腐蚀伤害高，血量厚"},
	{"id": "ruins", "name": "灰烬废墟", "tier": 5, "theme": Color(0.14, 0.12, 0.11), "count": 1.22, "loot": 1.15, "rarity": 1.10, "boss": "废墟残王", "desc": "装备掉率明显高一档"},
	{"id": "valley", "name": "冰封溪谷", "tier": 6, "theme": Color(0.10, 0.15, 0.20), "count": 1.26, "loot": 1.18, "rarity": 1.12, "boss": "霜溪巨兽", "desc": "冰缓满地，跑不动就危险"},
	{"id": "altar", "name": "血纹祭坛", "tier": 7, "theme": Color(0.17, 0.10, 0.12), "count": 1.30, "loot": 1.22, "rarity": 1.16, "boss": "祭坛执刀人", "desc": "怪物伤害极高，掉落也高"},
	{"id": "highland", "name": "雷鸣高原", "tier": 8, "theme": Color(0.11, 0.13, 0.20), "count": 1.34, "loot": 1.26, "rarity": 1.18, "boss": "雷牧", "desc": "感电横行，节奏最快"},
	{"id": "corridor", "name": "幽影回廊", "tier": 9, "theme": Color(0.09, 0.10, 0.17), "count": 1.38, "loot": 1.30, "rarity": 1.22, "boss": "回廊之影", "desc": "暗影怪成群，考验范围伤害"},
	{"id": "magma", "name": "熔火深坑", "tier": 10, "theme": Color(0.19, 0.11, 0.09), "count": 1.42, "loot": 1.35, "rarity": 1.26, "boss": "熔心", "desc": "火伤叠得狠，暗金率上浮"},
	{"id": "void", "name": "虚空裂口", "tier": 11, "theme": Color(0.13, 0.09, 0.19), "count": 1.46, "loot": 1.40, "rarity": 1.30, "boss": "裂口守望者", "desc": "词缀更凶，回报也更高"},
	{"id": "throne", "name": "王座之厅", "tier": 12, "theme": Color(0.16, 0.13, 0.20), "count": 1.50, "loot": 1.48, "rarity": 1.36, "boss": "空王座", "desc": "终局图，只有最强的一档"},
]

## 地图物品化（v14）：每张图是一张"地图物品"，带品质、稀有度与固定词缀。
const MAP_MODS := [
	{"name": "怪物生命", "kind": "hp", "min": 20.0, "max": 45.0},
	{"name": "怪物伤害", "kind": "dmg", "min": 15.0, "max": 35.0},
	{"name": "怪物数量", "kind": "count", "min": 25.0, "max": 55.0},
	{"name": "掉落数量", "kind": "loot", "min": 30.0, "max": 70.0},
	{"name": "物品稀有度", "kind": "rarity", "min": 40.0, "max": 90.0},
	{"name": "怪物速度", "kind": "speed", "min": 10.0, "max": 22.0},
]

const RARITY := {
	"normal": {"name": "白图", "color": [0.82, 0.86, 0.92], "mods": 0},
	"magic": {"name": "蓝图", "color": [0.45, 0.72, 1.0], "mods": 2},
	"rare": {"name": "黄图", "color": [1.0, 0.82, 0.32], "mods": 4},
}

const MAX_QUALITY := 20
const MAX_SEXTANTS := 3

static func empty_state() -> Dictionary:
	return {"quality": 0, "rarity": "normal", "mods": []}

static func state_of(states: Dictionary, id: String) -> Dictionary:
	var raw = states.get(id, null)
	if typeof(raw) != TYPE_DICTIONARY:
		return empty_state()
	var st: Dictionary = raw
	if not st.has("quality"):
		st["quality"] = 0
	if not st.has("rarity"):
		st["rarity"] = "normal"
	if not st.has("mods") or typeof(st["mods"]) != TYPE_ARRAY:
		st["mods"] = []
	return st

static func rarity_color(rarity: String) -> Color:
	var r: Dictionary = RARITY.get(rarity, RARITY["normal"])
	var arr: Array = r["color"]
	return Color(float(arr[0]), float(arr[1]), float(arr[2]))

static func rarity_name(rarity: String) -> String:
	var r: Dictionary = RARITY.get(rarity, RARITY["normal"])
	return str(r["name"])

static func roll_mods(tier: int, count: int) -> Array:
	var pool: Array = MAP_MODS.duplicate()
	pool.shuffle()
	var out: Array = []
	for i in range(mini(count, pool.size())):
		var mod: Dictionary = pool[i]
		var v: float = randf_range(float(mod["min"]), float(mod["max"]))
		v *= 1.0 + 0.05 * float(maxi(1, tier) - 1)
		out.append({"name": str(mod["name"]), "kind": str(mod["kind"]), "value": v})
	return out

static func mods_text(mods: Array) -> String:
	if mods.is_empty():
		return "无词缀"
	var bits: Array = []
	for m in mods:
		if typeof(m) != TYPE_DICTIONARY:
			continue
		bits.append("%s +%d%%" % [str(m.get("name", "?")), int(round(float(m.get("value", 0.0))))])
	return "　".join(bits)

static func all() -> Array:
	return MAPS

static func ids() -> Array:
	var out: Array = []
	for m in MAPS:
		out.append(str(m["id"]))
	return out

static func get_map(id: String) -> Dictionary:
	for m in MAPS:
		if str(m["id"]) == id:
			return m
	return MAPS[0]

static func tier_of(id: String) -> int:
	return int(get_map(id)["tier"])

static func name_of(id: String) -> String:
	return str(get_map(id)["name"])

## 解锁规则：T1 起手，最高通关 T 决定能进下一档
static func unlocked(id: String, best: int) -> bool:
	return int(get_map(id)["tier"]) <= maxi(1, best) + 1
