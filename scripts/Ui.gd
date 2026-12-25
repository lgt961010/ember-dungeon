extends RefCounted

## Ui: shared font + tiny helpers so every label uses the Chinese font.

const FONT := preload("res://assets/font_sc.ttf")

const C_TEXT := Color(0.88, 0.93, 1.0)
const C_DIM := Color(0.6, 0.68, 0.82)
const C_GOLD := Color(1.0, 0.82, 0.32)
const C_BLUE := Color(0.42, 0.78, 1.0)
const C_RED := Color(1.0, 0.45, 0.48)
const C_GREEN := Color(0.55, 1.0, 0.72)
const C_WHITE := Color(0.86, 0.88, 0.92)

static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = FONT
	t.default_font_size = 22
	return t

static func label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.65))
	l.add_theme_constant_override("outline_size", 4)
	return l
