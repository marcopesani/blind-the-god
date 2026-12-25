class_name Aftermath
extends Node2D
## Plays out in time what a throw did at once in the rules: the burst, the magic, the hearts, the falls
## and the god's turn. Each step changes the picture and sends its cue at the same moment.

signal cued(cue: Cue)

## Seconds between two eyes of a burst.
const BURST_STEP := 0.045
## Light of a rite that has no colour of its own.
const RITE_GLOW := Color("#ffb040")

## True from the landing until the god has done its move.
var is_god_moving := false

@export var mass: Mass
@export var wire: Wire


func play_out(night: Night, shot: Shot, landing: Night.Landing, card: Card) -> void:
	var end := Stage.at(shot.points[-1])
	var wave := _burst(night, shot, end, card)
	_magic(night, shot, end, wave)
	var reach := wave + 0.2
	_hurt_hearts(shot, reach)
	_drop_loose(night, shot, reach + (0.3 if shot.slain else 0.0))
	if landing.gained:
		_later(reach, _cue.bind(&"score", [end], landing.gained))
		mass.push(end)
	if card and night.power_of(&"needle"):
		_flare(&"needle", Stage.FLASK)
	if landing.turn:
		if night.power_of(&"tallow"):
			_flare(&"tallow", Candles.flame_of(night.candles_full - 1))
		var pause := maxf(reach, wave + 0.7 if shot.struck else 0.0) + (0.5 if shot.fallen else 0.25)
		_play_turn(night, landing.turn, pause)
	elif not shot.free:
		_burn_candles(night, shot)


## The end of a night that is won or lost. Returns when the screen may close.
func play_end(night: Night) -> void:
	if night.outcome == Night.Outcome.TAKEN:
		await _seconds(0.9 if is_god_moving else 0.0)
		_cue(&"taken", [Vector2(Stage.WIDTH / 2, Stage.WIRE)])
		await _seconds(1.6)
		return
	await _seconds(0.7)
	_cue(&"cleared", [mass.position + Vector2(Stage.WIDTH / 2, 0)])
	var rest: Array[Eye] = night.board.eyes.values()
	rest.sort_custom(func(a: Eye, b: Eye) -> bool: return a.cell.y > b.cell.y)
	for i in rest.size():
		_kill(rest[i], &"match", i * minf(0.05, 1.5 / rest.size()), i)
	await _seconds(2.6)


## The matched eyes, from the hit outwards. Returns when the wave is over.
func _burst(night: Night, shot: Shot, end: Vector2, card: Card) -> float:
	if shot.cell == Board.NOWHERE:
		_cue(StringName("land_" + card.name), [end])
	elif shot.groups.is_empty():
		mass.add(night.board.eyes[shot.cell])
		mass.push(end)
		_cue(&"stick", [end])
	else:
		_cue(&"eye_match", [end], 0, Content.eye(shot.hue).colour)
	var matched := shot.matched.duplicate()
	matched.sort_custom(func(a: Eye, b: Eye) -> bool: return _distance(a, end) < _distance(b, end))
	for i in matched.size():
		_kill(matched[i], &"match", (i + 1) * BURST_STEP, i + 1)
	return 0.05 + (matched.size() + 1) * BURST_STEP if shot.groups else 0.05


func _magic(night: Night, shot: Shot, end: Vector2, wave: float) -> void:
	for hue in shot.groups:
		var magic := Magic.NAMES[hue]
		var cells := PackedVector2Array(shot.groups[hue].map(mass.place_at))
		var reached: Array = shot.struck.keys().filter(func(eye: Eye) -> bool: return shot.struck[eye] == magic)
		var targets := mass.places_of(reached + shot.turned if hue == Magic.ROT else reached + shot.slain + shot.wounds.keys())
		var power := night.power_of(magic)
		_later(wave * 0.6, func() -> void:
			_cue(magic, cells, power, Content.eye(hue).glow, targets, Content.magic_title(hue, power))
			if power:
				_flare(magic, cells[0]))
	for eye in shot.struck:
		var far := _distance(eye, end) / Stage.EYE
		var delay := wave + 0.05 + far * 0.07
		match shot.struck[eye]:
			&"void":
				delay = wave + 0.55
				_suck(eye, end, delay)
			&"bolt": delay = wave + 0.12
			&"nail": delay = far * 0.03
			&"swarm": delay = far * 0.01
		_kill(eye, shot.struck[eye], delay, 0)
	for i in shot.turned.size():
		_later(wave + i * 0.05, _change.bind(shot.turned[i], &"turned"))
	for eye in shot.opened:
		if eye not in shot.turned:
			_later(wave, _change.bind(eye, &"opened"))


func _hurt_hearts(shot: Shot, reach: float) -> void:
	for heart in shot.wounds:
		_later(reach, _change.bind(heart, &"heart_hit", shot.wounds[heart]))
	for i in shot.slain.size():
		_later(reach + i * 0.25, func() -> void:
			var at := mass.place_of(shot.slain[i])
			mass.release(shot.slain[i]).queue_free()
			_cue(&"heart_torn", [at])
			_cue(&"blood", [at], Night.HEART_BLOOD, Color.WHITE, [Stage.FLASK]))


func _drop_loose(night: Night, shot: Shot, loose: float) -> void:
	if shot.fallen.is_empty():
		return
	_later(loose, func() -> void: _cue(&"fall", mass.places_of(shot.fallen), shot.fallen.size()))
	for i in shot.fallen.size():
		_later(loose + i * 0.02, _drop.bind(shot.fallen[i], 2 + night.power_of(&"thirst")))
	if night.power_of(&"thirst"):
		_later(loose + 0.5, _flare.bind(&"thirst", Stage.FLASK))


func _burn_candles(night: Night, shot: Shot) -> void:
	if not shot.relit:
		_cue(&"snuff", [Candles.flame_of(night.candles)])
	for i in shot.relit:
		_cue(&"relight", [Candles.flame_of(maxi(0, night.candles - 1 - i))])


func _play_turn(night: Night, turn: Turn, pause: float) -> void:
	is_god_moving = true
	_later(pause, func() -> void:
		mass.lean(night.board)
		var from := Stage.FLASK if turn.move == &"drink" else mass.position + Vector2(Stage.WIDTH / 2, 0)
		_cue(StringName("god_" + turn.move), [from], 1, Color("#ff5a44"), [mass.position + Mass.GOD_EYE], Content.move(turn.move).cry))
	_later(pause + 0.45, func() -> void:
		for eye in turn.eyes:
			if mass.has_view(eye):
				_change(eye, &"sewn")
			else:
				mass.grow(eye)
				_cue(&"grown", [mass.place_of(eye)])
		is_god_moving = false)


func _kill(eye: Eye, by: StringName, delay: float, order: int) -> void:
	_later(delay, func() -> void:
		var at := mass.place_of(eye)
		mass.release(eye).queue_free()
		_cue(StringName("eye_" + by), [at], order, Content.eye(eye.hue).colour)
		if by == &"match":
			_cue(&"blood", [at], 1, Color.WHITE, [Stage.FLASK]))


## The void pulls the eye in before it dies.
func _suck(eye: Eye, into: Vector2, seconds: float) -> void:
	var view := mass.view_of(eye)
	var tween := view.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(view, ^"position", into - mass.position, seconds)
	tween.tween_property(view, ^"scale", Vector2.ONE * 0.15, seconds)


func _drop(eye: Eye, blood: int) -> void:
	var falling := Falling.new()
	falling.position = mass.place_of(eye)
	var view := mass.release(eye)
	view.reparent(falling, false)
	view.position = Vector2.ZERO
	falling.landed.connect(func(at: Vector2) -> void:
		_cue(&"splat", [at], 1, Content.eye(eye.hue).colour)
		_cue(&"blood", [at], blood, Color.WHITE, [Stage.FLASK]))
	add_child(falling)


func _change(eye: Eye, cue_name: StringName, strength := 1) -> void:
	mass.refresh(eye)
	_cue(cue_name, [mass.place_of(eye)], strength)


func _flare(rite: StringName, to: Vector2) -> void:
	wire.flare(rite)
	var hue := Magic.NAMES.find(rite)
	_cue(&"flare", [wire.place_of(rite)], 1, RITE_GLOW if hue < 0 else Content.eye(hue).glow, [to])


func _distance(eye: Eye, from: Vector2) -> float:
	return mass.place_of(eye).distance_to(from)


func _cue(cue_name: StringName, at: PackedVector2Array, strength := 1.0, colour := Color.WHITE,
		targets: PackedVector2Array = [], text := "") -> void:
	var cue := Cue.new(cue_name, at, strength, colour, targets)
	cue.text = text
	cued.emit(cue)


## Bound to this node: nothing is left to happen when the screen closes.
func _later(delay: float, action: Callable) -> void:
	create_tween().tween_callback(action).set_delay(delay)


func _seconds(count: float) -> void:
	if count > 0:
		await create_tween().tween_interval(count).finished
