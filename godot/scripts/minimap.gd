extends Control

var player_pos := Vector3.ZERO
var bot_list: Array = []
var map_info: Dictionary = {}
var loot_list: Array = []
var zona_centro := Vector2.ZERO
var zona_radio := 0.0
var zona_dest_centro := Vector2.ZERO
var zona_dest_radio := 0.0

func refresh(p: Vector3, bots: Array) -> void:
	player_pos = p
	bot_list = bots
	queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0.02, 0.20, 0.30, 0.78))
	var mm: Dictionary = map_info.get("minimap", {})
	draw_rect(r, mm.get("bg", Color(0.85, 0.62, 0.45)))
	var water: Rect2 = mm.get("water", Rect2(0, 0, 0.3, 1))
	draw_rect(Rect2(water.position * size, water.size * size), Color(0.05, 0.62, 0.74, 0.92))
	var road: Rect2 = mm.get("road", Rect2(0.42, 0, 0.2, 1))
	draw_rect(Rect2(road.position * size, road.size * size), Color(0.25, 0.25, 0.28, 0.92))
	for item in loot_list:
		draw_circle(_to_map((item["node"] as Node3D).global_position), 3.0, Color(1, 0.85, 0.2))
	# Circulos de zona: azul = actual, blanco = proxima.
	if zona_dest_radio > 0.0:
		draw_polyline(_circulo(zona_dest_centro, zona_dest_radio), Color(1, 1, 1, 0.9), 2.0)
	if zona_radio > 0.0:
		draw_polyline(_circulo(zona_centro, zona_radio), Color(0.25, 0.65, 1.0, 0.95), 3.0)
	draw_rect(r, Color(1, 1, 1, 0.55), false, 1.5)
	for b in bot_list:
		if b["dead"]:
			continue
		var bp: Vector3 = (b["body"] as Node3D).global_position
		var pt := _to_map(bp)
		if r.has_point(pt):
			draw_circle(pt, 3.5, Color(1, 0.25, 0.25))
	draw_circle(_to_map(player_pos), 5.0, Color(0.3, 1, 0.45))
	draw_circle(_to_map(player_pos), 5.0, Color.WHITE, false, 1.5)

func _to_map(p: Vector3) -> Vector2:
	var b: Rect2 = map_info.get("bounds", Rect2(-14, -105, 28, 210))
	var x := (p.x - b.position.x) / b.size.x * size.x
	var y := (p.z - b.position.y) / b.size.y * size.y
	return Vector2(clamp(x, 4, size.x - 4), clamp(y, 4, size.y - 4))

func _circulo(centro: Vector2, radio: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(49):
		var a := TAU * float(i) / 48.0
		pts.append(_to_map(Vector3(centro.x + cos(a) * radio, 0, centro.y + sin(a) * radio)))
	return pts
