extends RefCounted

## AtlasTree: 图鉴天赋盘（v15）。4 条主分支 × 2 条子线 × 3 节 + 4 枢纽 + 中心，共 29 个节点。
## 点数来自击杀地图首领（atlas_points），点亮规则与角色天赋盘一致：只能点已点亮节点的相邻节点。

const CENTER := Vector2(640, 350)
const RX := 430.0
const RY := 226.0

const BRANCHES := [
	{
		"key": "loot", "name": "丰饶", "color": Color(1.0, 0.82, 0.32), "dir": Vector2(-0.7071, -0.7071),
		"hub": {"label": "丰饶枢纽", "bonus": {"loot_pct": 6.0}},
		"subs": [
			[
				{"label": "掉落 +8%", "bonus": {"loot_pct": 8.0}},
				{"label": "通货 +20%", "bonus": {"currency_pct": 20.0}},
				{"label": "精华 ×1.5", "bonus": {"essence_mult": 1.5}},
			],
			[
				{"label": "稀有度 +12%", "bonus": {"rarity_pct": 12.0}},
				{"label": "掉落 +14%", "bonus": {"loot_pct": 14.0}},
				{"label": "通货 +35%", "bonus": {"currency_pct": 35.0}},
			],
		],
	},
	{
		"key": "hunt", "name": "猎杀", "color": Color(0.55, 0.90, 1.0), "dir": Vector2(0.7071, -0.7071),
		"hub": {"label": "猎杀枢纽", "bonus": {"elite_add": 0.02}},
		"subs": [
			[
				{"label": "精英 +2%", "bonus": {"elite_add": 0.02}},
				{"label": "稀有度 +15%", "bonus": {"rarity_pct": 15.0}},
				{"label": "暗金 ×1.5", "bonus": {"unique_mult": 1.5}},
			],
			[
				{"label": "盗贼 ×1.4", "bonus": {"rogue_mult": 1.4}},
				{"label": "精英 +3%", "bonus": {"elite_add": 0.03}},
				{"label": "暗金 ×1.8", "bonus": {"unique_mult": 1.8}},
			],
		],
	},
	{
		"key": "boss", "name": "掠夺", "color": Color(1.0, 0.55, 0.45), "dir": Vector2(-0.7071, 0.7071),
		"hub": {"label": "掠夺枢纽", "bonus": {"boss_currency": 1.0}},
		"subs": [
			[
				{"label": "首领通货 +1", "bonus": {"boss_currency": 1.0}},
				{"label": "首领掉落 +20%", "bonus": {"loot_pct": 20.0}},
				{"label": "首领通货 +2", "bonus": {"boss_currency": 2.0}},
			],
			[
				{"label": "掉落 +15%", "bonus": {"loot_pct": 15.0}},
				{"label": "通货 +25%", "bonus": {"currency_pct": 25.0}},
				{"label": "首领通货 +3", "bonus": {"boss_currency": 3.0}},
			],
		],
	},
	{
		"key": "danger", "name": "险境", "color": Color(0.85, 0.60, 1.0), "dir": Vector2(0.7071, 0.7071),
		"hub": {"label": "险境枢纽", "bonus": {"count_pct": 5.0}},
		"subs": [
			[
				{"label": "怪物 +10%", "bonus": {"count_pct": 10.0}},
				{"label": "掉落 +18%", "bonus": {"loot_pct": 18.0}},
				{"label": "怪物 +15%", "bonus": {"count_pct": 15.0}},
			],
			[
				{"label": "精华 ×1.4", "bonus": {"essence_mult": 1.4}},
				{"label": "怪物 +12%", "bonus": {"count_pct": 12.0}},
				{"label": "掉落 +25%", "bonus": {"loot_pct": 25.0}},
			],
		],
	},
]

const CENTER_NODE := {"label": "图鉴核心", "bonus": {"loot_pct": 5.0}}

static var _nodes: Dictionary = {}

static func _built() -> Dictionary:
	if not _nodes.is_empty():
		return _nodes
	var out: Dictionary = {}
	out["core"] = {
		"id": "core", "label": str(CENTER_NODE["label"]), "bonus": CENTER_NODE["bonus"],
		"pos": CENTER, "kind": "start", "branch": "core", "color": Color(1.0, 0.95, 0.75), "links": [],
	}
	for bi in range(BRANCHES.size()):
		var br: Dictionary = BRANCHES[bi]
		var dir: Vector2 = br["dir"]
		var perp := Vector2(-dir.y, dir.x)
		var col: Color = br["color"]
		var hub_pos: Vector2 = CENTER + Vector2(dir.x * RX * 0.42, dir.y * RY * 0.42)
		var hub_id := "h_%d" % bi
		var hub: Dictionary = br["hub"]
		out[hub_id] = {
			"id": hub_id, "label": str(hub["label"]), "bonus": hub["bonus"], "pos": hub_pos,
			"kind": "medium", "branch": str(br["key"]), "color": col, "links": ["core"],
		}
		(out["core"]["links"] as Array).append(hub_id)
		var subs: Array = br["subs"]
		for si in range(subs.size()):
			var side := -1.0 if si == 0 else 1.0
			var line: Array = subs[si]
			var prev := hub_id
			for k in range(line.size()):
				var item: Dictionary = line[k]
				var t: float = 0.66 + 0.17 * float(k)
				var off: float = side * (150.0 - 40.0 * float(k))
				var pos: Vector2 = CENTER + Vector2(dir.x * RX * t, dir.y * RY * t) + perp * off
				var nid := "n_%d_%d_%d" % [bi, si, k]
				var kind := "notable" if k == line.size() - 1 else "small"
				out[nid] = {
					"id": nid, "label": str(item["label"]), "bonus": item["bonus"], "pos": pos,
					"kind": kind, "branch": str(br["key"]), "color": col, "links": [prev],
				}
				var pnode: Dictionary = out[prev]
				(pnode["links"] as Array).append(nid)
				prev = nid
	_nodes = out
	return out

static func nodes() -> Dictionary:
	return _built()

static func count() -> int:
	return _built().size()

static func get_node(id: String) -> Dictionary:
	var all: Dictionary = _built()
	if all.has(id):
		return all[id]
	return {}

static func links_of(id: String) -> Array:
	var n: Dictionary = get_node(id)
	if n.is_empty():
		return []
	return n["links"]

static func branch_name(branch: String) -> String:
	for br in BRANCHES:
		if str(br["key"]) == branch:
			return str(br["name"])
	if branch == "core":
		return "核心"
	return "通用"

static func branch_color(branch: String) -> Color:
	for br in BRANCHES:
		if str(br["key"]) == branch:
			return br["color"]
	return Color(0.60, 0.70, 0.85)

static func bonus(owned: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var all: Dictionary = _built()
	for id in owned.keys():
		var n: Dictionary = all.get(str(id), {})
		if n.is_empty():
			continue
		var b: Dictionary = n["bonus"]
		for key in b.keys():
			var k := str(key)
			if k.ends_with("_mult"):
				out[k] = float(out.get(k, 1.0)) * float(b[key])
			else:
				out[k] = float(out.get(k, 0.0)) + float(b[key])
	return out

## 旧版 12 节点图鉴的 id（a1..d4）已经不存在，返回需要退还的点数
static func migrate(owned: Dictionary) -> int:
	var all: Dictionary = _built()
	var bad: Array = []
	for id in owned.keys():
		if not all.has(str(id)):
			bad.append(id)
	for id in bad:
		owned.erase(id)
	return bad.size()

static func summary(owned: Dictionary) -> String:
	var b: Dictionary = bonus(owned)
	var bits: Array = []
	if float(b.get("loot_pct", 0.0)) > 0.0:
		bits.append("掉落 +%d%%" % int(round(float(b["loot_pct"]))))
	if float(b.get("currency_pct", 0.0)) > 0.0:
		bits.append("通货 +%d%%" % int(round(float(b["currency_pct"]))))
	if float(b.get("rarity_pct", 0.0)) > 0.0:
		bits.append("稀有度 +%d%%" % int(round(float(b["rarity_pct"]))))
	if float(b.get("count_pct", 0.0)) > 0.0:
		bits.append("怪物 +%d%%" % int(round(float(b["count_pct"]))))
	if float(b.get("elite_add", 0.0)) > 0.0:
		bits.append("精英 +%d%%" % int(round(float(b["elite_add"]) * 100.0)))
	if float(b.get("boss_currency", 0.0)) > 0.0:
		bits.append("首领通货 +%d" % int(round(float(b["boss_currency"]))))
	if float(b.get("essence_mult", 1.0)) > 1.01:
		bits.append("精华 ×%.1f" % float(b["essence_mult"]))
	if float(b.get("unique_mult", 1.0)) > 1.01:
		bits.append("暗金 ×%.1f" % float(b["unique_mult"]))
	if float(b.get("rogue_mult", 1.0)) > 1.01:
		bits.append("盗贼 ×%.1f" % float(b["rogue_mult"]))
	if bits.is_empty():
		return "尚无图鉴加成"
	return " · ".join(bits)
