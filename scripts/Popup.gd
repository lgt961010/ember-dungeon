extends Node2D

## Popup: floating combat text that drifts up and fades out.

var text := ""
var tint := Color.WHITE
var life := 0.55
var drift := Vector2(0, -70)

var label: Label = null

func _ready() -> void:
	z_index = 20
	label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", tint)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	label.add_theme_constant_override("outline_size", 5)
	label.position = Vector2(-18, -14)
	add_child(label)

func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	position += drift * delta
	if label != null:
		modulate.a = clampf(life / 0.55, 0.0, 1.0)
		label.scale = Vector2.ONE * (1.0 + (0.55 - life) * 0.25)
