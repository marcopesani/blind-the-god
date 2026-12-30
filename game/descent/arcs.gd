class_name Arcs
extends Node2D
## Lines of light: lightning from one place to another, and the crack that the void opens.

const JITTER := 30.0
## Units of the stage between two corners.
const STEP := 65.0
const RIFT_SECONDS := 0.5
const RIFT_LIGHT := Color("#e196ff")
const RIFT_EDGE := Color("#9628ff00")
const RIFT_DARK := Color("#05000a")

var _bolts: Array[Bolt] = []
## Height of each crack, and its age.
var _rifts: Array[Vector2] = []


class Bolt:
	var points: PackedVector2Array
	var colour: Color
	var width: float
	var seconds: float
	var age := 0.0


func strike(from: Vector2, to: Vector2, colour: Color, width: float, seconds := 0.22) -> void:
	var bolt := Bolt.new()
	var corners := maxi(3, roundi(from.distance_to(to) / STEP))
	bolt.points.append(from)
	for i in range(1, corners):
		bolt.points.append(from.lerp(to, i / float(corners)) + Vector2(randf_range(-JITTER, JITTER), randf_range(-JITTER, JITTER)))
	bolt.points.append(to)
	bolt.colour = colour
	bolt.width = width
	bolt.seconds = seconds
	_bolts.append(bolt)


func open_rift(height: float) -> void:
	_rifts.append(Vector2(height, 0))


func move(delta: float) -> void:
	if _bolts.is_empty() and _rifts.is_empty():
		return
	for bolt in _bolts:
		bolt.age += delta
	_bolts = _bolts.filter(func(bolt: Bolt) -> bool: return bolt.age < bolt.seconds)
	for i in _rifts.size():
		_rifts[i].y += delta
	_rifts = _rifts.filter(func(rift: Vector2) -> bool: return rift.y < RIFT_SECONDS)
	queue_redraw()


func _draw() -> void:
	for rift in _rifts:
		_draw_rift(rift.x, sin(minf(1, rift.y / RIFT_SECONDS * 1.2) * PI) * Stage.EYE * 1.1)
	for bolt in _bolts:
		var left := 1 - bolt.age / bolt.seconds
		draw_polyline(bolt.points, Color(bolt.colour, 0.22 * left), bolt.width * 4)
		draw_polyline(bolt.points, Color(bolt.colour, 0.75 * left), bolt.width * 1.5)
		draw_polyline(bolt.points, Color(1, 1, 1, left), bolt.width * 0.5)


func _draw_rift(height: float, open: float) -> void:
	if open <= 1:
		return
	for side: float in [-1.6, 1.6]:
		draw_polygon([Vector2(-Stage.WIDTH, height), Vector2(Stage.WIDTH * 2, height), Vector2(Stage.WIDTH * 2, height + open * side),
				Vector2(-Stage.WIDTH, height + open * side)], [RIFT_LIGHT, RIFT_LIGHT, RIFT_EDGE, RIFT_EDGE])
	draw_set_transform(Vector2(Stage.WIDTH / 2, height), 0, Vector2(Stage.WIDTH * 0.62, open * 0.42))
	draw_circle(Vector2.ZERO, 1, RIFT_DARK)
	draw_set_transform(Vector2.ZERO)
