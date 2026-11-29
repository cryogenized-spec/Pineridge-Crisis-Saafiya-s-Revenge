extends Node2D

var wearer: Node2D
var roofs: Array[Dictionary] = []

func _process(delta: float) -> void:
	for roof in roofs:
		var bounds: Rect2 = roof.area
		var previous: float = roof.alpha
		roof.alpha = move_toward(previous, .21 if bounds.grow(5).has_point(wearer.position) else .97, delta * 3.4)
		if roof.alpha != previous:
			queue_redraw()

func _draw() -> void:
	for roof in roofs:
		var area: Rect2 = roof.area
		var tint: Color = roof.tint
		tint.a = roof.alpha
		draw_rect(Rect2(area.position + Vector2(5, 6), area.size), Color(0.12, .10, .14, tint.a * .36))
		draw_rect(area, tint)
		draw_rect(area, Color(.18,.15,.17,tint.a), false, 2)
		for rib in range(6):
			var x := area.position.x + 3.0 + rib * (area.size.x - 6.0) / 5.0
			draw_line(Vector2(x, area.position.y + 2.0), Vector2(x, area.end.y - 2.0), Color(.77,.71,.63,tint.a * .43), 1)
