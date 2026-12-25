extends RefCounted

## Ascend: three permanent branches, four nodes each. Points come from the trial tower.
## Node 1/3 are flat stats, node 2/4 are "major" nodes that change combat rules.

const BRANCHES := [
	{"id": "slay", "name": "屠戮", "sub": "暴击 · 处决", "color": Color(1.0, 0.58, 0.34)},
	{"id": "ward", "name": "守誓", "sub": "生存 · 药剂", "color": Color(0.55, 0.86, 1.0)},
	{"id": "elem", "name": "元素", "sub": "异常 · 增伤", "color": Color(0.82, 0.62, 1.0)},
]

const NODES := {
	"slay": [
		{"id": "slay1", "name": "血债", "text": "暴击率 +6%", "stat": "crit_add", "value": 6.0},
		{"id": "slay2", "name": "断裂", "text": "击杀时爆裂：150 范围内敌人受到该目标 45% 最大生命的伤害", "major": true},
		{"id": "slay3", "name": "屠戮", "text": "暴击伤害 +35%", "stat": "critmult_add", "value": 35.0},
		{"id": "slay4", "name": "处刑", "text": "对生命低于 35% 的敌人，造成的伤害 +40%", "major": true},
	],
	"ward": [
		{"id": "ward1", "name": "铁誓", "text": "受到伤害 -5%", "stat": "armour_add", "value": 5.0},
		{"id": "ward2", "name": "誓约", "text": "药剂充能速度 +60%，饮用药剂时额外恢复 6% 最大生命", "major": true},
		{"id": "ward3", "name": "不灭", "text": "最大生命 +60", "stat": "life_add", "value": 60.0},
		{"id": "ward4", "name": "死守", "text": "每 16 秒获得护盾，吸收最大生命 30% 的伤害", "major": true},
	],
	"elem": [
		{"id": "elem1", "name": "引燃", "text": "伤害 +10%", "stat": "damage_pct", "value": 10.0},
		{"id": "elem2", "name": "蔓延", "text": "被点燃的敌人死亡时，点燃扩散到 160 范围内的其他敌人", "major": true},
		{"id": "elem3", "name": "导体", "text": "元素抗性 +15%", "stat": "res_add", "value": 15.0},
		{"id": "elem4", "name": "三相共鸣", "text": "同时处于两种以上元素异常的敌人，受到的伤害 +25%", "major": true},
	],
}

const MAX_POINTS := 12

static func owned_ids(data: Dictionary) -> Array:
	var out: Array = []
	var raw = data.get("ascend", [])
	if typeof(raw) == TYPE_ARRAY:
		for id in raw:
			out.append(str(id))
	return out

static func has_node(data: Dictionary, nid: String) -> bool:
	return owned_ids(data).has(nid)

static func spent(data: Dictionary) -> int:
	return owned_ids(data).size()

static func branch_of(nid: String) -> String:
	for bid in NODES.keys():
		for n in NODES[bid]:
			if str(n["id"]) == nid:
				return str(bid)
	return ""

static func node_by_id(nid: String) -> Dictionary:
	for bid in NODES.keys():
		for n in NODES[bid]:
			if str(n["id"]) == nid:
				return n
	return {}

static func branch_color(bid: String) -> Color:
	for b in BRANCHES:
		if str(b["id"]) == bid:
			return b["color"]
	return Color(0.6, 0.7, 0.9)

static func branch_name(bid: String) -> String:
	for b in BRANCHES:
		if str(b["id"]) == bid:
			return str(b["name"])
	return ""

## Returns "" when the node can be bought, otherwise the reason it can't.
static func can_buy(data: Dictionary, nid: String) -> String:
	var owned := owned_ids(data)
	if owned.has(nid):
		return "已经点亮过了"
	var bid := branch_of(nid)
	if bid == "":
		return "无效节点"
	var list: Array = NODES[bid]
	var idx := -1
	for i in range(list.size()):
		if str(list[i]["id"]) == nid:
			idx = i
	if idx < 0:
		return "无效节点"
	if owned.size() >= MAX_POINTS:
		return "升华已满"
	if idx > 0 and not owned.has(str(list[idx - 1]["id"])):
		return "需要先点「%s」" % str(list[idx - 1]["name"])
	if int(data.get("ascend_points", 0)) <= 0:
		return "升华点不足：通关试炼塔每层 +1"
	return ""

## Flat bonuses from non-major nodes, merged into equip_bonus like pantheon does.
static func bonus(data: Dictionary) -> Dictionary:
	var acc: Dictionary = {}
	var owned := owned_ids(data)
	for nid in owned:
		var n: Dictionary = node_by_id(str(nid))
		if n.is_empty() or bool(n.get("major", false)):
			continue
		var key := str(n.get("stat", ""))
		if key == "":
			continue
		acc[key] = float(acc.get(key, 0.0)) + float(n.get("value", 0.0))
	return acc

static func summary(data: Dictionary) -> String:
	var owned := owned_ids(data)
	if owned.is_empty():
		return "还没点亮任何升华"
	var bits: Array = []
	for b in BRANCHES:
		var bid := str(b["id"])
		var cnt := 0
		for nid in owned:
			if branch_of(str(nid)) == bid:
				cnt += 1
		if cnt > 0:
			bits.append("%s %d/4" % [str(b["name"]), cnt])
	return "　".join(bits)
