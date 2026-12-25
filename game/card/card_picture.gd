class_name CardPicture
extends Control
## The painting of a card. The one of a rite is round.

const PIECES := 48

var card: Card:
	set(value):
		card = value
		_picture = Content.card(card.name).picture
		queue_redraw()
## Nothing is drawn around the painting when this is transparent.
var border := Color.TRANSPARENT:
	set(value):
		border = value
		queue_redraw()
## A warm light around it.
var is_glowing := false

## Kept here, because a texture that nobody holds is gone before it is drawn.
var _picture: AtlasTexture


func _draw() -> void:
	var edge := _edge()
	var uvs := PackedVector2Array()
	for point in edge:
		uvs.append((_picture.region.position + point / size * _picture.region.size) / _picture.atlas.get_size())
	if is_glowing:
		for i in 5:
			_draw_edge(edge, Color(1, 0.6, 0.2, 0.22), 8 + i * 9)
	draw_colored_polygon(edge, Color.WHITE, uvs, _picture.atlas)
	_draw_edge(edge, border, 5)


func _edge() -> PackedVector2Array:
	if card.kind != Card.RITE:
		return [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	var circle := PackedVector2Array()
	for i in PIECES:
		circle.append(size / 2 + Vector2.from_angle(TAU * i / PIECES) * size / 2)
	return circle


func _draw_edge(edge: PackedVector2Array, colour: Color, width: float) -> void:
	if colour.a:
		draw_polyline(edge + PackedVector2Array([edge[0], edge[1]]), colour, width)
