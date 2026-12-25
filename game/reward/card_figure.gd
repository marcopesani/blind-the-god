class_name CardFigure
extends Control
## Shows what a card does: the same small board now and with the card, worked out by the real rules,
## or a number that it changes.

const BALL := preload("res://game/art/ball.webp")
const HEARTS := preload("res://game/art/hearts.webp")
const TITLE_FONT := preload("res://game/fonts/title.tres")
const TEXT_FONT := preload("res://game/fonts/text.tres")
const ROWS := 5
const FIRST_COLUMN := 1
const COLUMNS := 6
const HEART := Vector2i(6, 0)
const ARROW_ROOM := 90.0
const CAPTION_ROOM := 60.0
const BONE := Color("#e6dcc3")
const DIM := Color("#b9a98c")
const BRIGHT := Color("#ffd98a")

## Kept here, because a texture that nobody holds is gone before it is drawn.
static var _eyes: Array = range(Magic.NAMES.size()).map(Content.eye)

var card: Card:
	set(value):
		card = value
		queue_redraw()


## The cells that change when the sample burst or the aimed card is played, with the rite [param power] times at work.
static func reached(of: Card, power: int) -> Array[Vector2i]:
	var night := _sample_night(of)
	var sample := Content.card(of.name).sample
	var shot: Shot
	if of.kind == Card.RITE:
		night.boons[of.name] = power
		var burst := Shot.new()
		burst.groups[Magic.NAMES.find(of.name)] = sample
		shot = night.foresee(burst)
	else:
		night.armed = of
		if sample:
			shot = Shot.new()
			shot.cell = sample[0]
			night.match_eyes(shot, [Magic.FIRE, Magic.FROST])
		else:
			shot = night.plan(PI / 2)
	var cells: Array[Vector2i] = []
	for eye: Eye in shot.struck.keys() + shot.turned + shot.wounds.keys() + shot.slain:
		cells.append(eye.cell)
	if of.kind == Card.SHOT:
		for eye in shot.matched:
			cells.append(eye.cell)
	return cells


## A slab of one colour with the sample burst in it, without the thrown eye.
static func _sample_night(of: Card) -> Night:
	var night := Night.new(1, [], Dice.new(0))
	night.board = Board.new()
	for row in ROWS:
		for column in COLUMNS:
			night.board.add(Eye.new(Vector2i(FIRST_COLUMN + column, row), Magic.BOLT))
	var sample := Content.card(of.name).sample
	for i in sample.size():
		night.board.add(Eye.new(sample[i], _hue_in_sample(of, i)))
	if sample:
		night.board.eyes.erase(sample[0])
	if of.name == &"bolt":
		night.board.eyes[HEART].life = 9
	return night


static func _hue_in_sample(of: Card, index: int) -> int:
	if of.kind == Card.RITE:
		return Magic.NAMES.find(of.name)
	@warning_ignore("integer_division")
	return Magic.FIRE if index <= Content.card(of.name).sample.size() / 2 else Magic.FROST


func _draw() -> void:
	if not card:
		return
	var face := Content.card(card.name)
	var half := (size.x - ARROW_ROOM) / 2
	if face.counted:
		_write(TITLE_FONT, face.before, Rect2(0, 0, half, size.y - CAPTION_ROOM), 150, DIM)
		_write(TITLE_FONT, face.after, Rect2(half + ARROW_ROOM, 0, half, size.y - CAPTION_ROOM), 190, BRIGHT)
		_write(TEXT_FONT, face.counted, Rect2(0, size.y - CAPTION_ROOM, size.x, CAPTION_ROOM), 46, BONE)
		_draw_arrow()
	elif card.kind == Card.SHOT:
		_draw_board(Rect2((size.x - half) / 2, 0, half, size.y), "What it hits", reached(card, 0), [])
	else:
		var now := reached(card, 0)
		_draw_board(Rect2(0, 0, half, size.y), "Now", now, now)
		_draw_board(Rect2(half + ARROW_ROOM, 0, half, size.y), "With this card", reached(card, 1), now)
		_draw_arrow()


## [param known] are the cells that were reached without the card. The others get a stronger light.
func _draw_board(room: Rect2, caption: String, cells: Array[Vector2i], known: Array[Vector2i]) -> void:
	var night := _sample_night(card)
	var sample := Content.card(card.name).sample
	if sample:
		night.board.add(Eye.new(sample[0], _hue_in_sample(card, 0)))
	var unit := minf(room.size.x / (COLUMNS + 0.5), (room.size.y - CAPTION_ROOM) / ((ROWS - 1) * Board.ROW_HEIGHT + 1.1))
	var left := room.position.x + (room.size.x - (COLUMNS + 0.5) * unit) / 2 - FIRST_COLUMN * unit
	var glow: Color = _eyes[maxi(0, Magic.NAMES.find(card.name))].glow
	for eye: Eye in night.board.eyes.values():
		var at := Vector2(left, unit * 0.05) + night.board.centre(eye.cell) * unit
		var is_reached := eye.cell in cells
		var is_new := is_reached and eye.cell not in known
		if is_reached:
			draw_circle(at, unit * 0.6, Color(glow, 0.55 if is_new else 0.25))
		_draw_eye(eye, at, unit * 0.46, 1.0 if is_reached or eye.cell in sample or eye.is_heart() else 0.3)
		if is_reached:
			draw_arc(at, unit * 0.48, 0, TAU, 32, Color("#fff2c4") if is_new else glow, unit * (0.09 if is_new else 0.05), true)
	_write(TEXT_FONT, caption, Rect2(room.position.x, size.y - CAPTION_ROOM, room.size.x, CAPTION_ROOM), 46, BONE)


func _draw_eye(eye: Eye, at: Vector2, radius: float, strength: float) -> void:
	if eye.is_heart():
		var picture := Rect2(Vector2.ZERO, Vector2(0.5, 1) * HEARTS.get_size())
		draw_texture_rect_region(HEARTS, Rect2(at, Vector2.ZERO).grow(radius * 1.4), picture)
		return
	var face: EyeFace = _eyes[eye.hue]
	draw_texture_rect(BALL, Rect2(at, Vector2.ZERO).grow(radius), false, Color(face.white, strength))
	var iris: AtlasTexture = face.iris
	draw_texture_rect_region(iris.atlas, Rect2(at, Vector2.ZERO).grow(radius * 0.72), iris.region, Color(1, 1, 1, strength))


func _draw_arrow() -> void:
	var tip := Vector2(size.x / 2 + 32, (size.y - CAPTION_ROOM) / 2)
	draw_line(tip - Vector2(64, 0), tip, BONE, 7)
	draw_polyline([tip + Vector2(-24, -24), tip, tip + Vector2(-24, 24)], BONE, 7)


func _write(font: Font, text: String, room: Rect2, font_size: int, colour: Color) -> void:
	var middle := room.get_center().y + (font.get_ascent(font_size) - font.get_descent(font_size)) / 2
	draw_string(font, Vector2(room.position.x, middle), text, HORIZONTAL_ALIGNMENT_CENTER, room.size.x, font_size, colour)
