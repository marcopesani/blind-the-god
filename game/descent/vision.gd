class_name Vision
extends SubViewportContainer
## A close view of what a mark does: the throw of its [Sample] without the mark, then the same throw with it, again and
## again. The view is just large enough for the eyes of the sample, and gold rings mark what only the mark reaches.
## A mark that no throw can show has a [Still] in game/descent/stills/.

## Everything is as it is before the throw.
signal waiting
## The result of the throw is there.
signal shown

const STILLS := "res://game/descent/stills/%s.tscn"
## Seconds to see what is there before the throw, and what is left after it.
const LOOK_SECONDS := 1.1
const REST_SECONDS := 1.9
const DYE_SECONDS := 0.7
const FADE_SECONDS := 0.25
## How many times larger than on the stage an eye can be.
const CLOSEST := 1.9
## Free space around the outer eyes, in eyes: at the sides, above and below.
const SIDE := 0.7
const ABOVE := 0.65
const BELOW := 0.85
## In a lower window than this, the ledger is smaller too.
const FULL_HEIGHT := 740.0
const BONE := Color("#b9a98c")

## Set before it enters the tree.
var mark: Mark
## The same throw without the mark and with it. Null when no throw can show it.
var without: Trial
var with: Trial

var _still: Still
## What the window shows of the stage.
var _part: Rect2

@onready var _stage: Stage = $View/Stage
@onready var _body: BodyView = $View/Stage/Shaft/Body
@onready var _storm: Storm = $View/Stage/Shaft/Storm
@onready var _guide: TrialGuide = $View/Stage/Guide
@onready var _show: ChainShow = $View/Stage/Show
@onready var _thrown: Thrown = $View/Stage/Thrown
@onready var _ledger: Ledger = $View/Ledger
@onready var _phase: Label = $View/Phase


func _ready() -> void:
	$View/Stage/Shaft/Body/God.hide()
	resized.connect(_fit)
	var sample := Content.mark(mark.name).sample
	if sample:
		without = Trial.new(mark, false)
		with = Trial.new(mark, true)
		_part = _part_of(without).merge(_part_of(with))
		_ledger.set_up(sample, without, with)
		_show.cued.connect(_count_link)
	else:
		_ledger.hide()
		_still = load(STILLS % mark.name).instantiate()
		_stage.add_child(_still)
		_part = _still.frame()
	_fit()
	_play()


func _process(_delta: float) -> void:
	_body.focus = _thrown.position if _thrown.is_flying() else Vector2(_part.get_center().x, _part.end.y)


## The words for what the mark changes, and the two numbers.
func counted() -> Array:
	var face := Content.mark(mark.name)
	if face.sample:
		return [Sample.COUNTED[face.sample.counts], without.count, with.count]
	return [face.counted, face.before, face.after]


## All eyes of the sample, and the end of the way of each throw.
func _part_of(trial: Trial) -> Rect2:
	var start := trial.night.body
	var places := PackedVector2Array()
	for cell in start.hue.size():
		if not start.is_empty(cell):
			places.append(start.centre(cell))
	if not trial.night.armed:
		for cast in trial.casts:
			places.append_array(cast.points.slice(1))
	var part := Rect2(places[0], Vector2.ZERO)
	for place in places:
		part = part.expand(place)
	part = part.grow_individual(SIDE, ABOVE, SIDE, BELOW)
	return Rect2(Stage.at(part.position), Stage.at(part.size))


## The words above, the ledger below, and the eyes as large as they can be between them.
func _fit() -> void:
	var tall := _ledger.height() if with else 0.0
	var small := minf(minf(1, size.y / FULL_HEIGHT), size.x * 0.94 / maxf(1, _ledger.width()))
	_ledger.scale = Vector2.ONE * small
	_ledger.position = Vector2((size.x - _ledger.width() * small) / 2, size.y - (Ledger.SIZE + 14) * small)
	var room := Rect2(0, _phase.offset_bottom, size.x, size.y - _phase.offset_bottom - (tall + 24 if tall else 0.0) * small)
	_stage.scale = Vector2.ONE * minf(minf(room.size.x / _part.size.x, room.size.y / _part.size.y), CLOSEST if with else INF)
	_stage.position = room.get_center() - _part.get_center() * _stage.scale


func _play() -> void:
	while true:
		for has_mark: bool in [false, true]:
			_phase.text = "With " + Content.mark(mark.name).title if has_mark else "Without it"
			_phase.modulate = TrialGuide.GOLD if has_mark else BONE
			if with:
				_set_up(with if has_mark else without)
			else:
				_still.show_with(has_mark)
			await _fade(1.0)
			waiting.emit()
			if with:
				await _throw(with if has_mark else without)
			shown.emit()
			await _wait(REST_SECONDS)
			await _fade(0.0)


## Everything as it is before the throw.
func _set_up(trial: Trial) -> void:
	_guide.has_mark = trial == with
	_guide.hits = {}
	_guide.gold = []
	_guide.echo = trial.casts[1].points if trial.casts.size() > 1 else PackedVector2Array()
	_guide.show_throw(trial.casts[0], _eye_of(trial.night))
	if Content.mark(mark.name).sample.counts == Sample.Count.LINKS:
		_guide.show_depth(trial.casts[0], trial.night.body)
	_body.show_body(trial.night.body)
	if trial == with:
		var body := trial.night.body
		_guide.gold = _body.places_of(PackedInt32Array(range(body.hook.size()).filter(func(cell: int) -> bool: return body.hook[cell])))
	_ledger.show_before(trial)


## Without shakes and flashes, only its result comes.
func _throw(trial: Trial) -> void:
	if trial == with:
		await _dye()
	await _wait(LOOK_SECONDS)
	_guide.hide_way()
	if Effects.calm:
		_body.show_body(trial.left[-1])
	else:
		for cast in trial.casts:
			await _fly(cast, trial.night.armed)
	_ledger.show_after(trial)
	if Content.mark(mark.name).sample.counts == Sample.Count.WOUNDS:
		for heart in trial.wounds:
			_guide.hits[_body.place_of(heart)] = trial.wounds[heart]
	_guide.gold = _body.places_of(PackedInt32Array(with.reached.keys().filter(_is_new))) if trial == with else PackedVector2Array()


func _fly(cast: Cast, card: Card) -> void:
	if card and cast.points.size() == 1:
		_send_flies(cast)
	await _thrown.fly(cast.points, cast.hue, card)
	await _show.play(cast)


## Only the mark reaches this cell, or hits this heart harder.
func _is_new(cell: int) -> bool:
	return not without.reached.has(cell) or without.wounds.get(cell, 0) < with.wounds.get(cell, 0)


## A relic that paints eyes does it before the throw.
func _dye() -> void:
	var cells := Content.mark(mark.name).sample.cells_of(Sample.PAINTED)
	if cells.is_empty():
		return
	for cell in cells:
		_body.put(cell, without.night.body.hue[cell])
	_guide.gold = _body.places_of(cells)
	await _wait(DYE_SECONDS)
	for cell in cells:
		_body.put(cell, with.night.body.hue[cell])
		if not Effects.calm:
			_storm.breathe(_body.place_of(cell), with.night.body.hue[cell])
	await _wait(DYE_SECONDS)
	_guide.gold = []


func _send_flies(cast: Cast) -> void:
	var flies := Flies.new()
	flies.position = Claws.HOME
	_guide.add_child(flies)
	flies.play(Cue.new(&"throw_swarm", [Claws.HOME], 1.0, Color.WHITE, _body.places_of(cast.waves[0].killed)), null)


func _count_link(cue: Cue) -> void:
	if cue.name == &"link":
		_ledger.light_link(int(cue.strength))


func _eye_of(night: DescentNight) -> EyeFace:
	return null if night.armed else Content.eye(night.loaded)


func _fade(to: float) -> void:
	await create_tween().tween_property(_stage, ^"modulate:a", to, FADE_SECONDS).finished


func _wait(seconds: float) -> void:
	await create_tween().tween_interval(seconds).finished
