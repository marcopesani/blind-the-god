extends Control
## The drop of blood behind the cost of a card.

const RADIUS := 46.0


func _draw() -> void:
	for layer: Array in [[RADIUS + 6, Color("#140405")], [RADIUS, Color("#a50f14")]]:
		var radius: float = layer[0]
		draw_circle(Vector2.ZERO, radius, layer[1], true, -1, true)
		draw_colored_polygon([Vector2(0, -radius * 1.4), Vector2(radius * 0.72, -radius * 0.69), Vector2(-radius * 0.72, -radius * 0.69)], layer[1])
