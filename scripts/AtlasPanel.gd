extends Control

## AtlasPanel: 图鉴天赋盘（v15）。29 节点、4 条主分支，可拖动可双指缩放。
## 图鉴点来自击杀地图首领（每杀一个 +1），点亮规则同角色天赋盘：只能点相邻。

const UI := preload("res://scripts/Ui.gd")
const SKIN := preload("res://scripts/Skin.gd")
const TREE := preload("res://scripts/AtlasTree.gd")

const CLOSE_RECT := Rect2(1108, 26, 140, 46)
const ZOOM_IN := Rect2(1214, 88, 40, 40)
const ZOOM_OUT := Rect2(1164, 88, 40, 40)
const RESET_RECT := Rect2(1010, 640, 238, 54)

var game = null

var zoom := 0.92
var pan := Vector2.ZERO
var hover := ""
var sel := ""
var dragging := false
var press_pos := Vector2.ZERO
var pan_at_press := Vector2.ZERO
var moved := false
var touches := {}
var pinching := false
var pinch_used := false
var pinch_dist := 1.0
var pinch_zoom := 1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	queue_redraw()

func refresh() -> void:
	zoom = 0.92
	pan = Vector2.ZERO
	hover = ""
	sel = ""
	touches.clear()
	pinching = false
	pinch_used = false
	queue_redraw()

# ---------------------------------------------------------------- data

func _owned() -> Dictionary:
	if game == null:
		return {}
	var d = game.data.get("atlas", {})
	if typeof(d) != TYPE_DICTIONARY:
		return {}
	return d

func _points() -> int:
	if game == null:
		return 0
	return int(game.data.get("atlas_points", 0))

func _reachable(id: String) -> bool:
	var owned := _owned()
	if id == "core":
		return true
	for l in TREE.links_of(id):
		if owned.has(str(l)):
			return true
	return false

# ---------------------------------------------------------------- geometry

func _spos(p: Vector2) -> Vector2:
	return TREE.CENTER + pan + (p - TREE.CENTER) * zoom

func _radius(kind: String) -> float:
	match kind:
		"start":
			return 24.0
		"notable":
			return 18.0
		"medium":
			return 14.0
		_:
			return 10.0

func _node_at(local: Vector2) -> String:
	var all: Dictionary = TREE.nodes()
	var best := ""
	var best_d := 1e9
	for id in all.keys():
		var n: Dictionary = all[id]
		var sp := _spos(n["pos"])
		var r: float = _radius(str(n["kind"])) * maxf(0.8, zoom) + 12.0
		var d: float = local.distance_to(sp)
		if d <= r and d < best_d:
			best_d = d
			best = str(id)
	return best

# ---------------------------------------------------------------- input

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
	zoom = clampf(pinch_zoom * (d / pinch_dist), 0.5, 3.0)
	if old_zoom > 0.01:
		var ratio := zoom / old_zoom
		pan = mid - TREE.CENTER - (mid - TREE.CENTER - pan) * ratio
	queue_redraw()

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
	zoom = clampf(zoom + d, 0.5, 3.0)
	queue_redraw()

func _click(local: Vector2) -> void:
	if CLOSE_RECT.has_point(local):
		if game != null:
			game.close_atlas()
		return
	if ZOOM_IN.has_point(local):
		_zoom_by(0.2)
		return
	if ZOOM_OUT.has_point(local):
		_zoom_by(-0.2)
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
	var owned := _owned()
	if sel == id and not owned.has(id):
		_try_buy(id)
		return
	sel = id
	hover = id
	queue_redraw()

func _try_buy(id: String) -> void:
	if game == null:
		return
	var owned := _owned()
	if owned.has(id):
		_popup("这个节点已经点亮")
		return
	if not _reachable(id):
		_popup("只能点亮已点亮节点的相邻节点")
		return
	if _points() <= 0:
		_popup("图鉴点不足：每击杀一个地图首领 +1")
		return
	owned[id] = true
	game.data["atlas"] = owned
	game.data["atlas_points"] = _points() - 1
	game.save_now()
	_popup("图鉴点亮：%s" % str(TREE.get_node(id).get("label", "")))
	queue_redraw()

func _reset() -> void:
	if game == null:
		return
	var owned := _owned()
	var owned_count := 0
	for id in owned.keys():
		if id != "core":
			owned_count += 1
	owned.clear()
	game.data["atlas"] = owned
	game.data["atlas_points"] = _points() + owned_count
	game.save_now()
	_popup("已清空图鉴，退回 %d 点" % owned_count)
	queue_redraw()

func _popup(msg: String) -> void:
	if game != null and game.has_method("spawn_popup"):
		game.spawn_popup(msg, Vector2(640, 168), Color(0.7, 0.92, 1.0), 20)
	queue_redraw()

# ---------------------------------------------------------------- draw

func _focus_id() -> String:
	if hover != "":
		return hover
	return sel

func _draw() -> void:
	SKIN.backdrop(self, Rect2(Vector2.ZERO, Vector2(1280, 720)))
	SKIN.grid(self, Rect2(Vector2.ZERO, Vector2(1280, 720)), 64.0, Color(0.09, 0.14, 0.24, 0.20))
	SKIN.glow(self, Vector2(1180, 20), 320.0, Color(0.16, 0.44, 0.90))
	SKIN.glow(self, Vector2(50, 710), 320.0, Color(0.44, 0.20, 0.62))
	# 分支背景光带
	var all: Dictionary = TREE.nodes()
	for id in all.keys():
		var n: Dictionary = all[id]
		if str(n["kind"]) != "start":
			continue
		for l in (n["links"] as Array):
			var other: Dictionary = all.get(str(l), {})
			if other.is_empty():
				continue
			var col := TREE.branch_color(str(other["branch"]))
			draw_line(_spos(n["pos"]), _spos(other["pos"]), Color(col.r, col.g, col.b, 0.10), 22.0 * zoom)

	# 连线
	for id in all.keys():
		var n: Dictionary = all[id]
		var a := _spos(n["pos"])
		for l in (n["links"] as Array):
			var other: Dictionary = all.get(str(l), {})
			if other.is_empty():
				continue
			var lit_a: bool = _owned().has(str(id))
			var lit_b: bool = _owned().has(str(l))
			var col := Color(0.20, 0.26, 0.36, 0.85)
			var w := 2.0
			if lit_a and lit_b:
				col = Color(0.55, 0.88, 1.0, 0.95)
				w = 3.6
			elif lit_a or lit_b:
				col = Color(0.34, 0.50, 0.70, 0.9)
				w = 2.6
			draw_line(a, _spos(other["pos"]), col, w)

	# 节点
	for id in all.keys():
		var n: Dictionary = all[id]
		var kind := str(n["kind"])
		var sp := _spos(n["pos"])
		var r: float = _radius(kind) * zoom
		var owned := _owned().has(str(id))
		var reach := _reachable(str(id))
		var base := TREE.branch_color(str(n["branch"]))
		var fill := Color(0.06, 0.10, 0.16)
		var ring := Color(base.r, base.g, base.b, 0.35)
		if reach and not owned:
			fill = Color(base.r * 0.26, base.g * 0.32, base.b * 0.42)
			ring = Color(base.r, base.g, base.b, 0.95)
		if owned:
			fill = Color(base.r * 0.48, base.g * 0.55, base.b * 0.62)
			ring = Color(1.0, 0.95, 0.70)
		if str(id) == hover or str(id) == sel:
			ring = Color(1.0, 1.0, 1.0)
		if kind == "notable" or kind == "start":
			draw_circle(sp, r + 6.0 * zoom, Color(base.r, base.g, base.b, 0.16))
		draw_circle(sp, r, fill)
		draw_arc(sp, r, 0.0, TAU, 28, ring, maxf(1.6, 2.4 * zoom))
		if kind == "small" and r > 7.0:
			draw_circle(sp, maxf(1.8, r * 0.30), Color(base.r, base.g, base.b, 0.8))
		if kind == "notable":
			var fs: int = int(clampf(10.0 * zoom, 11.0, 18.0))
			var dy: float = r + float(fs) + 4.0
			draw_string(UI.FONT, Vector2(sp.x - 84.0, sp.y + dy), str(n["label"]), HORIZONTAL_ALIGNMENT_CENTER, 168.0, fs, Color(0.95, 0.90, 0.72) if owned else Color(0.72, 0.70, 0.58))
		elif kind == "start":
			draw_string(UI.FONT, Vector2(sp.x - 80.0, sp.y + r + 22.0), str(n["label"]), HORIZONTAL_ALIGNMENT_CENTER, 160.0, 13, Color(1.0, 0.95, 0.78))
		elif kind == "medium" and zoom >= 1.1:
			draw_string(UI.FONT, Vector2(sp.x - 80.0, sp.y + r + 18.0), str(n["label"]), HORIZONTAL_ALIGNMENT_CENTER, 160.0, 12, Color(0.85, 0.90, 1.0))

	_draw_header()
	_draw_tip()
	_draw_buttons()

func _draw_header() -> void:
	draw_rect(Rect2(0, 0, 1280, 96), Color(0.02, 0.04, 0.07, 0.94))
	draw_string(UI.FONT, Vector2(34, 46), "图 鉴 天 赋", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, UI.C_GOLD)
	draw_string(UI.FONT, Vector2(34, 78), "可用图鉴点 %d　·　已点亮 %d / %d　·　双指捏合缩放 · 拖动移动 · 点两次点亮" % [_points(), _owned().size(), TREE.count()], HORIZONTAL_ALIGNMENT_LEFT, 900, 16, UI.C_DIM)
	draw_string(UI.FONT, Vector2(700, 78), TREE.summary(_owned()), HORIZONTAL_ALIGNMENT_LEFT, 380, 14, Color(0.62, 0.82, 1.0))

func _draw_tip() -> void:
	var box := Rect2(24, 596, 700, 112)
	SKIN.slab(self, box, 9.0, Color(0.05, 0.10, 0.16, 0.96), Color(0.35, 0.60, 0.90, 0.7), 1.5)
	var fid := _focus_id()
	if fid == "":
		draw_string(UI.FONT, Vector2(box.position.x + 16, box.position.y + 36), "点一下节点看加成", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UI.C_TEXT)
		draw_string(UI.FONT, Vector2(box.position.x + 16, box.position.y + 68), "再点同一个才扣 1 点图鉴点", HORIZONTAL_ALIGNMENT_LEFT, 660, 17, Color(0.60, 0.75, 0.90))
		draw_string(UI.FONT, Vector2(box.position.x + 16, box.position.y + 96), "图鉴点：每击杀一个地图首领 +1", HORIZONTAL_ALIGNMENT_LEFT, 660, 15, Color(0.45, 0.55, 0.68))
		return
	var n: Dictionary = TREE.get_node(fid)
	if n.is_empty():
		return
	var kind := str(n["kind"])
	var kind_map := {"small": "小点", "medium": "中点", "notable": "显著点", "start": "核心"}
	var kind_cn: String = str(kind_map.get(kind, "节点"))
	var owned := _owned().has(fid)
	draw_string(UI.FONT, Vector2(box.position.x + 16, box.position.y + 36), "%s　·　%s" % [str(n["label"]), kind_cn], HORIZONTAL_ALIGNMENT_LEFT, 660, 21, UI.C_GOLD)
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
	draw_string(UI.FONT, Vector2(box.position.x + 16, box.position.y + 70), state, HORIZONTAL_ALIGNMENT_LEFT, 660, 17, scol)
	draw_string(UI.FONT, Vector2(box.position.x + 16, box.position.y + 98), "分支 %s" % TREE.branch_name(str(n["branch"])), HORIZONTAL_ALIGNMENT_LEFT, 400, 14, TREE.branch_color(str(n["branch"])))

func _draw_buttons() -> void:
	SKIN.slab(self, CLOSE_RECT, 9.0, Color(0.10, 0.16, 0.28, 0.95), Color(0.35, 0.65, 1.0, 0.6), 2.0)
	draw_string(UI.FONT, Vector2(CLOSE_RECT.position.x, CLOSE_RECT.position.y + 31), "关闭", HORIZONTAL_ALIGNMENT_CENTER, CLOSE_RECT.size.x, 20, UI.C_TEXT)

	for r in [ZOOM_IN, ZOOM_OUT]:
		SKIN.slab(self, r, 9.0, Color(0.10, 0.18, 0.30, 0.95), Color(0.35, 0.62, 0.95, 0.7), 1.5)
	draw_string(UI.FONT, Vector2(ZOOM_IN.position.x, ZOOM_IN.position.y + 28), "+", HORIZONTAL_ALIGNMENT_CENTER, ZOOM_IN.size.x, 22, UI.C_TEXT)
	draw_string(UI.FONT, Vector2(ZOOM_OUT.position.x, ZOOM_OUT.position.y + 28), "－", HORIZONTAL_ALIGNMENT_CENTER, ZOOM_OUT.size.x, 22, UI.C_TEXT)

	SKIN.slab(self, RESET_RECT, 9.0, Color(0.16, 0.10, 0.12, 0.95), Color(0.85, 0.45, 0.45, 0.75), 2.0)
	draw_string(UI.FONT, Vector2(RESET_RECT.position.x, RESET_RECT.position.y + 34), "清空图鉴（点数全退）", HORIZONTAL_ALIGNMENT_CENTER, RESET_RECT.size.x, 17, Color(1.0, 0.85, 0.85))
