class_name Lids
extends Control
## The whole screen is an eye. It shuts between two screens, and takes all touches until it is open again.

const SECONDS := 0.53
const PIECES := 24
const PICTURE := preload("res://game/art/lidfull.webp")

## 0 is shut, 1 is open.
var _opening := 0.0:
	set(value):
		_opening = value
		queue_redraw()
var _tween: Tween


func open() -> void:
	await _move(1.0)
	hide()


func shut() -> void:
	show()
	await _move(0.0)


func _move(to: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"_opening", to, SECONDS * absf(to - _opening)).set_trans(Tween.TRANS_SINE)
	await _tween.finished


func _draw() -> void:
	var picture := Vector2(maxf(size.y * 1.02, size.x * 16 / 9) * 9 / 16, maxf(size.y * 1.02, size.x * 16 / 9))
	var top := size.y * 0.6 - picture.y * 0.6
	var seam := top + picture.y * 0.772
	_draw_lid(seam - size.y * 2.1 * _opening, -9, picture, top, seam)
	_draw_lid(seam + size.y * 1.3 * _opening, size.y + 9, picture, top, seam)


## The skin between a curved edge and the side of the screen where this lid comes from.
func _draw_lid(bend: float, side: float, picture: Vector2, top: float, seam: float) -> void:
	var corner := top + picture.y * 0.462
	var skin := Rect2((size.x - picture.x) / 2, top + (bend - seam) / 2, picture.x, picture.y)
	var edge := PackedVector2Array()
	for i in PIECES + 1:
		var at := Vector2(-size.x * 0.6, corner).bezier_interpolate(
				Vector2(size.x * 0.133, lerpf(corner, bend, 2 / 3.0)), Vector2(size.x * 0.867, lerpf(corner, bend, 2 / 3.0)),
				Vector2(size.x * 1.6, corner), i / float(PIECES))
		at.y = maxf(at.y, side) if side < 0 else minf(at.y, side)
		edge.append(at)
	for i in PIECES:
		var corners := PackedVector2Array([edge[i], edge[i + 1], Vector2(edge[i + 1].x, side), Vector2(edge[i].x, side)])
		var uvs := PackedVector2Array()
		for point in corners:
			uvs.append(((point - skin.position) / skin.size).clampf(0, 1))
		draw_primitive(corners, [Color.WHITE], uvs, PICTURE)
	if _opening > 0:
		draw_polyline(edge, Color("#120405"), 28)
