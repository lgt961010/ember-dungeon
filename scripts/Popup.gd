extends Node2D

## Popup: floating combat text that drifts up and fades out.

const UI := preload("res://scripts/Ui.gd")

var text := ""
var tint := Color.WHITE
var font_size := 24
var life := 0.62
var drift := Vector2(0, -74)

var label: Label = null
var total := 0.62

func _ready() -> void:
	z_index = 20
	total = life
	label = UI.label(text, font_size, tint)
	label.position = Vector2(-60, -font_size * 0.5)
	label.size = Vector2(120, float(font_size) + 8)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)

func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	position += drift * delta
	if label != null:
		modulate.a = clampf(life / total, 0.0, 1.0)
		label.scale = Vector2.ONE * (1.0 + (total - life) * 0.2)
