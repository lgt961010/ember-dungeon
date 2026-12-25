extends RefCounted

## Skin: 统一的视觉层。所有面板都通过它画圆角卡片、渐变底、发光和按钮，
## 这样主页 / 背包 / 宝石背包 / 局内 HUD 看起来是同一个东西。

const UI := preload("res://scripts/Ui.gd")

# 主色板
const BG_TOP := Color(0.035, 0.052, 0.095)
const BG_BOT := Color(0.014, 0.020, 0.040)
const PANEL_TOP := Color(0.070, 0.105, 0.170, 0.97)
const PANEL_BOT := Color(0.035, 0.055, 0.100, 0.97)
const EDGE := Color(0.26, 0.45, 0.70, 0.55)
const EDGE_HOT := Color(0.55, 0.85, 1.0, 0.95)

# ---------------------------------------------------------------- 几何

## 圆角矩形的轮廓点（顺时针，从右上角开始）
static func round_points(rect: Rect2, radius: float, seg: int = 7) -> PackedVector2Array:
	var rr: float = minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	if rr <= 0.5:
		return PackedVector2Array([
			rect.position,
			Vector2(rect.position.x + rect.size.x, rect.position.y),
			rect.position + rect.size,
			Vector2(rect.position.x, rect.position.y + rect.size.y),
		])
	var pts := PackedVector2Array()
	var cs := [
		[Vector2(rect.position.x + rect.size.x - rr, rect.position.y + rr), -PI * 0.5],
		[Vector2(rect.position.x + rect.size.x - rr, rect.position.y + rect.size.y - rr), 0.0],
		[Vector2(rect.position.x + rr, rect.position.y + rect.size.y - rr), PI * 0.5],
		[Vector2(rect.position.x + rr, rect.position.y + rr), PI],
	]
	for c in cs:
		var center: Vector2 = c[0]
		var a0: float = c[1]
		for i in range(seg + 1):
			var a: float = a0 + PI * 0.5 * float(i) / float(seg)
			pts.append(center + Vector2(cos(a), sin(a)) * rr)
	return pts

# ---------------------------------------------------------------- 底色

static func backdrop(ci: CanvasItem, rect: Rect2) -> void:
	var p := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	ci.draw_polygon(p, PackedColorArray([BG_TOP, BG_TOP, BG_BOT, BG_BOT]))

## 网格底纹，越往下越淡
static func grid(ci: CanvasItem, rect: Rect2, step: float, tint: Color) -> void:
	var y: float = rect.position.y
	while y < rect.end.y:
		var t: float = (y - rect.position.y) / maxf(1.0, rect.size.y)
		ci.draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), Color(tint.r, tint.g, tint.b, tint.a * (1.0 - t * 0.6)), 1.0)
		y += step
	var x: float = rect.position.x
	while x < rect.end.x:
		ci.draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), tint, 1.0)
		x += step

## 柔光球（多层极淡同心圆叠加，避免出现一圈圈的硬边）
static func glow(ci: CanvasItem, center: Vector2, radius: float, tint: Color) -> void:
	for i in range(9):
		var t: float = float(i) / 8.0
		ci.draw_circle(center, radius * (1.0 - t * 0.86), Color(tint.r, tint.g, tint.b, tint.a * 0.045))

# ---------------------------------------------------------------- 卡片

static func shadow(ci: CanvasItem, rect: Rect2, radius: float, strength: float = 0.45) -> void:
	for i in range(4):
		var g: float = float(i + 1) * 3.0
		var r := Rect2(rect.position + Vector2(0, 2.0 + float(i) * 1.5), rect.size + Vector2(g * 0.6, g))
		ci.draw_colored_polygon(round_points(r.grow(0.0), radius + g * 0.4), Color(0, 0, 0, strength * 0.10))

## 圆角渐变面板：返回内部可用区域（供调用方排版）
static func panel(ci: CanvasItem, rect: Rect2, radius: float = 12.0, border: Color = EDGE, border_w: float = 1.6, hot: bool = false) -> void:
	var pts := round_points(rect, radius)
	var cols := PackedColorArray()
	for p in pts:
		var t: float = clampf((p.y - rect.position.y) / maxf(1.0, rect.size.y), 0.0, 1.0)
		cols.append(PANEL_TOP.lerp(PANEL_BOT, t))
	ci.draw_polygon(pts, cols)
	# 内侧顶部高光
	ci.draw_line(Vector2(rect.position.x + radius, rect.position.y + 1.5), Vector2(rect.end.x - radius, rect.position.y + 1.5), Color(1, 1, 1, 0.10 if not hot else 0.18), 1.5)
	var loop := pts
	loop.append(pts[0])
	ci.draw_polyline(loop, border if not hot else EDGE_HOT, border_w, true)

## 纯色圆角块（卡片内部的小格子、药水槽等）
static func slab(ci: CanvasItem, rect: Rect2, radius: float, fill: Color, border: Color = Color(0, 0, 0, 0), bw: float = 0.0) -> void:
	var pts := round_points(rect, radius)
	ci.draw_colored_polygon(pts, fill)
	if border.a > 0.01 and bw > 0.0:
		var loop := pts
		loop.append(pts[0])
		ci.draw_polyline(loop, border, bw, true)

## 左侧色条的卡片（主页菜单、列表项）
static func list_item(ci: CanvasItem, rect: Rect2, accent: Color, hot: bool = false) -> void:
	if hot:
		shadow(ci, rect, 10.0, 0.7)
		ci.draw_colored_polygon(round_points(rect.grow(3.0), 13.0), Color(accent.r, accent.g, accent.b, 0.12))
	panel(ci, rect, 10.0, Color(accent.r, accent.g, accent.b, 0.9 if hot else 0.42), 2.0 if hot else 1.4, hot)
	# 左侧竖条（圆角）
	slab(ci, Rect2(rect.position + Vector2(0, 0), Vector2(5.0, rect.size.y)), 3.0, accent)
	if hot:
		for i in range(3):
			ci.draw_line(Vector2(rect.position.x + 5, rect.position.y + 4 + float(i)), Vector2(rect.position.x + 5, rect.end.y - 4 - float(i)), Color(1, 1, 1, 0.10), 1.0)

# ---------------------------------------------------------------- 条与文字

static func bar(ci: CanvasItem, rect: Rect2, frac: float, fill: Color, bg: Color = Color(0.09, 0.12, 0.19, 0.95), radius: float = 5.0) -> void:
	slab(ci, rect, radius, bg, Color(0.22, 0.34, 0.50, 0.55), 1.0)
	var f: float = clampf(frac, 0.0, 1.0)
	if f <= 0.001:
		return
	var w: float = maxf(radius * 2.0, rect.size.x * f)
	var r := Rect2(rect.position, Vector2(w, rect.size.y))
	var pts := round_points(r, radius)
	var cols := PackedColorArray()
	var top: Color = fill.lightened(0.28)
	for p in pts:
		var t: float = clampf((p.y - r.position.y) / maxf(1.0, r.size.y), 0.0, 1.0)
		cols.append(top.lerp(fill, t))
	ci.draw_polygon(pts, cols)
	ci.draw_line(Vector2(r.position.x + radius, r.position.y + 1.0), Vector2(r.end.x - radius, r.position.y + 1.0), Color(1, 1, 1, 0.30), 1.0)

## 带阴影的标题字
static func title(ci: CanvasItem, pos: Vector2, text: String, fsize: int, color: Color, width: float = -1.0) -> void:
	ci.draw_string(UI.FONT, pos + Vector2(0, 2), text, HORIZONTAL_ALIGNMENT_LEFT, width, fsize, Color(0, 0, 0, 0.55))
	ci.draw_string(UI.FONT, pos, text, HORIZONTAL_ALIGNMENT_LEFT, width, fsize, color)

## 顶部一条细的装饰分割线（左端带一个亮点）
static func divider(ci: CanvasItem, from: Vector2, to: Vector2, tint: Color) -> void:
	ci.draw_line(from, to, Color(tint.r, tint.g, tint.b, 0.35), 1.0)
	ci.draw_circle(from + Vector2(0, 0.5), 2.6, tint)

## 角标小胶囊（用来标"新""热门"之类）
static func pill(ci: CanvasItem, rect: Rect2, text: String, tint: Color, fsize: int = 14) -> void:
	slab(ci, rect, rect.size.y * 0.5, Color(tint.r, tint.g, tint.b, 0.20), Color(tint.r, tint.g, tint.b, 0.8), 1.2)
	ci.draw_string(UI.FONT, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.5 + float(fsize) * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fsize, tint)
