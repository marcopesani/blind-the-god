class_name Ledger
extends Node2D
## The row below the eyes of a [Vision]: what the mark looks at, an arrow, and what the mark changes. It is made from
## what the [Sample] says, and it is empty when the eyes alone tell everything.

const SIZE := 130.0
## Candles and the flask stand higher than the rest.
const TALLEST := 182.0
const CANDLES_WIDTH := 200.0
const CANDLES_FOOT := Vector2(102, Stage.STONE)
const FLASK_FOOT := Vector2(0, Flask.SIZE.y * 0.514)
const GAP := 34.0
const PIP := 104.0
const FONT := preload("res://game/fonts/title.tres")
const TEXT := 62
const BONE := Color("#f4ead0")
const DARK := Color("#140405")
const EMPTY := Color(1, 1, 1, 0.32)
const RED := Color("#ff3a28")
const BAR := 300.0
const RING := 34.0
const ARROW := 80.0
## Around what the mark looks at.
const FRAME := 14.0
const FRAME_LOOK := preload("res://game/descent/ledger_frame.tres")
const CARD := Vector2(130, 130)

## What the mark looks at, then an arrow, and then what it changes. From left to right.
var _parts: Array[Part] = []
var _sample: Sample
var _without: Trial
## What is shown now: this trial, before its throw has landed or after it.
var _trial: Trial
var _is_over := false
## The colour of each link, for the longer one of the two chains.
var _links: Array[int] = []
var _lit := 0

@onready var _candles: Candles = $Candles
@onready var _flask: Flask = $Flask


class Part:
	var width: float
	## Without it, a node stands here.
	var draw: Callable
	var node: Node2D
	## The middle of the bottom of the node, as it draws itself.
	var foot: Vector2
	## The mark looks at it. It gets a gold frame when the mark is there.
	var is_cause := false
	var at := 0.0

	func _init(wide: float, how: Callable, what: Node2D = null, on := Vector2.ZERO) -> void:
		width = wide
		draw = how
		node = what
		foot = on


func set_up(sample: Sample, without: Trial, with: Trial) -> void:
	_sample = sample
	_without = without
	_trial = without
	for wave in with.casts[0].waves:
		if wave.bursts:
			_links.append(wave.bursts[0].hue)
	var causes := _causes(with)
	for part in causes:
		part.is_cause = true
	var results := _results(with)
	_parts = causes
	if causes and results:
		_parts.append(Part.new(ARROW, _draw_arrow))
	_parts.append_array(results)
	var at := 0.0
	for part in _parts:
		part.at = at
		at += part.width + GAP
		if part.node:
			part.node.position = Vector2(at - GAP - part.width / 2, SIZE) - part.foot
	_candles.visible = _has(_candles)
	_flask.visible = _has(_flask)


func _causes(with: Trial) -> Array[Part]:
	var parts: Array[Part] = []
	var is_chain := _sample.counts == Sample.Count.LINKS
	if _sample.card:
		parts.append(Part.new(CARD.x, _draw_card.bind(Content.card(_sample.card).picture)))
	if _sample.dead_hearts:
		parts.append(Part.new(SIZE, _draw_dead_heart))
	if _sample.last_falls or _sample.tells_falls:
		parts.append(Part.new(SIZE * 1.8, _draw_falls))
	if _sample.eaten:
		parts.append(Part.new(BAR + PIP, _draw_eaten))
	if is_chain and _sample.candles:
		parts.append(Part.new(CANDLES_WIDTH, Callable(), _candles, CANDLES_FOOT))
	if is_chain and _sample.blood != Vigil.BLOOD_START:
		parts.append(Part.new(Flask.SIZE.x, Callable(), _flask, FLASK_FOOT))
	if is_chain and with.casts[0].is_raging:
		parts.append(Part.new(BAR, _draw_rage))
	return parts


func _results(with: Trial) -> Array[Part]:
	match _sample.counts:
		Sample.Count.LINKS: return [Part.new(PIP * _links.size(), _draw_links)]
		Sample.Count.CHARGE: return [Part.new(PIP * with.charge, _draw_charge.bind(with.charge))]
		Sample.Count.CANDLES: return [Part.new(CANDLES_WIDTH, Callable(), _candles, CANDLES_FOOT)]
		Sample.Count.BLOOD: return [Part.new(Flask.SIZE.x, Callable(), _flask, FLASK_FOOT), Part.new(SIZE, _draw_more_blood)]
		Sample.Count.RAGE: return [Part.new(BAR, _draw_rage)]
	return []


func _has(node: Node2D) -> bool:
	return _parts.any(func(part: Part) -> bool: return part.node == node)


func width() -> float:
	return _parts[-1].at + _parts[-1].width if _parts else 0.0


func height() -> float:
	return 0.0 if _parts.is_empty() else TALLEST if _candles.visible or _flask.visible else SIZE + FRAME


## What is there before the throw.
func show_before(trial: Trial) -> void:
	_show(trial, false)
	_lit = 0
	_candles.light(trial.night.candles, trial.night.candles_full)
	_flask.fill(trial.night.blood, false)


func show_after(trial: Trial) -> void:
	_show(trial, true)
	_lit = trial.casts[0].links()
	if _sample.counts == Sample.Count.CANDLES:
		_candles.light(trial.candles, trial.night.candles_full)
	_flask.fill(trial.blood)


func _show(trial: Trial, is_over: bool) -> void:
	_trial = trial
	_is_over = is_over
	queue_redraw()


func light_link(number: int) -> void:
	_lit = number
	queue_redraw()


func _has_mark() -> bool:
	return _trial != _without


## Each part stands on the same line, at y = [constant SIZE].
func _draw() -> void:
	for part in _parts:
		draw_set_transform(Vector2(part.at, 0))
		if part.is_cause and _has_mark():
			var tall := TALLEST if part.node else SIZE
			draw_style_box(FRAME_LOOK, Rect2(0, SIZE - tall, part.width, tall).grow(FRAME))
		if part.draw:
			part.draw.call()
	draw_set_transform(Vector2.ZERO)
	if _is_over and _has_mark() and _sample.counts == Sample.Count.CANDLES:
		for candle in range(_without.candles, _trial.candles):
			draw_arc(_candles.position + Candles.flame_of(candle), RING, 0, TAU, 32, TrialGuide.GOLD, 6, true)


func _draw_piece(piece: int, at: Vector2, wide: float, colour := Color.WHITE) -> void:
	@warning_ignore("integer_division")
	var corner := Vector2(piece % BodyView.SHEET_COLUMNS, piece / BodyView.SHEET_COLUMNS) * BodyView.CELL
	draw_texture_rect_region(BodyView.SHEET, Rect2(at - Vector2.ONE * wide / 2, Vector2.ONE * wide), Rect2(corner, Vector2.ONE * BodyView.CELL), colour)


func _write(text: String, at: Vector2, wide: float, colour := BONE) -> void:
	draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, TEXT, 14, DARK)
	draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, TEXT, colour)


func _draw_links() -> void:
	for i in _links.size():
		var at := _draw_ring(i, i < _lit)
		_draw_piece(_links[i], at, PIP * 0.86, Color.WHITE if i < _lit else EMPTY)
		if i >= _without.casts[0].links() and i < _lit:
			draw_arc(at, PIP * 0.42, 0, TAU, 32, TrialGuide.GOLD, 6, true)


## Rings of a chain that are kept for the next one.
func _draw_charge(most: int) -> void:
	var charge := _trial.charge if _is_over else _trial.night.charge
	for i in most:
		var at := _draw_ring(i, i < charge)
		var colour := EMPTY if i >= charge else TrialGuide.GOLD if i >= DescentNight.MOST_CHARGE else BONE
		draw_arc(at, PIP * 0.34, 0, TAU, 32, colour, 14, true)


## The place of this link, joined to the one before it.
func _draw_ring(link: int, is_lit: bool) -> Vector2:
	var at := Vector2(PIP * (link + 0.5), SIZE / 2)
	if link:
		draw_line(at - Vector2(PIP * 0.62, 0), at - Vector2(PIP * 0.38, 0), BONE if is_lit else EMPTY, 12)
	return at


func _draw_dead_heart() -> void:
	var middle := Vector2.ONE * SIZE / 2
	_draw_piece(Body.HEART, middle, SIZE * 1.15, Color(0.75, 0.68, 0.68))
	for way: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
		draw_line(middle - way * SIZE * 0.36, middle + way * SIZE * 0.36, DARK, 15, true)
		draw_line(middle - way * SIZE * 0.36, middle + way * SIZE * 0.36, RED, 8, true)


## An eye that falls, and how many did, with this throw or with the one before.
func _draw_falls() -> void:
	_draw_piece(Magic.BOLT, Vector2(SIZE * 0.4, SIZE * 0.34), SIZE * 0.7)
	draw_line(Vector2(SIZE * 0.4, SIZE * 0.72), Vector2(SIZE * 0.4, SIZE * 0.95), BONE, 8, true)
	draw_polyline(PackedVector2Array([Vector2(SIZE * 0.26, SIZE * 0.84), Vector2(SIZE * 0.4, SIZE), Vector2(SIZE * 0.54, SIZE * 0.84)]), BONE, 8, true)
	var fallen := _sample.last_falls if _sample.last_falls else _trial.casts[0].fallen.size() if _is_over else 0
	_write("×%d" % fallen, Vector2(SIZE * 0.78, SIZE * 0.6), SIZE)


## Only the mark counts them.
func _draw_eaten() -> void:
	if _has_mark():
		var eaten := _trial.night.eaten + (_trial.casts[0].total() if _is_over else 0)
		_draw_piece(Magic.BOLT, Vector2(PIP * 0.4, SIZE / 2), PIP)
		_draw_bar(PIP, eaten, eaten, 60)


func _draw_rage() -> void:
	var has_grown := _is_over and _sample.counts == Sample.Count.RAGE
	var rage := _trial.rage if has_grown else int(_trial.night.rage)
	_draw_bar(0, rage, _without.rage if has_grown else rage, int(DescentNight.RAGE))


func _draw_more_blood() -> void:
	if _is_over and _has_mark():
		_write("+%d" % (_trial.blood - _without.blood), Vector2(0, SIZE * 0.65), SIZE, TrialGuide.GOLD)


## What is above [param usual] is gold, and so is a full one.
func _draw_bar(from: float, value: int, usual: int, full: int) -> void:
	var box := Rect2(from, SIZE * 0.1, BAR, 40)
	draw_rect(box.grow(6), DARK)
	_fill_bar(box, value / float(full), TrialGuide.GOLD)
	if value < full:
		_fill_bar(box, mini(value, usual) / float(full), RED)
	_write("%d / %d" % [mini(value, full), full], Vector2(from, SIZE * 0.92), BAR)


func _fill_bar(box: Rect2, part: float, colour: Color) -> void:
	draw_rect(Rect2(box.position, box.size * Vector2(minf(1, part), 1)), colour)


func _draw_card(picture: Texture2D) -> void:
	draw_rect(Rect2(Vector2.ZERO, CARD), BONE)
	draw_texture_rect(picture, Rect2(Vector2.ZERO, CARD).grow(-7), false)


func _draw_arrow() -> void:
	var y := SIZE / 2
	var colour := TrialGuide.GOLD if _has_mark() else EMPTY
	draw_line(Vector2(0, y), Vector2(ARROW - 10, y), colour, 9, true)
	draw_polyline(PackedVector2Array([Vector2(ARROW - 32, y - 24), Vector2(ARROW - 6, y), Vector2(ARROW - 32, y + 24)]), colour, 9, true)
