extends Control

## TalentTree: 《流放之路》式大天赋盘（v13）。115 个节点、7 个职业扇区、3 个 keystone。
## 可拖动、可缩放；只能点亮已点亮节点的相邻节点（PoE 规则）。

const UI := preload("res://scripts/Ui.gd")
const SKIN := preload("res://scripts/Skin.gd")
const TALENT := preload("res://scripts/Talent.gd")
const CLASSES := preload("res://scripts/Classes.gd")

const CLOSE_RECT := Rect2(1104, 34, 144, 50)
const RESET_RECT := Rect2(1000, 640, 244, 52)
const ZOOM_IN := Rect2(1212, 96, 40, 40)
const ZOOM_OUT := Rect2(1162, 96, 40, 40)
const RESET_COST := 500

const C_SMALL := Color(0.30, 0.38, 0.52)
const C_MEDIUM := Color(0.42, 0.62, 0.88)
const C_NOTABLE := Color(1.0, 0.82, 0.35)
const C_KEYSTONE := Color(0.80, 0.55, 1.0)

var player = null
var game = null

var zoom := 1.0
var pan := Vector2.ZERO
var hover := ""
var sel := ""
var touches := {}
var pinching := false
var pinch_used := false
var pinch_dist := 1.0
var pinch_zoom := 1.0
var dragging := false
var press_pos := Vector2.ZERO
var pan_at_press := Vector2.ZERO
var moved := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	queue_redraw()

func refresh() -> void:
	zoom = 0.95
	pan = Vector2(0, -78)
	hover = ""
	sel = ""
	touches.clear()
	pinching = false
	pinch_used = false
	queue_redraw()

# ---------------------------------------------------------------- pinch

## 双指捏合缩放（手机），同时保留单指拖动与按钮缩放
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = make_input_local(event).position
		else:
			touches.erase(event.index)
		if touches.size() >= 2:
			_begin_pinch()
		else:
			pinching = false
			if touches.is_empty():
				pinch_used = false
		return
	if event is InputEventScreenDrag:
		if touches.has(event.index):
			touches[event.index] = make_input_local(event).position
		if touches.size() >= 2:
			if not pinching:
				_begin_pinch()
			_update_pinch()
		return
	if event is InputEventMagnifyGesture:
		_zoom_by((event.factor - 1.0) * 1.2)
		return

func _begin_pinch() -> void:
	var ks: Array = touches.keys()
	if ks.size() < 2:
		return
	var a: Vector2 = touches[ks[ks.size() - 1]]
	var b: Vector2 = touches[ks[ks.size() - 2]]
	pinch_dist = maxf(10.0, a.distance_to(b))
	pinch_zoom = zoom
	pinching = true
	pinch_used = true

func _update_pinch() -> void:
	var ks: Array = touches.keys()
	if ks.size() < 2:
		return
	var a: Vector2 = touches[ks[ks.size() - 1]]
	var b: Vector2 = touches[ks[ks.size() - 2]]
	var d := maxf(10.0, a.distance_to(b))
	var mid: Vector2 = (a + b) * 0.5
	var old_zoom := zoom
	zoom = clampf(pinch_zoom * (d / pinch_dist), 0.5, 3.4)
	# 让两指中点下的内容保持不动
	if old_zoom > 0.01:
		var ratio := zoom / old_zoom
		pan = mid - TALENT.CENTER - (mid - TALENT.CENTER - pan) * ratio
	queue_redraw()

func _world_to_screen(p: Vector2) -> Vector2:
	return TALENT.CENTER + pan + (p - TALENT.CENTER) * zoom

# ---------------------------------------------------------------- geometry

func _spos(p: Vector2) -> Vector2:
	return TALENT.CENTER + pan + (p - TALENT.CENTER) * zoom

func _radius(kind: String) -> float:
	match kind:
		"start":
			return 20.0
		"keystone":
			return 25.0
		"notable":
			return 15.0
		"medium":
			return 11.0
		_:
			return 8.0

func _class_of_sector(sector: int) -> String:
	for c in CLASSES.LIST:
		if int(c["sector"]) == sector:
			return str(c["id"])
	return ""

func _node_color(kind: String) -> Color:
	match kind:
		"keystone":
			return C_KEYSTONE
		"notable":
			return C_NOTABLE
		"medium":
			return C_MEDIUM
		"start":
			return Color(1.0, 0.95, 0.75)
		_:
			return C_SMALL

func _reachable(id: String) -> bool:
	if player == null:
		return false
	var n: Dictionary = TALENT.get_node(id)
	if n.is_empty():
		return false
	if str(n["kind"]) == "start":
		var mine := TALENT.start_id(CLASSES.sector_of(str(player.class_id)))
		return id == mine
	for l in TALENT.links_of(id):
		if player.passives.has(str(l)):
			return true
	return false

func _node_at(local: Vector2) -> String:
	var nodes: Dictionary = TALENT.nodes()
	var best := ""
	var best_d := 1e9
	for id in nodes.keys():
		var n: Dictionary = nodes[id]
		var sp := _spos(n["pos"])
		var r: float = _radius(str(n["kind"])) * maxf(0.75, zoom) + 10.0
		var d: float = local.distance_to(sp)
		if d <= r and d < best_d:
			best_d = d
			best = str(id)
	return best

# ---------------------------------------------------------------- input

func _gui_input(event: InputEvent) -> void:

	# 手机上一次手指点击会同时产生“触摸事件”和一颗系统合成的鼠标事件，两者都会送到这里，
	# 处理两次就会一次点击触发两次逻辑（例如天赋节点点一下直接买了）。
	# 这里要保留原生触摸（双指捏合、拖动靠它），所以改为丢弃系统为触摸合成的鼠标事件。
	if event is InputEventMouseButton and event.device == -1:
		return
	if event is InputEventMouseMotion:
		var local: Vector2 = make_input_local(event).position
		if dragging:
			if pinching or pinch_used:
				return
			var delta: Vector2 = local - press_pos
			if delta.length() > 6.0:
				moved = true
			pan = pan_at_press + delta
			queue_redraw()
			return
		var h := _node_at(local)
		if h != hover:
			hover = h
			queue_redraw()
		return

	var pressed := false
	var release := false
	var local2 := Vector2.ZERO
	var wheel := 0
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		release = not event.pressed
		local2 = make_input_local(event).position
	elif event is InputEventMouseButton and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		if event.pressed:
			wheel = 1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1
	elif event is InputEventScreenTouch:
		pressed = event.pressed
		release = not event.pressed
		local2 = make_input_local(event).position

	if wheel != 0:
		_zoom_by(0.12 * float(wheel))
		return

	if pressed:
		dragging = true
		moved = false
		press_pos = local2
		pan_at_press = pan
		return
	if release:
		dragging = false
		if moved or pinching or pinch_used or not touches.is_empty():
			return
		_click(local2)
		return

func _zoom_by(d: float) -> void:
	zoom = clampf(zoom + d, 0.5, 3.4)
	queue_redraw()

func _click(local: Vector2) -> void:
	if CLOSE_RECT.has_point(local):
		if game != null:
			game.close_tree()
		return
	if ZOOM_IN.has_point(local):
		_zoom_by(0.22)
		return
	if ZOOM_OUT.has_point(local):
		_zoom_by(-0.22)
		return
	if RESET_RECT.has_point(local):
		_reset()
		return
	var id := _node_at(local)
	if id == "":
		if sel != "":
			sel = ""
			queue_redraw()
		return
	if sel == id and player != null and not player.passives.has(id):
		_try_buy(id)
		return
	sel = id
	hover = id
	queue_redraw()

func _reset() -> void:
	if player == null:
		return
	var gold := 0
	if game != null:
		gold = int(game.data.get("gold", 0))
	if gold < RESET_COST:
		_popup("洗点要 %d 金币" % RESET_COST)
		return
	if game != null:
		game.data["gold"] = gold - RESET_COST
	var back: int = player.reset_passives()
	if game != null and game.has_method("save_now"):
		game.save_now()
	_popup("洗点完成，退回 %d 点" % back)

func _popup(msg: String) -> void:
	if game != null and game.has_method("spawn_popup"):
		game.spawn_popup(msg, Vector2(640, 660), Color(1.0, 0.85, 0.45), 22)
	else:
		print(msg)
	queue_redraw()

func _try_buy(id: String) -> void:
	if player == null:
		return
	if player.passives.has(id):
		_popup("这个节点已经点亮")
		return
	if not _reachable(id):
		_popup("只能点亮已点亮节点旁边的节点")
		return
	if player.passive_points <= 0:
		_popup("天赋点不足（每升 1 级得 1 点）")
		return
	player.passive_points -= 1
	player.apply_passive(id)
	queue_redraw()

# ---------------------------------------------------------------- draw

func _draw() -> void:
	SKIN.backdrop(self, Rect2(Vector2.ZERO, Vector2(1280, 720)))
	SKIN.grid(self, Rect2(Vector2.ZERO, Vector2(1280, 720)), 64.0, Color(0.09, 0.14, 0.24, 0.20))
	SKIN.glow(self, Vector2(1180, 20), 320.0, Color(0.16, 0.44, 0.90))
	SKIN.glow(self, Vector2(50, 710), 320.0, Color(0.44, 0.20, 0.62))
	# 背景装饰：三层淡环 + 七条扇区分隔线
	for i in range(TALENT.RINGS.size()):
		draw_arc(TALENT.CENTER + pan, float(TALENT.RINGS[i]) * zoom, 0.0, TAU, 96, Color(0.16, 0.26, 0.40, 0.28), 1.5)
	for s in range(TALENT.SECTORS):
		var deg: float = -90.0 + float(s) * TALENT.SECTOR_DEG
		var dir := Vector2(cos(deg_to_rad(deg)), sin(deg_to_rad(deg)))
		draw_line(TALENT.CENTER + pan, TALENT.CENTER + pan + dir * (float(TALENT.RINGS[0]) * zoom), Color(0.14, 0.22, 0.34, 0.30), 1.0)

	var nodes: Dictionary = TALENT.nodes()
	# 连线
	for id in nodes.keys():
		var n: Dictionary = nodes[id]
		var a := _spos(n["pos"])
		for l in (n["links"] as Array):
			var other: Dictionary = nodes.get(str(l), {})
			if other.is_empty():
				continue
			var b := _spos(other["pos"])
			var lit_a: bool = player != null and player.passives.has(str(id))
			var lit_b: bool = player != null and player.passives.has(str(l))
			var col := Color(0.20, 0.26, 0.36, 0.85)
			var w := 2.0
			if lit_a and lit_b:
				col = Color(0.55, 0.80, 1.0, 0.95)
				w = 3.4
			elif lit_a or lit_b:
				col = Color(0.34, 0.48, 0.66, 0.9)
				w = 2.6
			draw_line(a, b, col, w)

	# 节点
	for id in nodes.keys():
		var n: Dictionary = nodes[id]
		var kind := str(n["kind"])
		var sp := _spos(n["pos"])
		var r: float = _radius(kind) * zoom
		var owned: bool = player != null and player.passives.has(str(id))
		var reach: bool = _reachable(str(id))
		var base := _node_color(kind)
		var fill := Color(0.06, 0.10, 0.16)
		var ring := Color(base.r, base.g, base.b, 0.35)
		if kind == "start":
			var cid := str(player.class_id) if player != null else ""
			var cls: Dictionary = CLASSES.get_def(cid)
			if not cls.is_empty():
				var arr: Array = cls["color"]
				base = Color(float(arr[0]), float(arr[1]), float(arr[2]))
			ring = base
		if reach and not owned:
			fill = Color(base.r * 0.30, base.g * 0.36, base.b * 0.44)
			ring = Color(base.r, base.g, base.b, 0.9)
		if owned:
			fill = Color(base.r * 0.55, base.g * 0.60, base.b * 0.68)
			ring = Color(1.0, 0.95, 0.70)
		if str(id) == hover or str(id) == sel:
			ring = Color(1.0, 1.0, 1.0)

		if kind == "keystone" or kind == "notable" or kind == "start":
			draw_circle(sp, r + 5.0 * zoom, Color(base.r, base.g, base.b, 0.16))
		draw_circle(sp, r, fill)
		draw_arc(sp, r, 0.0, TAU, 24, ring, maxf(1.4, 2.2 * zoom))
		if kind == "small" and r > 6.0:
			draw_circle(sp, maxf(1.6, r * 0.30), Color(base.r, base.g, base.b, 0.75))
		if kind == "keystone":
			draw_arc(sp, r + 8.0 * zoom, 0.0, TAU, 32, Color(0.80, 0.55, 1.0, 0.5), 2.0)

		if kind == "keystone":
			var fk: int = int(clampf(12.0 * zoom, 12.0, 21.0))
			draw_string(UI.FONT, Vector2(sp.x - 100.0, sp.y + r + float(fk) + 8.0), str(n["label"]), HORIZONTAL_ALIGNMENT_CENTER, 200.0, fk, Color(0.88, 0.76, 1.0))
		elif kind == "start":
			var label := CLASSES.class_name_of(str(_class_of_sector(int(n["sector"]))))
			var fs: int = int(clampf(10.0 * zoom, 11.0, 18.0))
			var dy: float = r + float(fs) + 6.0
			draw_string(UI.FONT, Vector2(sp.x - 60.0, sp.y + dy), label, HORIZONTAL_ALIGNMENT_CENTER, 120.0, fs, Color(0.92, 0.95, 1.0) if owned else Color(0.62, 0.70, 0.82))
		elif kind == "notable" and (zoom >= 1.15 or str(id) == hover or str(id) == sel):
			var fn: int = int(clampf(10.0 * zoom, 11.0, 18.0))
			var dy2: float = r + float(fn) + 4.0
			draw_string(UI.FONT, Vector2(sp.x - 80.0, sp.y + dy2), str(n["label"]), HORIZONTAL_ALIGNMENT_CENTER, 160.0, fn, Color(0.95, 0.90, 0.70) if owned else Color(0.70, 0.68, 0.55))

	_draw_header()
	_draw_tip()
	_draw_buttons()

func _draw_header() -> void:
	draw_rect(Rect2(0, 0, 1280, 92), Color(0.02, 0.04, 0.07, 0.92))
	draw_string(UI.FONT, Vector2(36, 46), "天 赋 盘", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, UI.C_GOLD)
	var cid := str(player.class_id) if player != null else ""
	var cname := CLASSES.class_name_of(cid)
	var pts := 0
	var total := 0
	var st := 0
	var dx := 0
	var it := 0
	if player != null:
		pts = player.passive_points
		total = player.passives.size()
		st = 14 + player.pas_str
		dx = 14 + player.pas_dex
		it = 14 + player.pas_int
	draw_string(UI.FONT, Vector2(36, 76), "职业 %s　·　可用天赋点 %d　·　已点亮 %d 个　·　力 %d / 敏 %d / 智 %d" % [cname, pts, total, st, dx, it], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.C_DIM)
	draw_string(UI.FONT, Vector2(600, 46), "双指捏合或滚轮缩放 · 拖动移动 · 点两次点亮相邻节点", HORIZONTAL_ALIGNMENT_LEFT, 500, 15, Color(0.55, 0.68, 0.82))

func _focus_id() -> String:
	if hover != "":
		return hover
	return sel

func _draw_tip() -> void:
	var box := Rect2(30, 588, 664, 120)
	var fid := _focus_id()
	draw_rect(box, Color(0.05, 0.10, 0.16, 0.96))
	draw_rect(box, Color(0.35, 0.60, 0.90, 0.7), false, 1.5)
	if fid == "":
		draw_string(UI.FONT, Vector2(box.position.x + 16, box.position.y + 34), "点一下节点看词条", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UI.C_TEXT)
		draw_string(UI.FONT, Vector2(box.position.x + 16, box.position.y + 66), "再点同一个节点才花掉 1 点天赋", HORIZONTAL_ALIGNMENT_LEFT, 620, 17, Color(0.60, 0.75, 0.90))
		draw_string(UI.FONT, Vector2(box.position.x + 16, box.position.y + 96), "双指捏合缩放 · 单指拖动移动画面", HORIZONTAL_ALIGNMENT_LEFT, 620, 15, Color(0.45, 0.55, 0.68))
		return
	var n: Dictionary = TALENT.get_node(fid)
	if n.is_empty():
		return
	var kind := str(n["kind"])
	var kind_map := {"small": "小点", "medium": "中点", "notable": "显著点", "keystone": "核心点", "start": "职业起点"}
	var kind_cn: String = str(kind_map.get(kind, "节点"))
	var owned: bool = player != null and player.passives.has(fid)
	var title := str(n["label"])
	if kind == "small":
		title = "属性点"
	elif kind == "medium":
		title = "中点加成"
	draw_string(UI.FONT, Vector2(box.position.x + 16, box.position.y + 34), "%s　·　%s" % [title, kind_cn], HORIZONTAL_ALIGNMENT_LEFT, 620, 21, C_NOTABLE if kind != "small" else UI.C_TEXT)
	draw_string(UI.FONT, Vector2(box.position.x + 16, box.position.y + 68), TALENT._mods_label(n["mods"]), HORIZONTAL_ALIGNMENT_LEFT, 630, 18, Color(0.72, 0.85, 1.0))
	var state := "已点亮"
	var scol := Color(0.55, 0.9, 0.65)
	if not owned:
		if sel == fid and _reachable(fid):
			state = "已选中 · 再点一次点亮（1 点）"
			scol = Color(1.0, 0.86, 0.45)
		elif _reachable(fid):
			state = "可点亮 · 点它选中，再点一次确认"
			scol = Color(0.85, 0.80, 0.55)
		else:
			state = "不相邻，要先点亮它旁边的节点"
			scol = Color(0.80, 0.55, 0.55)
	draw_string(UI.FONT, Vector2(box.position.x + 16, box.position.y + 98), state, HORIZONTAL_ALIGNMENT_LEFT, 620, 17, scol)

func _draw_buttons() -> void:
	draw_rect(CLOSE_RECT, Color(0.10, 0.16, 0.28, 0.95))
	draw_rect(CLOSE_RECT, Color(0.35, 0.65, 1.0, 0.6), false, 2.0)
	draw_string(UI.FONT, Vector2(CLOSE_RECT.position.x, CLOSE_RECT.position.y + 33), "关闭", HORIZONTAL_ALIGNMENT_CENTER, CLOSE_RECT.size.x, 20, UI.C_TEXT)

	for r in [ZOOM_IN, ZOOM_OUT]:
		draw_rect(r, Color(0.10, 0.18, 0.30, 0.95))
		draw_rect(r, Color(0.35, 0.62, 0.95, 0.7), false, 1.5)
	draw_string(UI.FONT, Vector2(ZOOM_IN.position.x, ZOOM_IN.position.y + 28), "+", HORIZONTAL_ALIGNMENT_CENTER, ZOOM_IN.size.x, 22, UI.C_TEXT)
	draw_string(UI.FONT, Vector2(ZOOM_OUT.position.x, ZOOM_OUT.position.y + 28), "－", HORIZONTAL_ALIGNMENT_CENTER, ZOOM_OUT.size.x, 22, UI.C_TEXT)

	draw_rect(RESET_RECT, Color(0.16, 0.10, 0.12, 0.95))
	draw_rect(RESET_RECT, Color(0.85, 0.45, 0.45, 0.75), false, 2.0)
	draw_string(UI.FONT, Vector2(RESET_RECT.position.x, RESET_RECT.position.y + 33), "洗点 %d 金（点数全退）" % RESET_COST, HORIZONTAL_ALIGNMENT_CENTER, RESET_RECT.size.x, 18, Color(1.0, 0.85, 0.85))
