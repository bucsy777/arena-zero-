class_name MenuIcon
extends Control
## Lightweight, resolution-independent line icons for the tactical UI.

@export var icon_kind := "target"
@export var tint := Color(1.0, 0.48, 0.22)

func _draw() -> void:
	var side := minf(size.x, size.y)
	if side <= 1.0:
		return
	var scale_factor := side / 64.0
	var offset := (size - Vector2.ONE * side) * 0.5
	draw_set_transform(offset, 0.0, Vector2.ONE * scale_factor)
	var white := Color(0.94, 0.96, 1.0, 0.96)
	var accent := tint
	var dim := Color(white.r, white.g, white.b, 0.42)
	match icon_kind:
		"target", "headshot":
			draw_arc(Vector2(32, 32), 19, 0.0, TAU, 40, white, 3.5, true)
			draw_circle(Vector2(32, 32), 4.0, accent)
			var tick_points := PackedVector2Array([Vector2(32, 4), Vector2(32, 47), Vector2(4, 32), Vector2(47, 32)])
			for point: Vector2 in tick_points:
				var end_point := point + (Vector2(32, 32) - point).normalized() * 7.0
				draw_line(point, end_point, white, 3.0, true)
			if icon_kind == "headshot":
				draw_line(Vector2(20, 45), Vector2(44, 21), accent, 3.5, true)
		"host":
			draw_arc(Vector2(32, 43), 12, PI * 1.15, PI * 1.85, 24, white, 3.2, true)
			draw_arc(Vector2(32, 43), 23, PI * 1.18, PI * 1.82, 28, accent, 3.2, true)
			draw_arc(Vector2(32, 43), 33, PI * 1.20, PI * 1.80, 32, dim, 2.5, true)
			draw_circle(Vector2(32, 45), 4.2, white)
		"friend":
			draw_circle(Vector2(23, 23), 8, white, false, 3.2, true)
			draw_circle(Vector2(43, 26), 6, accent, false, 3.0, true)
			draw_arc(Vector2(23, 56), 19, PI * 1.08, PI * 1.92, 24, white, 3.2, true)
			draw_arc(Vector2(43, 54), 15, PI * 1.08, PI * 1.92, 20, accent, 3.0, true)
		"map":
			draw_colored_polygon(PackedVector2Array([Vector2(5, 14), Vector2(23, 8), Vector2(42, 14), Vector2(59, 8), Vector2(59, 50), Vector2(41, 57), Vector2(23, 50), Vector2(5, 57)]), Color(white.r, white.g, white.b, 0.10))
			draw_polyline(PackedVector2Array([Vector2(5, 14), Vector2(23, 8), Vector2(42, 14), Vector2(59, 8), Vector2(59, 50), Vector2(41, 57), Vector2(23, 50), Vector2(5, 57), Vector2(5, 14)]), white, 3.0, true)
			draw_line(Vector2(23, 8), Vector2(23, 50), accent, 3.0, true)
			draw_line(Vector2(42, 14), Vector2(41, 57), white, 2.5, true)
		"shop":
			draw_line(Vector2(8, 25), Vector2(47, 25), white, 5.0, true)
			draw_line(Vector2(37, 25), Vector2(59, 25), accent, 3.5, true)
			draw_line(Vector2(20, 26), Vector2(20, 42), white, 4.0, true)
			draw_line(Vector2(20, 42), Vector2(31, 42), white, 4.0, true)
			draw_line(Vector2(31, 42), Vector2(34, 28), white, 4.0, true)
			draw_line(Vector2(10, 20), Vector2(16, 25), accent, 3.5, true)
			draw_line(Vector2(48, 21), Vector2(48, 29), accent, 2.5, true)
		"gyro":
			draw_rect(Rect2(20, 5, 25, 52), white, false, 3.2, true)
			draw_line(Vector2(27, 12), Vector2(38, 12), dim, 2.3, true)
			draw_circle(Vector2(32.5, 49), 2.4, white)
			draw_arc(Vector2(32, 32), 12, PI * 1.15, PI * 0.1, 24, accent, 3.2, true)
			draw_line(Vector2(42, 17), Vector2(49, 19), accent, 3.0, true)
		"quality":
			draw_arc(Vector2(32, 42), 24, PI, TAU, 30, white, 3.2, true)
			draw_line(Vector2(32, 42), Vector2(46, 23), accent, 4.0, true)
			draw_circle(Vector2(32, 42), 4, white)
			draw_line(Vector2(12, 42), Vector2(18, 42), dim, 2.5, true)
			draw_line(Vector2(46, 42), Vector2(52, 42), dim, 2.5, true)
		"crouch":
			draw_circle(Vector2(39, 15), 6, white, false, 3.0, true)
			draw_line(Vector2(35, 22), Vector2(27, 34), white, 4.0, true)
			draw_line(Vector2(27, 34), Vector2(43, 38), accent, 4.0, true)
			draw_line(Vector2(27, 34), Vector2(17, 49), white, 4.0, true)
			draw_line(Vector2(17, 49), Vector2(48, 49), white, 4.0, true)
		"lean":
			draw_line(Vector2(32, 12), Vector2(32, 52), white, 3.0, true)
			draw_line(Vector2(25, 22), Vector2(12, 29), accent, 4.0, true)
			draw_line(Vector2(12, 29), Vector2(24, 36), accent, 4.0, true)
			draw_line(Vector2(39, 22), Vector2(52, 29), white, 4.0, true)
			draw_line(Vector2(52, 29), Vector2(40, 36), white, 4.0, true)
		"exit":
			draw_rect(Rect2(8, 8, 34, 48), white, false, 3.0, true)
			draw_circle(Vector2(34, 33), 2.2, accent)
			draw_line(Vector2(26, 32), Vector2(57, 32), accent, 4.0, true)
			draw_line(Vector2(47, 22), Vector2(57, 32), accent, 4.0, true)
			draw_line(Vector2(57, 32), Vector2(47, 42), accent, 4.0, true)
		"prev":
			draw_line(Vector2(40, 10), Vector2(19, 32), white, 4.0, true)
			draw_line(Vector2(19, 32), Vector2(40, 54), white, 4.0, true)
		"next":
			draw_line(Vector2(24, 10), Vector2(45, 32), white, 4.0, true)
			draw_line(Vector2(45, 32), Vector2(24, 54), white, 4.0, true)
		"kill":
			draw_line(Vector2(13, 13), Vector2(51, 51), white, 4.0, true)
			draw_line(Vector2(51, 13), Vector2(13, 51), accent, 4.0, true)
			draw_circle(Vector2(32, 32), 5, white, false, 2.5, true)
		_:
			draw_circle(Vector2(32, 32), 18, white, false, 3.0, true)
			draw_circle(Vector2(32, 32), 5, accent)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
