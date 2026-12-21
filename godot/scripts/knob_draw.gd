extends Control

func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, size.x * 0.48, Color(1, 1, 1, 0.22))
	draw_arc(c, size.x * 0.48, 0, TAU, 40, Color(1, 1, 1, 0.55), 2.0)
	draw_circle(c, size.x * 0.14, Color(1, 1, 1, 0.75))
