class_name TrialGuide
extends Guide
## Points at things in a [Vision]: the way of the throw, what only the mark reaches, and what the throw needs for it.

const GOLD := Color("#ffd98a")
const STONE := Color("#6b5b4e")
const HITS_SIZE := 78
const WALL := 34.0
const TICK := 26.0

## The middles of the gold rings, on the stage.
var gold: PackedVector2Array:
	set(value):
		gold = value
		queue_redraw()
## The way of the second throw, if the mark gives one.
var echo: PackedVector2Array
## Hits on hearts, by the middle of each heart.
var hits: Dictionary[Vector2, int]
## With the mark, what the mark looks at is gold: the bounce, and how deep the eye lands.
var has_mark := false
## Where the throw bounces off a wall.
var bounces: PackedVector2Array
## From the row of the thrown eye to the lowest one, one point for each row.
var depth: PackedVector2Array


func show_throw(cast: Cast, eye: EyeFace) -> void:
	bounces = PackedVector2Array(Array(cast.points.slice(1, -2)).map(Stage.at)) if cast.has_bounced() else PackedVector2Array()
	depth.clear()
	_show_way(cast.points if cast.points.size() > 1 else PackedVector2Array(), eye, [])


## Only a throw that counts as deep in the rules gets a scale beside it.
func show_depth(cast: Cast, body: Body) -> void:
	if cast.is_deep:
		var at := body.centre(cast.cell)
		for row in body.lowest_row() - Body.row_of(cast.cell) + 1:
			depth.append(Stage.at(at + Vector2(0, row * Board.ROW_HEIGHT)))


## The throw is on its way. The rest stays.
func hide_way() -> void:
	_hide_way()


func _draw() -> void:
	super()
	if _points and echo:
		var first := _points
		_points = echo
		_draw_way()
		_points = first
	var colour := GOLD if has_mark else STONE
	for at in bounces:
		var side := signf(at.x - Stage.WIDTH / 2)
		draw_rect(Rect2(at.x + side * (EyeView.RADIUS + WALL / 2) - WALL / 2, at.y - 3000, WALL, 6000), STONE)
		for i: int in [1, 2]:
			draw_arc(at + Vector2(side * EyeView.RADIUS, 0), i * 24, 0, TAU, 32, colour, 6, true)
	if depth:
		draw_line(depth[0], depth[-1], colour, 7, true)
		for at in depth:
			draw_line(at - Vector2(TICK, 0), at + Vector2(TICK, 0), colour, 7, true)
	for at in gold:
		draw_arc(at, EyeView.RADIUS, 0, TAU, 40, GOLD, 8, true)
	for at in hits:
		var tint := GOLD if at in gold else BONE
		var from := at + Vector2(-EyeView.RADIUS * 2, HITS_SIZE * 0.35)
		draw_string_outline(FONT, from, "−%d" % hits[at], HORIZONTAL_ALIGNMENT_CENTER, EyeView.RADIUS * 4, HITS_SIZE, 22, Color("#140405"))
		draw_string(FONT, from, "−%d" % hits[at], HORIZONTAL_ALIGNMENT_CENTER, EyeView.RADIUS * 4, HITS_SIZE, tint)
