extends RefCounted

## Gems: 24 active skill gems + 22 support gems.
## A support only links when its `need` tags are all present on the active skill,
## and a linked support changes shape, not just numbers wherever it says morph.

const START_SKILL := "bolt"
const MAX_SUPPORTS := 6

## behavior: proj / melee / nova / ground / beam
## cast: 施法间隔倍率（越小越快）  dmg: 伤害倍率  mana: 耗魔倍率
const ACTIVE := {
	# ---- 投射物 ----
	"bolt": {"name": "闪电箭", "el": "lightning", "behavior": "proj", "dmg": 1.00, "cast": 1.00, "mana": 1.00, "tags": ["proj"], "desc": "基础电弧弹，可被辅助改成各种形态"},
	"arrow": {"name": "穿甲箭", "el": "none", "behavior": "proj", "dmg": 1.75, "cast": 1.35, "mana": 1.10, "tags": ["proj", "attack"], "desc": "慢但重，单发伤害高"},
	"rapid": {"name": "连射箭", "el": "none", "behavior": "proj", "dmg": 0.58, "cast": 0.55, "mana": 0.85, "tags": ["proj", "attack"], "desc": "极快攻速，靠数量压伤害"},
	"burning": {"name": "燃烧箭", "el": "fire", "behavior": "proj", "dmg": 0.92, "cast": 1.10, "mana": 1.05, "tags": ["proj", "fire"], "desc": "命中点燃，火系底色"},
	"frost": {"name": "冰霜箭", "el": "cold", "behavior": "proj", "dmg": 0.90, "cast": 1.05, "mana": 1.05, "tags": ["proj", "cold"], "desc": "命中冰缓，减速"},
	"venom": {"name": "毒液箭", "el": "chaos", "behavior": "proj", "dmg": 0.76, "cast": 0.95, "mana": 0.95, "tags": ["proj", "chaos"], "desc": "低直伤，附带持续腐蚀"},
	"fireball": {"name": "火球", "el": "fire", "behavior": "proj", "dmg": 1.18, "cast": 1.28, "mana": 1.20, "tags": ["proj", "fire"], "desc": "命中后原地爆开，波及周围"},
	"icicle": {"name": "冰棱", "el": "cold", "behavior": "proj", "dmg": 1.05, "cast": 1.12, "mana": 1.10, "tags": ["proj", "cold"], "desc": "自带穿透，打直线队列"},
	"spark": {"name": "电火花", "el": "lightning", "behavior": "proj", "dmg": 0.70, "cast": 0.80, "mana": 0.90, "tags": ["proj", "lightning"], "desc": "弹速慢、乱跳，覆盖广"},
	"shadow": {"name": "暗影箭", "el": "chaos", "behavior": "proj", "dmg": 1.10, "cast": 1.15, "mana": 1.10, "tags": ["proj", "chaos"], "desc": "暗影质弹体，穿透感强"},
	# ---- 近战 ----
	"cleave": {"name": "横扫", "el": "none", "behavior": "melee", "dmg": 1.30, "cast": 1.00, "mana": 1.00, "tags": ["melee", "attack"], "desc": "前方扇形一刀，打一片"},
	"slam": {"name": "裂地", "el": "none", "behavior": "melee", "dmg": 2.00, "cast": 1.60, "mana": 1.25, "tags": ["melee", "attack"], "desc": "前方窄长重击，慢但很痛"},
	"whirl": {"name": "旋风", "el": "none", "behavior": "melee", "dmg": 0.88, "cast": 0.85, "mana": 1.05, "tags": ["melee", "attack"], "desc": "绕自身一圈，贴身清怪"},
	"heavy": {"name": "重击", "el": "fire", "behavior": "melee", "dmg": 1.80, "cast": 1.45, "mana": 1.20, "tags": ["melee", "fire"], "desc": "带火的重击，命中点燃"},
	# ---- 环形爆发 ----
	"ice_nova": {"name": "冰霜新星", "el": "cold", "behavior": "nova", "dmg": 1.20, "cast": 1.30, "mana": 1.20, "tags": ["nova", "cold"], "desc": "以自身为中心的冰环"},
	"magma": {"name": "熔岩爆裂", "el": "fire", "behavior": "nova", "dmg": 1.42, "cast": 1.40, "mana": 1.25, "tags": ["nova", "fire"], "desc": "脚下炸开岩浆，近身最强"},
	"thunder": {"name": "雷暴", "el": "lightning", "behavior": "nova", "dmg": 1.00, "cast": 1.25, "mana": 1.15, "tags": ["nova", "lightning"], "desc": "周身落雷，随机点爆"},
	"holy": {"name": "圣光震荡", "el": "none", "behavior": "nova", "dmg": 1.12, "cast": 1.20, "mana": 1.10, "tags": ["nova"], "desc": "无属性的冲击波，稳定"},
	# ---- 地面 ----
	"fire_rain": {"name": "火焰之雨", "el": "fire", "behavior": "ground", "dmg": 0.62, "cast": 1.50, "mana": 1.25, "tags": ["ground", "fire", "duration"], "desc": "在敌群上留下火海，持续烧"},
	"poison_cloud": {"name": "腐蚀云", "el": "chaos", "behavior": "ground", "dmg": 0.52, "cast": 1.50, "mana": 1.20, "tags": ["ground", "chaos", "duration"], "desc": "毒云久留，站里面掉血"},
	"frost_ground": {"name": "冰霜领域", "el": "cold", "behavior": "ground", "dmg": 0.46, "cast": 1.40, "mana": 1.15, "tags": ["ground", "cold", "duration"], "desc": "冰面持续伤并减速"},
	# ---- 射线 ----
	"arc": {"name": "电弧", "el": "lightning", "behavior": "beam", "dmg": 0.85, "cast": 0.90, "mana": 1.00, "tags": ["beam", "lightning"], "desc": "指向最近的链状电击"},
	"death_ray": {"name": "死亡射线", "el": "chaos", "behavior": "beam", "dmg": 1.60, "cast": 1.50, "mana": 1.30, "tags": ["beam", "chaos"], "desc": "贯穿一条直线，暗影腐蚀"},
	"light_ray": {"name": "圣光射线", "el": "none", "behavior": "beam", "dmg": 1.32, "cast": 1.35, "mana": 1.20, "tags": ["beam"], "desc": "笔直光束，穿透所有敌人"},
}

const ACTIVE_ORDER := [
	"bolt", "arrow", "rapid", "burning", "frost", "venom", "fireball", "icicle", "spark", "shadow",
	"cleave", "slam", "whirl", "heavy",
	"ice_nova", "magma", "thunder", "holy",
	"fire_rain", "poison_cloud", "frost_ground",
	"arc", "death_ray", "light_ray",
]

## need: 主技能必须同时带这些 tag 才能连上（空数组 = 任何技能都能连）
const SUPPORT := {
	# 通用
	"faster": {"name": "快速施法", "desc": "施法速度 +18%", "color": Color(1.0, 0.86, 0.45), "need": [], "morph": false},
	"wide": {"name": "范围扩大", "desc": "命中与连锁范围 +30%", "color": Color(0.55, 0.95, 0.85), "need": [], "morph": false},
	"crit": {"name": "暴击强化", "desc": "暴击率 +7%", "color": Color(1.0, 0.92, 0.50), "need": [], "morph": false},
	"empower": {"name": "强化", "desc": "视为技能石等级 +2", "color": Color(0.95, 0.70, 1.0), "need": [], "morph": false},
	"controlled": {"name": "控制破坏", "desc": "不能暴击，伤害 +52%", "color": Color(0.85, 0.55, 0.95), "need": [], "morph": false},
	"echo": {"name": "回响", "desc": "施法重复一次，伤害 -22%", "color": Color(0.62, 0.88, 1.0), "need": [], "morph": true},
	"leech": {"name": "生命吸取", "desc": "伤害的 4% 转化为生命", "color": Color(0.95, 0.40, 0.52), "need": [], "morph": false},
	# 投射物专属
	"multi": {"name": "多重投射", "desc": "投射物 +1，扇形散开", "color": Color(0.55, 0.88, 1.0), "need": ["proj"], "morph": true},
	"barrage": {"name": "弹幕散射", "desc": "一次 5 发扇形齐射", "color": Color(1.0, 0.78, 0.35), "need": ["proj"], "morph": true},
	"chain": {"name": "连锁弹射", "desc": "命中后弹向附近敌人", "color": Color(0.62, 0.78, 1.0), "need": ["proj"], "morph": true},
	"split": {"name": "分裂弹", "desc": "命中后向两侧分裂", "color": Color(0.75, 0.95, 0.60), "need": ["proj"], "morph": true},
	"pierce": {"name": "穿透", "desc": "多穿透 2 个目标", "color": Color(0.90, 0.90, 0.70), "need": ["proj"], "morph": true},
	"huge": {"name": "巨型弹体", "desc": "弹体变大，伤害 +15%", "color": Color(1.0, 0.62, 0.35), "need": ["proj"], "morph": true},
	"homing": {"name": "追踪弹道", "desc": "弹体强转向追敌", "color": Color(0.85, 0.75, 1.0), "need": ["proj"], "morph": true},
	"fork": {"name": "分叉", "desc": "命中时分出 2 道小弹", "color": Color(0.70, 1.0, 0.80), "need": ["proj"], "morph": true},
	"swift_shot": {"name": "疾速弹道", "desc": "弹速 +55%", "color": Color(0.80, 0.95, 1.0), "need": ["proj"], "morph": false},
	"heavy_shot": {"name": "重弹", "desc": "弹速 -30%，伤害 +45%", "color": Color(1.0, 0.55, 0.42), "need": ["proj"], "morph": false},
	# 元素灌注
	"fire_infuse": {"name": "火焰灌注", "desc": "附带火焰，命中点燃", "color": Color(1.0, 0.56, 0.20), "need": [], "morph": true},
	"cold_infuse": {"name": "冰霜灌注", "desc": "附带冰霜，命中冰缓", "color": Color(0.52, 0.86, 1.0), "need": [], "morph": true},
	"lightning_infuse": {"name": "感电灌注", "desc": "附带闪电，命中感电", "color": Color(0.78, 0.72, 1.0), "need": [], "morph": true},
	# 地面 / 火焰
	"lasting": {"name": "延绵", "desc": "地面持续 +60%，范围 +20%", "color": Color(0.72, 1.0, 0.65), "need": ["ground"], "morph": false},
	"ignite_boost": {"name": "燃烧加剧", "desc": "点燃伤害 +80%", "color": Color(1.0, 0.48, 0.20), "need": ["fire"], "morph": false},
}

const SUPPORT_ORDER := [
	"faster", "wide", "crit", "empower", "controlled", "echo", "leech",
	"multi", "barrage", "chain", "split", "pierce", "huge", "homing", "fork", "swift_shot", "heavy_shot",
	"fire_infuse", "cold_infuse", "lightning_infuse",
	"lasting", "ignite_boost",
]
const SUPPORT_IDS := SUPPORT_ORDER

# ---------------------------------------------------------------- active skills

static func active_name(id: String) -> String:
	if ACTIVE.has(id):
		return str(ACTIVE[id]["name"])
	return "闪电箭"

static func active_desc(id: String) -> String:
	if ACTIVE.has(id):
		return str(ACTIVE[id]["desc"])
	return ""

static func active_tags(id: String) -> Array:
	if ACTIVE.has(id):
		return ACTIVE[id]["tags"]
	return ["proj"]

static func active_element(id: String) -> String:
	if ACTIVE.has(id):
		return str(ACTIVE[id]["el"])
	return "lightning"

static func behavior_of(id: String) -> String:
	if ACTIVE.has(id):
		return str(ACTIVE[id]["behavior"])
	return "proj"

## ---------------------------------------------------------------- 宝石品质
## 仿 PoE 的品质词条：品质 0~20%，每点品质给这颗宝石的专属加成。
## 一条来自技能形态（behavior），一条来自元素（element），两条都吃品质。
## 返回 {"dmg","range","cast","duration","ignite","chill","shock","text"}，
## 倍率是"小数增量"，例如 dmg = 0.18 表示伤害 +18%。
static func quality_info(id: String, quality: int) -> Dictionary:
	var q: float = float(clampi(quality, 0, 20))
	var out := {"dmg": 0.0, "range": 0.0, "cast": 0.0, "duration": 0.0, "ignite": 0.0, "chill": 0.0, "shock": 0.0, "text": ""}
	var parts: Array = []
	match behavior_of(id):
		"proj":
			out["dmg"] = 0.009 * q
			parts.append("投射伤害 +%d%%" % int(round(out["dmg"] * 100.0)))
		"melee":
			out["dmg"] = 0.006 * q
			out["range"] = 0.006 * q
			parts.append("近战伤害 +%d%%" % int(round(out["dmg"] * 100.0)))
			parts.append("挥击范围 +%d%%" % int(round(out["range"] * 100.0)))
		"nova":
			out["range"] = 0.008 * q
			out["dmg"] = 0.003 * q
			parts.append("范围 +%d%%" % int(round(out["range"] * 100.0)))
			parts.append("伤害 +%d%%" % int(round(out["dmg"] * 100.0)))
		"ground":
			out["duration"] = 0.009 * q
			out["dmg"] = 0.004 * q
			parts.append("持续时间 +%d%%" % int(round(out["duration"] * 100.0)))
			parts.append("持续伤害 +%d%%" % int(round(out["dmg"] * 100.0)))
		"beam":
			out["dmg"] = 0.007 * q
			out["range"] = 0.006 * q
			parts.append("光束伤害 +%d%%" % int(round(out["dmg"] * 100.0)))
			parts.append("射程 +%d%%" % int(round(out["range"] * 100.0)))
	match active_element(id):
		"fire":
			out["ignite"] = 0.008 * q
			parts.append("点燃伤害 +%d%%" % int(round(out["ignite"] * 100.0)))
		"cold":
			out["chill"] = 0.008 * q
			parts.append("冰缓时长 +%d%%" % int(round(out["chill"] * 100.0)))
		"lightning":
			out["shock"] = 0.006 * q
			parts.append("感电时长 +%d%%" % int(round(out["shock"] * 100.0)))
			out["cast"] = 0.004 * q
			parts.append("施法速度 +%d%%" % int(round(out["cast"] * 100.0)))
		"chaos":
			out["dmg"] = float(out["dmg"]) + 0.005 * q
			parts.append("腐蚀伤害 +%d%%" % int(round(0.005 * q * 100.0)))
		_:
			out["dmg"] = float(out["dmg"]) + 0.004 * q
			parts.append("伤害 +%d%%" % int(round(0.004 * q * 100.0)))
	out["text"] = " · ".join(parts)
	return out

## 品质到 20% 的额外"阈值"效果，PoE 里很多宝石满品质会给形态变化
static func quality_max_bonus(id: String) -> String:
	match behavior_of(id):
		"proj":
			return "满品质：投射物 +1"
		"melee":
			return "满品质：命中附带击退"
		"nova":
			return "满品质：范围再 +15%"
		"ground":
			return "满品质：地面再持续 +2 秒"
		"beam":
			return "满品质：穿透 +1"
	return ""

## 中文显示用：行为与元素（tag 是内部英文标识，不直接给玩家看）
static func behavior_cn(id: String) -> String:
	match behavior_of(id):
		"proj":
			return "投射"
		"melee":
			return "近战"
		"nova":
			return "范围爆发"
		"ground":
			return "地面持续"
		"beam":
			return "光束"
	return "投射"

static func element_cn(el: String) -> String:
	match el:
		"fire":
			return "火"
		"cold":
			return "冰"
		"lightning":
			return "电"
		"chaos":
			return "混沌"
	return "物理"

## 辅助石的需求 tag 转中文
static func need_cn(id: String) -> String:
	var need: Array = support_need(id)
	if need.is_empty():
		return "通用"
	var out := ""
	for t in need:
		var cn: String = str(t)
		match str(t):
			"proj":
				cn = "投射技能"
			"melee":
				cn = "近战技能"
			"nova":
				cn = "范围技能"
			"ground":
				cn = "地面技能"
			"beam":
				cn = "光束技能"
			"fire":
				cn = "火系技能"
			"cold":
				cn = "冰系技能"
			"lightning":
				cn = "电系技能"
		if out != "":
			out += "／"
		out += cn
	return out

static func active_line(id: String) -> String:
	var bits: Array = []
	bits.append(element_cn(active_element(id)))
	bits.append(behavior_cn(id))
	for t in active_tags(id):
		var tt: String = str(t)
		if tt == "attack":
			bits.append("攻击")
		elif tt == "spell":
			bits.append("法术")
		elif tt == "aoe":
			bits.append("范围")
		elif tt == "projectile":
			bits.append("弹道")
		elif tt == "duration":
			bits.append("持续")
		elif tt == "channel":
			bits.append("引导")
	var out := ""
	for b in bits:
		if out != "":
			out += " · "
		out += str(b)
	return out

static func active_color(id: String) -> Color:
	return element_color(active_element(id))

static func random_active() -> String:
	return str(ACTIVE_ORDER[randi() % ACTIVE_ORDER.size()])

# ---------------------------------------------------------------- supports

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

static func support_need(id: String) -> Array:
	if SUPPORT.has(id):
		return SUPPORT[id]["need"]
	return []

## 宝石价格（金币）：技能石等级越高越贵。宝石商人与宝石背包共用一套价。
static func price_of(id: String, gem_level: int) -> int:
	var lv: int = maxi(1, gem_level)
	if ACTIVE.has(id):
		return 120 + 20 * (lv - 1)
	if SUPPORT.has(id):
		return 70 + 12 * (lv - 1)
	if AURA.has(id):
		return 200 + 16 * (lv - 1)
	if CURSE.has(id):
		return 180 + 16 * (lv - 1)
	if SUMMON.has(id):
		return 240 + 22 * (lv - 1)
	return 120

## 辅助石能不能连到这个主技能上：need 里每个 tag 都要在技能 tag 里
static func fits(active_id: String, support_id: String) -> bool:
	if not SUPPORT.has(support_id):
		return false
	var tags: Array = active_tags(active_id)
	for t in support_need(support_id):
		if not tags.has(str(t)):
			return false
	return true

static func fits_desc(active_id: String, support_id: String) -> String:
	var need: Array = support_need(support_id)
	if need.is_empty() or fits(active_id, support_id):
		return ""
	var label := ""
	for t in need:
		var part: String = str(t)
		match part:
			"proj":
				part = "投射物技能"
			"melee":
				part = "近战技能"
			"nova":
				part = "环形技能"
			"ground":
				part = "地面技能"
			"beam":
				part = "射线技能"
			"fire":
				part = "火焰技能"
			"cold":
				part = "冰霜技能"
			"lightning":
				part = "闪电技能"
			"chaos":
				part = "腐蚀技能"
			"duration":
				part = "持续时间技能"
		if label != "":
			label += "、"
		label += part
	return "只能连在%s上" % label

static func element_color(el: String) -> Color:
	match el:
		"fire":
			return Color(1.0, 0.56, 0.20)
		"cold":
			return Color(0.52, 0.86, 1.0)
		"lightning":
			return Color(0.75, 0.72, 1.0)
		"chaos":
			return Color(0.72, 0.55, 0.95)
	return Color(0.9, 0.9, 0.9)

static func random_support() -> String:
	return str(SUPPORT_ORDER[randi() % SUPPORT_ORDER.size()])

## 宝石商人：给一个当下技能连得上的辅助石，避免买到废石头
static func random_support_for(active_id: String) -> String:
	var pool: Array = []
	for sid in SUPPORT_ORDER:
		if fits(active_id, str(sid)):
			pool.append(str(sid))
	if pool.is_empty():
		return random_support()
	return str(pool[randi() % pool.size()])

# ---------------------------------------------------------------- auras (v12)

## 光环：开了就常驻，代价是占用最大魔力（保留），照原作的核心取舍。
const AURA := {
	"aura_flame": {"name": "炽焰之环", "el": "fire", "reserve": 0.25, "desc": "伤害 +18%，技能附带火焰"},
	"aura_frost": {"name": "寒霜之息", "el": "cold", "reserve": 0.25, "desc": "伤害 +10%，附近敌人减速 20%"},
	"aura_storm": {"name": "雷霆之约", "el": "lightning", "reserve": 0.25, "desc": "暴击率 +12%，暴击伤害 +20%"},
	"aura_bulwark": {"name": "坚壁", "el": "none", "reserve": 0.30, "desc": "受伤减免 +8%，最大生命 +12%"},
	"aura_renew": {"name": "回春", "el": "none", "reserve": 0.20, "desc": "每秒回复 3 点生命"},
}

const AURA_ORDER := ["aura_flame", "aura_frost", "aura_storm", "aura_bulwark", "aura_renew"]

# ---------------------------------------------------------------- curses (v12)

## 诅咒：自动对最近敌群释放，最多同时挂两个。
const CURSE := {
	"curse_flammable": {"name": "易燃", "el": "fire", "radius": 260.0, "duration": 8.0, "desc": "范围内敌人受伤 +18%，并每秒燃烧"},
	"curse_vulnerable": {"name": "脆弱", "el": "chaos", "radius": 260.0, "duration": 8.0, "desc": "范围内敌人受到伤害 +25%"},
	"curse_temporal": {"name": "时空锁链", "el": "cold", "radius": 280.0, "duration": 8.0, "desc": "范围内敌人移速 -35%"},
	"curse_enfeeble": {"name": "衰弱", "el": "lightning", "radius": 260.0, "duration": 8.0, "desc": "范围内敌人接触伤害 -30%"},
}

const CURSE_ORDER := ["curse_flammable", "curse_vulnerable", "curse_temporal", "curse_enfeeble"]
const MAX_CURSES := 2

# ---------------------------------------------------------------- summons (v12)

## 召唤：随从自动找敌人打，死了过几秒重新召唤。
const SUMMON := {
	"summon_skeleton": {"name": "骸骨战士", "kind": "melee", "hp": 60.0, "dmg": 14.0, "speed": 150.0, "cd": 0.9, "color": Color(0.86, 0.88, 0.80), "desc": "近身砍的骨头兵，血薄但够快"},
	"summon_archer": {"name": "幽魂射手", "kind": "ranged", "hp": 45.0, "dmg": 11.0, "speed": 130.0, "cd": 1.3, "color": Color(0.62, 0.86, 1.0), "desc": "远程放箭，躲在后面输出"},
	"summon_golem": {"name": "石魔像", "kind": "melee", "hp": 130.0, "dmg": 24.0, "speed": 95.0, "cd": 1.5, "color": Color(0.75, 0.62, 0.48), "desc": "血厚能扛，一巴掌很痛"},
}

const SUMMON_ORDER := ["summon_skeleton", "summon_archer", "summon_golem"]
const MAX_SUMMONS := 3

static func aura_name(id: String) -> String:
	if AURA.has(id):
		return str(AURA[id]["name"])
	return "光环"

static func aura_desc(id: String) -> String:
	if AURA.has(id):
		return str(AURA[id]["desc"])
	return ""

static func aura_color(id: String) -> Color:
	if AURA.has(id):
		return element_color(str(AURA[id]["el"]))
	return Color(0.8, 0.9, 1.0)

static func aura_reserve(id: String) -> float:
	if AURA.has(id):
		return float(AURA[id]["reserve"])
	return 0.25

static func curse_name(id: String) -> String:
	if CURSE.has(id):
		return str(CURSE[id]["name"])
	return "诅咒"

static func curse_desc(id: String) -> String:
	if CURSE.has(id):
		return str(CURSE[id]["desc"])
	return ""

static func curse_color(id: String) -> Color:
	if CURSE.has(id):
		return element_color(str(CURSE[id]["el"]))
	return Color(0.72, 0.55, 0.95)

static func summon_name(id: String) -> String:
	if SUMMON.has(id):
		return str(SUMMON[id]["name"])
	return "随从"

static func summon_desc(id: String) -> String:
	if SUMMON.has(id):
		return str(SUMMON[id]["desc"])
	return ""

## 不分类型取名字：背包 / 商人提示里统一用
static func gem_name(id: String) -> String:
	if ACTIVE.has(id):
		return active_name(id)
	if SUPPORT.has(id):
		return support_name(id)
	if AURA.has(id):
		return aura_name(id)
	if CURSE.has(id):
		return curse_name(id)
	if SUMMON.has(id):
		return summon_name(id)
	return "宝石"

static func summon_color(id: String) -> Color:
	if SUMMON.has(id):
		if SUMMON[id].has("color"):
			return SUMMON[id]["color"]
	return Color(0.8, 0.85, 0.9)

static func random_aura() -> String:
	return str(AURA_ORDER[randi() % AURA_ORDER.size()])

static func random_curse() -> String:
	return str(CURSE_ORDER[randi() % CURSE_ORDER.size()])

static func random_summon() -> String:
	return str(SUMMON_ORDER[randi() % SUMMON_ORDER.size()])
