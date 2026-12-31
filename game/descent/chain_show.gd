class_name ChainShow
extends Node2D
## Plays out in time what a throw did at once in the rules, wave by wave, faster and faster. It follows the magic
## up the body, and at the end everything that hangs loose comes down.

signal cued(cue: Cue)
## Everything loose is on its way down, and the body can move to its new place.
signal fell
signal _ticked

## How many links each tier of the show needs. A tier has the cue with its name.
const TIERS: Array[int] = [1, 3, 6, 10, 16]
const TIER_CUES: Array[StringName] = [&"", &"chain", &"ritual", &"massacre", &"apocalypse"]
const TITLES: Array[String] = ["", "Chain", "Ritual", "Massacre", "Apocalypse"]
const DARK: Array[float] = [0, 0.15, 0.35, 0.5, 0.62]
## From this tier the end is a great one, and from this one the god watches.
const GREAT := 2
const GOD_WATCHES := 3
## Seconds for the first wave. Each wave is a bit shorter than the one before it.
const PACE := 0.33
const HASTE := 0.87
## The same for a chain that does not reach the first tier.
const QUICK_PACE := 0.2
const FASTEST := 0.085
## A chain can have hundreds of waves. This keeps the whole show short.
const MOST_SECONDS := 7.0
## A new tier takes at least this long, so that the light never flashes more than twice in a second.
const TIER_SECONDS := 0.5
## How many times faster it goes after a touch.
const HURRY := 4.0
## The magic is kept this far down the screen.
const EYE_LEVEL := 0.42
const CLIMB := 9.0
## Places where one magic is shown. Fewer in a wild chain, where they would hide each other.
const MOST_BURSTS := 6
const MOST_BURSTS_WHEN_WILD := 3
const MOST_RAIN := 170
## Seconds for each eye of distance from the magic to those that it kills.
const REACH_STEP := 0.026

@export var body: BodyView
@export var storm: Storm
@export var omen: Omen
## Holds the body and the storm. It moves down when the show climbs up.
@export var shaft: Node2D
## Off in a small window: no counting, no darkness, and no way up.
@export var is_grand := true
## How many times faster it goes than in the battle.
@export var haste := 1.0

var _is_playing := false
var _speed := 1.0
var _clock := 0.0
## When the step that is going on ends.
var _due := 0.0
## What happens later, each with its time.
var _plans: Array[Plan] = []
var _climb := 0.0
var _pop := 0.0
var _fade: Tween

@onready var _count: Label = $Count
@onready var _title: Label = $Title


class Plan:
	var time: float
	var action: Callable

	func _init(when: float, what: Callable) -> void:
		time = when
		action = what


func is_playing() -> bool:
	return _is_playing


func hurry() -> void:
	_speed = HURRY


func _process(delta: float) -> void:
	delta *= _speed
	_clock += delta
	shaft.position.y = lerpf(shaft.position.y, _climb, 1 - exp(-delta * CLIMB))
	if absf(shaft.position.y - _climb) < 1:
		shaft.position.y = _climb
	_pop *= exp(-delta * 10)
	_count.scale = Vector2.ONE * (1 + _pop * 0.5)
	storm.move(delta)
	var due := _plans.filter(func(plan: Plan) -> bool: return plan.time <= _clock)
	_plans = _plans.filter(func(plan: Plan) -> bool: return plan.time > _clock)
	for plan: Plan in due:
		plan.action.call()
	_ticked.emit()


## Returns when the last eye has fallen and the player sees the wire again.
func play(cast: Cast) -> void:
	_is_playing = true
	_speed = haste
	_due = _clock
	if cast.cell != Body.NOWHERE:
		body.put(cast.cell, cast.hue)
	for cell in cast.stained:
		body.put(cell, cast.hue)
		storm.breathe(body.place_of(cell), cast.hue)
	var tier := 0
	var links := 0
	var before := PackedInt32Array()
	var pace := QUICK_PACE if _is_quick(cast) else PACE
	var fastest := minf(FASTEST, MOST_SECONDS / cast.waves.size()) if cast.waves else FASTEST
	for wave in cast.waves:
		links += int(not wave.bursts.is_empty())
		var is_higher := is_grand and tier < TIERS.size() - 1 and links >= TIERS[tier + 1]
		if is_higher:
			tier += 1
			_rise(tier)
		_follow(wave)
		if wave.bursts:
			_show_count(links, wave.bursts[0].hue)
			if tier < GREAT:
				_name_magics(wave)
		_play_wave(wave, before, tier, pace)
		if wave.killed:
			before = wave.killed
		await _wait(maxf(pace, TIER_SECONDS) if is_higher else pace)
		pace = maxf(fastest, pace * HASTE)
	await _finish(cast, tier)
	_is_playing = false


func _rise(tier: int) -> void:
	omen.dark = DARK[tier]
	omen.has_sigil = tier >= GREAT
	omen.has_eye = tier >= GOD_WATCHES
	_title.text = TITLES[tier]
	_title.modulate.a = 1
	_title.show()
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_title, ^"scale", Vector2.ONE, 0.18).from(Vector2.ONE * 1.6).set_ease(Tween.EASE_OUT)
	_fade.tween_property(_title, ^"modulate:a", 0.0, 0.4).set_delay(0.8)
	_cue(TIER_CUES[tier], [], tier)


func _follow(wave: Cast.Wave) -> void:
	if wave.bursts.is_empty() or not is_grand:
		return
	var sight := get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
	_climb = maxf(0, sight.position.y + sight.size.y * EYE_LEVEL - body.place_of(wave.bursts[0].cells[0]).y)


func _show_count(links: int, hue: int) -> void:
	_count.visible = is_grand and links > 1
	_count.text = str(links)
	_count.modulate = Content.eye(hue).light.lerp(Color.WHITE, 0.45)
	_pop = 1
	_cue(&"link", [], links)


## In a wilder chain, nobody could read them.
func _name_magics(wave: Cast.Wave) -> void:
	var named: Dictionary[int, bool] = {}
	for one in wave.bursts:
		if not named.has(one.hue):
			named[one.hue] = true
			var cue := Cue.new(&"said", _seen([body.place_of(one.cells[0])]), 1, Content.eye(one.hue).glow)
			cue.text = Content.eye(one.hue).title
			cued.emit(cue)


func _play_wave(wave: Cast.Wave, before: PackedInt32Array, tier: int, pace: float) -> void:
	var dying: Dictionary[int, bool] = {}
	for cell in wave.killed:
		dying[cell] = true
	for one in wave.bursts:
		for cell in one.cells:
			dying[cell] = true
		_set_off(one, wave, before, tier)
	var centre := body.place_of(wave.bursts[0].cells[0]) if wave.bursts else body.place_of(wave.killed[0]) if wave.killed else Vector2.ZERO
	for cell in dying:
		if body.hue_of(cell) != Body.NONE and body.hue_of(cell) != Body.HEART:
			_later(minf(pace * 0.9, body.place_of(cell).distance_to(centre) / Stage.EYE * REACH_STEP), _kill.bind(cell, tier))
	for cell in wave.turned:
		_later(pace * 0.5, _turn.bind(cell))
	for i in wave.hurt.size():
		var heart := wave.hurt[i]
		body.hit(heart, wave.hits[i])
		storm.wound(body.place_of(heart), false)
		_cue(&"heart_struck", _seen([body.place_of(heart)]), wave.hits[i])
	for heart in wave.slain:
		storm.wound(body.place_of(heart), true)
		_cue(&"heart_burst", _seen([body.place_of(heart)]))
	body.clear(wave.slain)


## A magic goes off. A line of light from the wave before shows why.
func _set_off(one: Cast.Burst, wave: Cast.Wave, before: PackedInt32Array, tier: int) -> void:
	var from := body.places_of(one.cells.slice(0, MOST_BURSTS if tier < GOD_WATCHES else MOST_BURSTS_WHEN_WILD))
	if before:
		var nearest := before[0]
		for cell in before:
			if absi(cell - one.cells[0]) < absi(nearest - one.cells[0]):
				nearest = cell
		storm.link(body.place_of(nearest), from[0], one.hue, tier)
	for place in from:
		storm.burst(place, one.hue, tier)
	match one.hue:
		Magic.BOLT:
			for i in range(0, mini(wave.killed.size(), 40), 2):
				storm.bolt(from[0], body.place_of(wave.killed[i]))
		Magic.VOID: storm.rift(from[0].y)
	_cue(StringName("chain_" + Magic.NAMES[one.hue]), [], 1)


func _kill(cell: int, tier: int) -> void:
	var hue := body.hue_of(cell)
	if hue == Body.NONE:
		return
	body.clear([cell])
	storm.gore(body.place_of(cell), hue, tier)


func _turn(cell: int) -> void:
	if body.hue_of(cell) != Body.NONE:
		body.put(cell, Magic.ROT)
		storm.breathe(body.place_of(cell), Magic.ROT)


## A moment of silence, and then everything that hangs loose falls.
func _finish(cast: Cast, tier: int) -> void:
	if tier >= GREAT:
		_cue(&"collapse", [Vector2(Stage.WIDTH, Stage.HEIGHT) / 2])
		for i in 10:
			_later(i * 0.03, func() -> void:
				storm.ring(Vector2(Stage.WIDTH / 2, randf() * Stage.WIRE - shaft.position.y), i % Magic.NAMES.size(), 600, 0.6))
		await _wait(0.06)
	_climb = 0
	rain(cast.fallen + cast.slain)
	if is_grand:
		omen.rest()
	if is_grand and cast.links() > 1:
		_count.hide()
		_title.hide()
		_cue(&"total", [Vector2(Stage.WIDTH / 2, Stage.HEIGHT * 0.25)], cast.total())
	fell.emit()
	await _wait(maxf(_silence(cast, tier), body.settle_seconds))
	while shaft.position.y > Stage.EYE * 0.3:
		await _ticked


## Seconds to see the end.
func _silence(cast: Cast, tier: int) -> float:
	if tier >= GREAT:
		return 0.9
	if _is_quick(cast):
		return 0.0 if cast.is_stuck() else 0.1
	return 0.5 if cast.fallen else 0.2


func _is_quick(cast: Cast) -> bool:
	return is_grand and cast.links() < TIERS[1]


## These come down, the lowest first. Of those far above the screen only some are shown.
func rain(cells: PackedInt32Array) -> void:
	var loose := Array(cells).filter(func(cell: int) -> bool: return body.hue_of(cell) != Body.NONE)
	loose.sort()
	loose.reverse()
	if loose:
		_cue(&"fall", [])
	for i in mini(loose.size(), MOST_RAIN):
		var at := body.place_of(loose[i])
		_later(i * 0.004, storm.fall.bind(at, body.hue_of(loose[i])))
	body.clear(PackedInt32Array(loose))


func _later(delay: float, action: Callable) -> void:
	_plans.append(Plan.new(_clock + delay, action))


## The steps add up, so that many short ones fit in one frame.
func _wait(seconds: float) -> void:
	_due += seconds
	while _clock < _due:
		await _ticked


## To the units of the stage, without the way that the show has climbed.
func _seen(places: PackedVector2Array) -> PackedVector2Array:
	return shaft.transform * places


func _cue(cue_name: StringName, at: PackedVector2Array, strength := 1.0) -> void:
	cued.emit(Cue.new(cue_name, at, strength))
