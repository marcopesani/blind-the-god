class_name Medal
extends Node2D
## A round picture of a card in a metal ring: a rite on the wire, or a card on its way.

const RADIUS := 40.0
const PIECES := 32

## A part of the sheet of cards.
var picture: AtlasTexture:
	set(value):
		if value != picture:
			picture = value
			queue_redraw()


func _draw() -> void:
	draw_round(self, picture, Vector2.ZERO, RADIUS * 0.94)
	for ring: Array in [[Color("#0d0807"), 0.26], [Color("#b59c6c"), 0.13], [Color("#f1dfb0"), 0.03]]:
		draw_arc(Vector2.ZERO, RADIUS * 0.95, 0, TAU, PIECES * 2, ring[0], RADIUS * ring[1], true)


## Draws a part of a sheet, cut round.
static func draw_round(on: CanvasItem, part: AtlasTexture, centre: Vector2, radius: float) -> void:
	var circle := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in PIECES:
		var way := Vector2.from_angle(TAU * i / PIECES)
		circle.append(centre + way * radius)
		uvs.append((part.region.get_center() + way * part.region.size / 2) / part.atlas.get_size())
	on.draw_colored_polygon(circle, Color.WHITE, uvs, part.atlas)
