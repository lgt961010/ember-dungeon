extends RefCounted

## Gems: active skill gems, support gems and element helpers.

const ACTIVE := {
	"bolt": {"name": "闪电箭", "element": "lightning", "dmg": 1.0, "shots": 0, "chain": 0, "speed": 1.0},
	"arc": {"name": "电弧", "element": "lightning", "dmg": 0.78, "shots": 0, "chain": 2, "speed": 1.1},
	"fireball": {"name": "火球术", "element": "fire", "dmg": 1.35, "shots": 0, "chain": 0, "speed": 0.82},
	"ice_shard": {"name": "冰霜箭", "element": "cold", "dmg": 1.05, "shots": 0, "chain": 0, "speed": 1.0},
	"nova": {"name": "雷霆新星", "element": "lightning", "dmg": 0.72, "shots": 3, "chain": 0, "speed": 0.92},
}

const SUPPORT := {
	"multi": {"name": "多重投射", "desc": "弹道 +1"},
	"chain": {"name": "连锁", "desc": "连锁 +1"},
	"faster": {"name": "快速施法", "desc": "施法速度 +18%"},
	"wide": {"name": "范围扩大", "desc": "命中与连锁范围 +30%"},
	"crit": {"name": "暴击强化", "desc": "暴击率 +7%"},
	"fire_infuse": {"name": "火焰灌注", "desc": "附加火焰伤害，命中点燃"},
	"cold_infuse": {"name": "冰霜灌注", "desc": "附加冰霜伤害，命中冰缓"},
	"lightning_infuse": {"name": "感电灌注", "desc": "附加闪电伤害，命中感电"},
}

const ACTIVE_IDS := ["bolt", "arc", "fireball", "ice_shard", "nova"]
const SUPPORT_IDS := ["multi", "chain", "faster", "wide", "crit", "fire_infuse", "cold_infuse", "lightning_infuse"]

static func active_name(id: String) -> String:
	if ACTIVE.has(id):
		return str(ACTIVE[id]["name"])
	return "闪电箭"

static func support_name(id: String) -> String:
	if SUPPORT.has(id):
		return str(SUPPORT[id]["name"])
	return id

static func element_color(el: String) -> Color:
	if el == "fire":
		return Color(1.0, 0.56, 0.20)
	if el == "cold":
		return Color(0.52, 0.86, 1.0)
	if el == "lightning":
		return Color(0.75, 0.72, 1.0)
	return Color(0.9, 0.9, 0.9)

static func random_active() -> String:
	return str(ACTIVE_IDS[randi() % ACTIVE_IDS.size()])

static func random_support() -> String:
	return str(SUPPORT_IDS[randi() % SUPPORT_IDS.size()])
