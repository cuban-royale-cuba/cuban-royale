extends Control

func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, size.x * 0.48, Color(0, 0, 0, 0.18))
	draw_arc(c, size.x * 0.48, 0, TAU, 48, Color(1, 1, 1, 0.35), 2.0)
	draw_arc(c, size.x * 0.30, 0, TAU, 40, Color(1, 1, 1, 0.16), 1.5)
