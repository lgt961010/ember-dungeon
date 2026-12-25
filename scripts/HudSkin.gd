extends Control

## HudSkin: 局内 HUD 的装饰层。只画“底”，不参与任何点击（mouse_filter 全忽略），
## 靠它把原来一堆方块边框换成圆角卡片 + 上下渐隐的暗带。

const SKIN := preload("res://scripts/Skin.gd")

func _ready() -> void:
	name = "HudSkin"
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = -1

func _draw() -> void:
	_band(Rect2(0, 0, 1280, 150), true)
	_band(Rect2(0, 596, 1280, 124), false)
	# 左上：等级 / 血 / 蓝 / 经验
	SKIN.panel(self, Rect2(14, 4, 520, 94), 14.0, Color(0.32, 0.58, 0.92, 0.42), 1.4)
	# 右上：背包 / 通货 / 结算 / 三瓶药剂
	SKIN.panel(self, Rect2(1100, 2, 180, 302), 14.0, Color(0.32, 0.58, 0.92, 0.38), 1.4)

func _band(rect: Rect2, top_heavy: bool) -> void:
	var c1 := Color(0.008, 0.015, 0.030, 0.62 if top_heavy else 0.0)
	var c2 := Color(0.008, 0.015, 0.030, 0.0 if top_heavy else 0.62)
	var p := PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	])
	draw_polygon(p, PackedColorArray([c1, c1, c2, c2]))
