extends RefCounted

## Gems: the character owns one starting skill. Support skills are linked onto it
## and morph the skill (shape / colour / behaviour), they are not number bumps.

const START_SKILL := "bolt"
const MAX_SUPPORTS := 6

const ACTIVE := {
	"bolt": {"name": "闪电箭", "element": "lightning", "dmg": 1.0, "speed": 1.0},
}

## morph = the projectile / cast actually changes; boost = numbers only.
const SUPPORT := {
	"multi": {"name": "多重投射", "desc": "弹道 +1，扇形散开", "color": Color(0.55, 0.88, 1.0), "morph": true},
	"barrage": {"name": "弹幕散射", "desc": "一次 5 发扇形齐射", "color": Color(1.0, 0.78, 0.35), "morph": true},
	"chain": {"name": "连锁弹射", "desc": "命中后弹向附近敌人", "color": Color(0.62, 0.78, 1.0), "morph": true},
	"split": {"name": "分裂弹", "desc": "命中后向两侧分裂", "color": Color(0.75, 0.95, 0.60), "morph": true},
	"huge": {"name": "巨型弹体", "desc": "弹体变大，伤害 +15%", "color": Color(1.0, 0.62, 0.35), "morph": true},
	"homing": {"name": "追踪弹道", "desc": "弹体强转向追敌", "color": Color(0.85, 0.75, 1.0), "morph": true},
	"faster": {"name": "快速施法", "desc": "施法速度 +18%", "color": Color(1.0, 0.86, 0.45), "morph": false},
	"wide": {"name": "范围扩大", "desc": "命中与连锁范围 +30%", "color": Color(0.55, 0.95, 0.85), "morph": false},
	"crit": {"name": "暴击强化", "desc": "暴击率 +7%", "color": Color(1.0, 0.92, 0.50), "morph": false},
	"fire_infuse": {"name": "火焰灌注", "desc": "附带火焰，命中点燃", "color": Color(1.0, 0.56, 0.20), "morph": true},
	"cold_infuse": {"name": "冰霜灌注", "desc": "附带冰霜，命中冰缓", "color": Color(0.52, 0.86, 1.0), "morph": true},
	"lightning_infuse": {"name": "感电灌注", "desc": "附带闪电，命中感电", "color": Color(0.78, 0.72, 1.0), "morph": true},
}

const SUPPORT_ORDER := ["multi", "barrage", "chain", "split", "huge", "homing", "faster", "wide", "crit", "fire_infuse", "cold_infuse", "lightning_infuse"]
const SUPPORT_IDS := SUPPORT_ORDER

static func active_name(id: String) -> String:
	if ACTIVE.has(id):
		return str(ACTIVE[id]["name"])
	return "闪电箭"

static func support_name(id: String) -> String:
	if SUPPORT.has(id):
		return str(SUPPORT[id]["name"])
	return id

static func support_color(id: String) -> Color:
	if SUPPORT.has(id):
		return SUPPORT[id]["color"]
	return Color(0.7, 0.85, 1.0)

static func support_desc(id: String) -> String:
	if SUPPORT.has(id):
		return str(SUPPORT[id]["desc"])
	return ""

static func is_morph(id: String) -> bool:
	if SUPPORT.has(id):
		return bool(SUPPORT[id]["morph"])
	return false

static func element_color(el: String) -> Color:
	if el == "fire":
		return Color(1.0, 0.56, 0.20)
	if el == "cold":
		return Color(0.52, 0.86, 1.0)
	if el == "lightning":
		return Color(0.75, 0.72, 1.0)
	return Color(0.9, 0.9, 0.9)

static func random_support() -> String:
	return str(SUPPORT_ORDER[randi() % SUPPORT_ORDER.size()])
