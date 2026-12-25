extends Node2D

## Drop: coin, currency, gem or equipment lying on the ground and auto picked up.

const ITEMS := preload("res://scripts/Items.gd")
const GEMS := preload("res://scripts/Gems.gd")

var kind := "coin"
var value := 1
var item_name := ""
var rarity := 0
var tint := Color(0.85, 0.88, 0.95)
var affixes: Array = []
var item: Dictionary = {}
var gem_type := "support"
var gem_id := "multi"
var currency_id := "transmute"
var game = null
var life := 45.0
var phase := 0.0
var collected := false

func _ready() -> void:
	add_to_group("drops")
	phase = randf() * TAU
	z_index = 2
	queue_redraw()

func _process(delta: float) -> void:
	if collected:
		return
	if game != null and (game.is_paused or game.is_over):
		return

	life -= delta
	if life <= 0.0:
		queue_free()
		return

	phase += delta * 3.2
	queue_redraw()

	var p = game.player if game != null else null
	if p == null or not is_instance_valid(p):
		return

	var dist: float = global_position.distance_to(p.global_position)
	var reach: float = p.eff_pickup()
	if dist < reach and reach > 1.0:
		var pull: float = clampf(1.0 - dist / reach, 0.12, 1.0)
		var dir: Vector2 = (p.global_position - global_position).normalized()
		position += dir * (140.0 + 780.0 * pull) * delta
		if dist < 34.0:
			_collect(p)

func _collect(p) -> void:
	collected = true
	if kind == "coin":
		var amount: int = maxi(1, int(round(float(value) * p.eff_gold())))
		game.add_coin(amount)
	elif kind == "currency":
		if currency_id == "prism" and p.has_method("add_gem_quality"):
			# 棱镜拾取即用：技能石品质 +5%
			p.add_gem_quality()
		else:
			p.add_currency(currency_id, 1)
			game.spawn_popup(str(ITEMS.CURRENCY[currency_id]["name"]), global_position, tint, 24)
	elif kind == "gem":
		p.add_gem(gem_type, gem_id)
	else:
		if p.add_equip_item(item):
			game.spawn_popup(item_name, global_position, tint, 26)
		else:
			game.add_coin(12)
			game.spawn_popup("背包已满 → 12 金币", global_position, Color(1.0, 0.82, 0.3), 22)
	queue_free()

func _draw() -> void:
	var bob := sin(phase) * 2.0
	if kind == "coin":
		draw_circle(Vector2(0, bob + 4.0), 9.0, Color(0, 0, 0, 0.3))
		draw_circle(Vector2(0, bob), 9.0, Color(1.0, 0.82, 0.28))
		draw_circle(Vector2(0, bob), 5.0, Color(1.0, 0.95, 0.65))
		return

	if kind == "currency":
		draw_circle(Vector2(0, bob + 4.0), 12.0, Color(0, 0, 0, 0.3))
		draw_circle(Vector2(0, bob), 12.0, tint)
		draw_arc(Vector2(0, bob), 12.0, 0.0, TAU, 24, Color(1, 1, 1, 0.85), 2.0)
		draw_circle(Vector2(0, bob), 4.5, Color(0.12, 0.14, 0.2, 0.9))
		return

	if kind == "gem":
		var pts := PackedVector2Array()
		for i in range(6):
			var ang: float = phase * 0.4 + float(i) * TAU / 6.0
			pts.append(Vector2(cos(ang), sin(ang)) * 13.0 + Vector2(0, bob))
		draw_circle(Vector2(0, 4 + bob), 12.0, Color(0, 0, 0, 0.28))
		draw_colored_polygon(pts, tint)
		var closed := PackedVector2Array(pts)
		closed.append(pts[0])
		draw_polyline(closed, Color(1, 1, 1, 0.85), 2.0)
		return

	var s := 13.0
	var a := sin(phase * 0.8) * 0.5
	var square := PackedVector2Array()
	for i in range(4):
		var ang2: float = a + float(i) * TAU / 4.0
		square.append(Vector2(cos(ang2), sin(ang2)) * s + Vector2(0, bob))
	draw_circle(Vector2(0, 4), s * 1.35, Color(0, 0, 0, 0.28))
	draw_colored_polygon(square, tint)
	var closed_sq := PackedVector2Array(square)
	closed_sq.append(square[0])
	draw_polyline(closed_sq, Color(1, 1, 1, 0.85), 2.0)
