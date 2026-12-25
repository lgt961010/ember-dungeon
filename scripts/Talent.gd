extends RefCounted

## Talent: PoE-style passive tree DATA (v13). 环状 7 扇区结构：
##   ring0 外圈：每个扇区 3 个节点，中间那个是该职业的起点（自动点亮）
##   ring1~4：每扇区 3 个节点，向内收拢
##   ring5：每扇区 1 个"大师点"（notable）
##   ring6 中心：3 个 keystone，从 ring5 汇入
## 相邻关系决定"只能点亮已点亮节点的邻居"，跨扇区只有少数环向桥。

const RINGS := [285.0, 245.0, 205.0, 165.0, 125.0, 82.0, 44.0]
const SECTORS := 7
const SECTOR_DEG := 360.0 / 7.0
const CENTER := Vector2(640.0, 392.0)
const OFFSETS := [-0.33, 0.0, 0.33]

# 每扇区的属性配比：0=力 1=力敏 2=敏 3=敏智 4=智 5=智/力 6=全属性
const SECTOR_ATTR := [["str"], ["str", "dex"], ["dex"], ["dex", "int"], ["int"], ["int", "str"], ["str", "dex", "int"]]

const ATTR_CN := {"str": "力量", "dex": "敏捷", "int": "智慧"}

# 每扇区 notable / 大师点名字与效果
const SECTOR_NOTABLE := [
	[["钢铁之躯", {"hp_pct": 12.0, "armour_add": 4.0}], ["不动如山", {"armour_add": 8.0, "hp_pct": 5.0}]],
	[["疾风连击", {"cast_pct": 10.0, "damage_pct": 6.0}], ["锋锐之意", {"damage_pct": 20.0}]],
	[["鹰眼", {"crit_add": 3.0, "pickup_add": 40.0}], ["灵动步伐", {"move_pct": 8.0, "cast_pct": 5.0}]],
	[["暗影潜行", {"critmult_add": 15.0, "crit_add": 2.0}], ["致命毒素", {"element_pct": 18.0}]],
	[["奥术洪流", {"mana_add": 25.0, "element_pct": 8.0}], ["元素亲和", {"element_pct": 15.0, "damage_pct": 5.0}]],
	[["圣光庇护", {"hp_pct": 10.0, "regen_add": 1.5}], ["虔信之心", {"damage_pct": 12.0, "mana_add": 10.0}]],
	[["贵胄血脉", {"hp_pct": 8.0, "mana_add": 12.0, "damage_pct": 5.0}], ["全能之术", {"str": 8, "dex": 8, "int": 8}]],
]

const MASTER_NAMES := ["蛮荒之力", "决斗之艺", "游侠之息", "暗影之刃", "女巫之智", "圣堂之誓", "贵族之荫"]
const MASTER_MODS := [
	{"damage_pct": 18.0, "hp_pct": 8.0, "str": 10},
	{"damage_pct": 14.0, "cast_pct": 8.0, "dex": 10},
	{"damage_pct": 12.0, "move_pct": 8.0, "crit_add": 2.0, "dex": 10},
	{"damage_pct": 14.0, "critmult_add": 20.0, "crit_add": 2.0, "dex": 6, "int": 6},
	{"damage_pct": 10.0, "element_pct": 20.0, "mana_add": 20.0, "int": 10},
	{"damage_pct": 12.0, "hp_pct": 10.0, "regen_add": 1.5, "str": 6, "int": 6},
	{"damage_pct": 10.0, "hp_pct": 6.0, "mana_add": 10.0, "str": 6, "dex": 6, "int": 6},
]

const KEYSTONES := [
	{"id": "k_life", "name": "不朽之魂", "mods": {"hp_pct": 32.0, "regen_add": 2.0}},
	{"id": "k_rage", "name": "狂怒之心", "mods": {"damage_pct": 30.0, "dmg_taken_pct": 12.0}},
	{"id": "k_element", "name": "元素支配", "mods": {"element_pct": 28.0, "crit_add": 4.0}},
]

const MEDIUM_POOL := [
	{"hp_pct": 4.0}, {"damage_pct": 6.0}, {"cast_pct": 4.0}, {"crit_add": 1.5},
	{"armour_add": 4.0}, {"mana_add": 8.0}, {"move_pct": 3.0}, {"element_pct": 6.0},
]

static var _nodes: Dictionary = {}
static var _built := false

static func center_for(ring: int, sector: int) -> Vector2:
	return CENTER

static func _angle(ring: int, sector: int, idx: int) -> float:
	var off := 0.0
	if ring <= 4:
		off = float(OFFSETS[idx])
	var deg: float = -90.0 + (float(sector) + 0.5 + off) * SECTOR_DEG
	return deg_to_rad(deg)

static func nodes() -> Dictionary:
	if not _built:
		_build()
	return _nodes

static func _add(node: Dictionary) -> void:
	_nodes[str(node["id"])] = node

static func _link(a: String, b: String) -> void:
	if not _nodes.has(a) or not _nodes.has(b):
		return
	var na: Dictionary = _nodes[a]
	var nb: Dictionary = _nodes[b]
	if not (na["links"] as Array).has(b):
		(na["links"] as Array).append(b)
	if not (nb["links"] as Array).has(a):
		(nb["links"] as Array).append(a)

static func _build() -> void:
	_built = true
	_nodes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261226

	for sector in range(SECTORS):
		var attrs: Array = SECTOR_ATTR[sector]
		for ring in range(5):
			var count := 3
			for idx in range(count):
				var pos: Vector2 = CENTER + Vector2(cos(_angle(ring, sector, idx)), sin(_angle(ring, sector, idx))) * float(RINGS[ring])
				var id := "n_%d_%d_%d" % [ring, sector, idx]
				var kind := "small"
				var label := ""
				var mods: Dictionary = {}
				if ring == 4 and idx == 1:
					kind = "notable"
					var nb: Array = SECTOR_NOTABLE[sector][rng.randi_range(0, 1)]
					label = str(nb[0])
					mods = (nb[1] as Dictionary).duplicate()
				elif ring == 3 and idx == 1:
					kind = "medium"
					mods = (MEDIUM_POOL[rng.randi_range(0, MEDIUM_POOL.size() - 1)] as Dictionary).duplicate()
				elif ring == 1 and idx == 1:
					kind = "medium"
					mods = (MEDIUM_POOL[rng.randi_range(0, MEDIUM_POOL.size() - 1)] as Dictionary).duplicate()
				else:
					kind = "small"
				if kind != "notable":
					var per: int = 10 if attrs.size() == 1 else (5 if attrs.size() >= 2 else 3)
					for a in attrs:
						mods[str(a)] = int(mods.get(str(a), 0)) + per
				if label == "":
					label = _mods_label(mods)
				_add({
					"id": id, "pos": pos, "ring": ring, "sector": sector, "kind": kind,
					"label": label, "mods": mods, "links": [], "deg": int(round(rad_to_deg(_angle(ring, sector, idx)))),
				})

		# ring5 大师点
		var mpos: Vector2 = CENTER + Vector2(cos(_angle(5, sector, 0)), sin(_angle(5, sector, 0))) * float(RINGS[5])
		var mmods: Dictionary = (MASTER_MODS[sector] as Dictionary).duplicate()
		_add({
			"id": "m_%d" % sector, "pos": mpos, "ring": 5, "sector": sector, "kind": "notable",
			"label": str(MASTER_NAMES[sector]), "mods": mmods, "links": [], "deg": int(round(rad_to_deg(_angle(5, sector, 0)))),
		})

	# 起点：ring0 的 idx1 标成 start
	for sector in range(SECTORS):
		var sid := "n_0_%d_1" % sector
		if _nodes.has(sid):
			var n: Dictionary = _nodes[sid]
			n["kind"] = "start"
			n["label"] = "起点"

	# 中心 keystone
	for k in range(KEYSTONES.size()):
		var ks: Dictionary = KEYSTONES[k]
		var deg: float = -90.0 + (float(k) + 0.5) * 120.0
		var kpos: Vector2 = CENTER + Vector2(cos(deg_to_rad(deg)), sin(deg_to_rad(deg))) * float(RINGS[6])
		_add({
			"id": str(ks["id"]), "pos": kpos, "ring": 6, "sector": -1, "kind": "keystone",
			"label": str(ks["name"]), "mods": (ks["mods"] as Dictionary).duplicate(), "links": [], "deg": int(round(deg)),
		})

	# 连接
	for sector in range(SECTORS):
		for ring in range(5):
			_link("n_%d_%d_0" % [ring, sector], "n_%d_%d_1" % [ring, sector])
			_link("n_%d_%d_1" % [ring, sector], "n_%d_%d_2" % [ring, sector])
		# 径向
		for ring in range(4):
			for idx in range(3):
				_link("n_%d_%d_%d" % [ring, sector, idx], "n_%d_%d_%d" % [ring + 1, sector, idx])
		# ring4 -> ring5(master)
		for idx in range(3):
			_link("n_4_%d_%d" % [sector, idx], "m_%d" % sector)
		# ring5 -> keystone
		var ks_idx: int = sector % 3
		_link("m_%d" % sector, str(KEYSTONES[ks_idx]["id"]))
		# 环向桥：ring0 与 ring2 的两端跨扇区
		var nxt := (sector + 1) % SECTORS
		_link("n_0_%d_2" % sector, "n_0_%d_0" % nxt)
		_link("n_2_%d_2" % sector, "n_2_%d_0" % nxt)

static func _mods_label(mods: Dictionary) -> String:
	var bits: Array = []
	for a in ["str", "dex", "int"]:
		if mods.has(a):
			bits.append("+%d %s" % [int(mods[a]), ATTR_CN[a]])
	if mods.has("hp_pct"):
		bits.append("生命 +%d%%" % int(mods["hp_pct"]))
	if mods.has("mana_add"):
		bits.append("魔力 +%d" % int(mods["mana_add"]))
	if mods.has("damage_pct"):
		bits.append("伤害 +%d%%" % int(mods["damage_pct"]))
	if mods.has("element_pct"):
		bits.append("元素 +%d%%" % int(mods["element_pct"]))
	if mods.has("cast_pct"):
		bits.append("攻速 +%d%%" % int(mods["cast_pct"]))
	if mods.has("crit_add"):
		bits.append("暴击 +%d%%" % int(round(float(mods["crit_add"]))))
	if mods.has("critmult_add"):
		bits.append("暴伤 +%d%%" % int(mods["critmult_add"]))
	if mods.has("armour_add"):
		bits.append("减伤 +%d%%" % int(mods["armour_add"]))
	if mods.has("move_pct"):
		bits.append("移速 +%d%%" % int(mods["move_pct"]))
	if mods.has("regen_add"):
		bits.append("回复 +%.1f/秒" % float(mods["regen_add"]))
	if mods.has("pickup_add"):
		bits.append("拾取 +%d" % int(mods["pickup_add"]))
	if mods.has("dmg_taken_pct"):
		bits.append("受伤 +%d%%" % int(mods["dmg_taken_pct"]))
	if bits.is_empty():
		return "属性点"
	return " · ".join(bits)

static func get_node(id: String) -> Dictionary:
	nodes()
	return _nodes.get(id, {})

static func has(id: String) -> bool:
	nodes()
	return _nodes.has(id)

static func mods_of(id: String) -> Dictionary:
	var n: Dictionary = get_node(id)
	if n.is_empty():
		return {}
	return n["mods"]

static func links_of(id: String) -> Array:
	var n: Dictionary = get_node(id)
	if n.is_empty():
		return []
	return n["links"]

static func start_id(sector: int) -> String:
	return "n_0_%d_1" % sector

static func size() -> int:
	nodes()
	return _nodes.size()
