extends RefCounted

## Classes: 7 个初始职业（v13），照《流放之路》的七职业结构做机制对齐：
## 主属性、起始属性点、起始技能石、天赋盘起点扇区、起始被动加成。

const LIST := [
	{
		"id": "marauder", "name": "蛮荒者", "sub": "力量 · 近战", "sector": 0,
		"str": 30, "dex": 14, "int": 14,
		"skill": "heavy", "skill_name": "重击",
		"bonus": {"hp_pct": 6.0, "armour_add": 4.0},
		"desc": "皮糙肉厚，从重击起手。天赋盘方面走左上的力量区，生命与减伤节点最密。",
		"color": [0.95, 0.55, 0.35],
	},
	{
		"id": "duelist", "name": "决斗者", "sub": "力量/敏捷 · 近战", "sector": 1,
		"str": 22, "dex": 22, "int": 14,
		"skill": "cleave", "skill_name": "横扫",
		"bonus": {"damage_pct": 6.0, "cast_pct": 4.0},
		"desc": "力敏双修，横扫起手。近战与攻速双线，适合爱贴身砍的打法。",
		"color": [0.98, 0.78, 0.35],
	},
	{
		"id": "ranger", "name": "游侠", "sub": "敏捷 · 投射", "sector": 2,
		"str": 14, "dex": 30, "int": 14,
		"skill": "rapid", "skill_name": "连射箭",
		"bonus": {"move_pct": 6.0, "pickup_add": 60.0},
		"desc": "腿快箭密，连射箭起手。天赋盘右上是敏捷区，暴击与移速节点集中。",
		"color": [0.45, 0.95, 0.65],
	},
	{
		"id": "shadow", "name": "暗影", "sub": "敏捷/智慧 · 混沌", "sector": 3,
		"str": 14, "dex": 22, "int": 22,
		"skill": "venom", "skill_name": "毒液箭",
		"bonus": {"crit_add": 4.0, "damage_pct": 4.0},
		"desc": "敏智兼修，毒液箭起手。暴击与持续伤害的混合路线。",
		"color": [0.70, 0.55, 0.98],
	},
	{
		"id": "witch", "name": "女巫", "sub": "智慧 · 元素", "sector": 4,
		"str": 14, "dex": 14, "int": 30,
		"skill": "fireball", "skill_name": "火球",
		"bonus": {"mana_add": 25.0, "element_pct": 10.0},
		"desc": "魔力充沛，火球起手。天赋盘下方是智慧区，元素与魔力节点最密。",
		"color": [0.42, 0.72, 1.0],
	},
	{
		"id": "templar", "name": "圣堂", "sub": "力量/智慧 · 神圣", "sector": 5,
		"str": 22, "dex": 14, "int": 22,
		"skill": "holy", "skill_name": "圣光震荡",
		"bonus": {"hp_pct": 4.0, "regen_add": 1.0, "mana_add": 10.0},
		"desc": "又肉又稳，圣光震荡起手。生命与魔力并重，续航最强。",
		"color": [1.0, 0.92, 0.62],
	},
	{
		"id": "scion", "name": "贵族", "sub": "全属性 · 全能", "sector": 6,
		"str": 19, "dex": 19, "int": 19,
		"skill": "bolt", "skill_name": "闪电箭",
		"bonus": {"damage_pct": 3.0, "hp_pct": 3.0, "mana_add": 6.0},
		"desc": "三属性均衡，闪电箭起手。起点在天赋盘最外侧的缝合处，哪边都能走。",
		"color": [0.85, 0.85, 0.95],
	},
]

static func ids() -> Array:
	var out: Array = []
	for c in LIST:
		out.append(str(c["id"]))
	return out

static func get_def(id: String) -> Dictionary:
	for c in LIST:
		if str(c["id"]) == id:
			return c
	return {}

static func default_class() -> Dictionary:
	return LIST[0]

static func class_name_of(id: String) -> String:
	var c := get_def(id)
	if c.is_empty():
		return "未选择"
	return str(c["name"])

static func sector_of(id: String) -> int:
	var c := get_def(id)
	if c.is_empty():
		return 6
	return int(c["sector"])
