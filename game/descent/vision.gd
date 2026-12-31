class_name Vision
extends SubViewportContainer
## A window that shows what a mark does: the throw of its [Sample], again and again, as the battle would show it.
## A mark that no throw can show has a scene of its own in game/descent/stills/.

const STILLS := "res://game/descent/stills/%s.tscn"
## Seconds to read the rings before the throw, and to see what is left after it.
const LOOK_SECONDS := 1.5
const REST_SECONDS := 1.7
const DYE_SECONDS := 0.8
const FADE_SECONDS := 0.25
## What hangs in a still starts at this row.
const STILL_DROP := 4

## Set before it enters the tree.
var mark: Mark
## The same throw without the mark and with it. Null when no throw can show it.
var without: Trial
var with: Trial

var _angle := PI / 2

@onready var _stage: Stage = $View/Stage
@onready var _body: BodyView = $View/Stage/Shaft/Body
@onready var _storm: Storm = $View/Stage/Shaft/Storm
@onready var _guide: TrialGuide = $View/Stage/Guide
@onready var _show: ChainShow = $View/Stage/Show
@onready var _claws: Claws = $View/Stage/Claws
@onready var _candles: Candles = $View/Stage/Candles
@onready var _flask: Flask = $View/Stage/Flask
@onready var _thrown: Thrown = $View/Stage/Thrown


func _ready() -> void:
	resized.connect(_fit)
	_fit()
	var sample := Content.mark(mark.name).sample
	if not sample:
		for part: Node2D in [_claws, _candles, _flask]:
			part.hide()
		_stage.add_child(load(STILLS % mark.name).instantiate())
		set_process(false)
		return
	without = Trial.new(mark, false)
	with = Trial.new(mark, true)
	_angle = sample.angle
	_fit()
	_play()


func _process(_delta: float) -> void:
	var focus := _thrown.position if _thrown.is_flying() else Claws.HOME
	_body.focus = focus
	_claws.point(_angle, focus)


## The words for what the mark changes, and the two numbers.
func counted() -> Array:
	var face := Content.mark(mark.name)
	if face.sample:
		return [Sample.COUNTED[face.sample.counts], without.count, with.count]
	return [face.counted, face.before, face.after]


## From the first row of the body down to the altar.
func _fit() -> void:
	var top := (with.night.body.drop if with else STILL_DROP) * Board.ROW_HEIGHT * Stage.EYE - 10
	var size_of_part := Vector2(Stage.WIDTH, Stage.HEIGHT - top)
	_stage.scale = Vector2.ONE * minf(size.x / size_of_part.x, size.y / size_of_part.y)
	_stage.position = Vector2((size.x - Stage.WIDTH * _stage.scale.x) / 2, size.y - Stage.HEIGHT * _stage.scale.y)


## Without shakes and flashes, only the rings tell what would happen.
func _play() -> void:
	_set_up()
	while not Effects.calm:
		await _dye()
		await _wait(LOOK_SECONDS)
		_guide.hide_way()
		var card := with.night.armed
		for cast in with.casts:
			_claws.release()
			if card and cast.points.size() == 1:
				_send_flies(cast)
			await _thrown.fly(cast.points, cast.hue, card)
			await _show.play(cast)
		_candles.light(with.candles, with.night.candles_full)
		_flask.fill(with.blood)
		await _wait(REST_SECONDS)
		await _fade(0.0)
		_set_up()
		await _fade(1.0)


## Everything as it is before the throw.
func _set_up() -> void:
	var night := with.night
	_body.show_body(night.body)
	_candles.light(night.candles, night.candles_full)
	_flask.fill(night.blood, false)
	var card := Content.card(night.armed.name) if night.armed else null
	var eye := card.eye if card and card.eye else Content.eye(night.loaded)
	_claws.hold(night, eye)
	var gold: Array = with.reached.keys().filter(_is_new)
	var pale: Array = with.reached.keys().filter(func(cell: int) -> bool: return cell not in gold)
	_guide.show_trial(with.casts[0].points, null if card else eye, _body.places_of(PackedInt32Array(gold)),
			_body.places_of(PackedInt32Array(pale)))


## Only the mark reaches this cell, or hits this heart harder.
func _is_new(cell: int) -> bool:
	return not without.reached.has(cell) or without.wounds.get(cell, 0) < with.wounds.get(cell, 0)


## A relic that paints eyes does it before the throw.
func _dye() -> void:
	var cells := Content.mark(mark.name).sample.dyed
	if cells.is_empty():
		return
	for cell in cells:
		_body.put(cell, without.night.body.hue[cell])
	await _wait(DYE_SECONDS)
	for cell in cells:
		_body.put(cell, with.night.body.hue[cell])
		_storm.breathe(_body.place_of(cell), with.night.body.hue[cell])


func _send_flies(cast: Cast) -> void:
	var flies := Flies.new()
	flies.position = Claws.HOME
	_guide.add_child(flies)
	flies.play(Cue.new(&"throw_swarm", [Claws.HOME], 1.0, Color.WHITE, _body.places_of(cast.waves[0].killed)), null)


func _fade(to: float) -> void:
	await create_tween().tween_property(_stage, ^"modulate:a", to, FADE_SECONDS).finished


func _wait(seconds: float) -> void:
	await create_tween().tween_interval(seconds).finished
