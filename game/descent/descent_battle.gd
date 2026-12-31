class_name DescentBattle
extends Battle
## A night of the descent: a long body, and chains of magic that burn their way up.

## The body on the screen is the one of the rules again.
signal _shown

const TAKEN_SECONDS := 1.6
const CLEARED_SECONDS := 2.2
## A shorter touch while a chain burns only makes it burn faster. A longer one aims.
const TAP_SECONDS := 0.2
## Nights in which the player learns why the body comes down.
const LESSONS := 3
## Over the middle of the body.
const WORDS := Vector2(Stage.WIDTH / 2, Stage.HEIGHT * 0.36)

var _peeked: Cast
## The angle of the last look ahead. NAN asks for a new one.
var _peeked_at := NAN
## From the landing until all that the throw did has been shown.
var _is_showing := false
## The angle of a throw that leaves when the show is over, or NAN.
var _waiting := NAN
## Seconds that the finger has aimed, and if it made the show faster.
var _aimed := 0.0
var _has_hurried := false

@onready var _body: BodyView = $Stage/Shaft/Body
@onready var _guide: DescentGuide = $Stage/Guide
@onready var _hearts: Dial = %Hearts
@onready var _rage: Rage = %Rage
@onready var _show: ChainShow = $Stage/Show


## One throw, and the body right after it.
class Blow:
	var cast: Cast
	var landing: DescentNight.Landing
	var body: Body


## Without a night, the scene starts the first one, for tests in the editor.
func _ready() -> void:
	if not night:
		var descent := Descent.new()
		descent.start_night()
		night = descent.night
	cued.connect($Stage/Shaft/Body/God.play)
	_show.cued.connect(cued.emit)
	_rage.pressed.connect(func() -> void: _say(_rage.explain()))
	_body.show_body(_descent().body)
	super()


func _process(delta: float) -> void:
	super(delta)
	_body.focus = _focus()
	if _aiming:
		_waiting = NAN      # the player aims again
	var is_waiting := is_finite(_waiting)
	var held := _held_eye()
	_claws.wear(held)
	_guide.show_plan(_look_ahead() if can_act() and (_aiming or is_waiting or night.armed) else null, _body, held, not _is_showing)
	_aimed = _aimed + delta if _aiming else 0.0
	_has_hurried = _aiming and (_has_hurried or _show.is_playing())
	if (_aiming or is_waiting) and _show.is_playing():
		_show.hurry()
	if is_waiting and _can_throw():
		var angle := _waiting
		_waiting = NAN
		throw_at(angle)


## While the last throw is still shown, this one waits for its end.
func throw_at(angle: float) -> void:
	if _has_hurried and _aimed < TAP_SECONDS and not night.armed:
		return
	if _is_showing:
		_waiting = angle
	else:
		super(angle)


func _can_throw() -> bool:
	return super() and not _is_showing


func _stop_aiming() -> void:
	super()
	_waiting = NAN


func _disarm() -> void:
	super()
	_waiting = NAN


func _descent() -> DescentNight:
	return night


func _look_ahead() -> Cast:
	if _angle != _peeked_at:
		_peeked_at = _angle
		_peeked = _descent().peek(_angle)
	return _peeked


## The rules finish the throw, and a second one from a relic, before the show starts. So nothing is lost if the
## game closes while the chain burns.
func _throw() -> void:
	var card := night.armed
	var blood := night.blood
	var candles := night.candles
	var could_afford := night.deck.hand.filter(night.can_afford)
	var cast := _descent().plan(_angle)
	await _fly(cast.points, cast.hue, _body.places_of(cast.waves[0].killed) if card and cast.waves else PackedVector2Array())
	var blows: Array[Blow] = [_land(cast)]
	var twin := _descent().plan_twin(cast, _angle)
	if twin:
		blows.append(_land(twin))
	_is_showing = true
	night_changed.emit()
	_show_gains(blood, candles, blows[0].landing.turn != null)
	_settle(card, could_afford)
	await _play_out(blows[0], card)
	if twin:
		await _thrown.fly(twin.points, twin.hue, null)
		await _play_out(blows[1], null)
	_is_showing = false
	_show_hearts()
	_shown.emit()


func _land(cast: Cast) -> Blow:
	var blow := Blow.new()
	blow.cast = cast
	blow.landing = _descent().land(cast)
	blow.body = _descent().body.copy()
	return blow


func _play_out(blow: Blow, card: Card) -> void:
	var cast := blow.cast
	if cast.cell == Body.NOWHERE:
		if card:
			cued.emit(Cue.new(StringName("land_" + card.name), [Stage.at(cast.points[-1])]))
	elif cast.is_stuck():
		cued.emit(Cue.new(&"stick", [Stage.at(cast.points[-1])]))
	_show.fell.connect(_show_body.bind(blow), CONNECT_ONE_SHOT)
	await _show.play(cast)
	for hue in blow.landing.grown:
		var cue := Cue.new(&"learned", [Vector2(Stage.WIDTH / 2, Stage.HEIGHT * 0.45)], 1, Content.eye(hue).glow)
		cue.text = "%s %s" % [Content.eye(hue).title, Content.roman(blow.landing.grown[hue] + 1)]
		cued.emit(cue)


## The rows move to where the rules have them, and the player learns why.
func _show_body(blow: Blow) -> void:
	var turn := blow.landing.turn
	var closing := blow.landing.closing
	if closing:
		_show.rain(closing.fallen)
	_body.show_body(blow.body, turn.grown if turn else PackedInt32Array(), closing.rows if closing else PackedInt32Array())
	if blow.cast.has_collapsed:
		_call_out("The body falls apart")
		_say("So little was left that all of it came down.")
	elif closing and closing.has_moved():
		_call_out("The wound closes")
	elif not turn and _body.settle_seconds and night.number <= LESSONS and not _hint.text:
		_say("The lowest eyes are gone, so the body comes down.")
	if turn:
		_show_turn(turn)


func _call_out(words: String) -> void:
	var cue := Cue.new(&"said", [WORDS], 1, Guide.HEART)
	cue.text = words
	cued.emit(cue)


func _show_turn(turn: DescentGod.Move) -> void:
	var from := Stage.FLASK if turn.name == &"drink" else Vector2(Stage.WIDTH / 2, 0)
	var cue := Cue.new(StringName("god_" + turn.name), [from], 1, Color("#ff5a44"), [from])
	cue.text = Content.move(turn.name).cry
	cued.emit(cue)
	var changes: Dictionary[StringName, PackedVector2Array] = { &"sewn": _body.goals_of(turn.sewn), &"grown": _body.goals_of(turn.grown) }
	create_tween().tween_callback(func() -> void:
		for change in changes:
			for place in changes[change]:
				if place.y > -Stage.EYE:
					cued.emit(Cue.new(change, [place]))).set_delay(BodyView.SETTLE_SECONDS)


func _show_gains(blood: int, candles: int, has_new_candles: bool) -> void:
	if night.blood > blood:
		cued.emit(Cue.new(&"blood", [Stage.at(Board.CANNON) - Vector2(0, 400)], night.blood - blood, Color.WHITE, [Stage.FLASK]))
	if night.candles < candles:
		cued.emit(Cue.new(&"snuff", [Candles.flame_of(night.candles)]))
	elif not has_new_candles:
		for candle in range(candles, night.candles):
			cued.emit(Cue.new(&"relight", [Candles.flame_of(candle)]))


func _play_end() -> void:
	await _shown
	if night.outcome == Vigil.Outcome.TAKEN:
		cued.emit(Cue.new(&"taken", [Vector2(Stage.WIDTH / 2, Stage.WIRE)]))
		await create_tween().tween_interval(TAKEN_SECONDS).finished
		return
	cued.emit(Cue.new(&"cleared", [Vector2(Stage.WIDTH / 2, 0)]))
	_show.rain(_body.alive())
	await create_tween().tween_interval(CLEARED_SECONDS).finished


func _refresh() -> void:
	_peeked_at = NAN
	_claws.is_golden = _descent().is_golden() and not night.armed
	_rage.show_night(_descent())
	super()
	_show_hearts()


## Counts what the player sees, not what the rules already know.
func _show_hearts() -> void:
	_hearts.show_count(_body.hearts(), _descent().hearts_at_start)
	_hud.show_night(night, _tally())


## A golden eye takes the colour that it will have where the player aims.
func _held_eye() -> EyeFace:
	if _aiming and can_act() and not night.armed and _descent().is_golden():
		return Content.eye(_look_ahead().hue)
	return super()


func _is_in_danger() -> bool:
	return _descent().body.lowest_row() + _descent().body.drop >= Board.LIMIT - 2


func coach() -> String:
	if _descent().is_raging():
		return "Rage! This chain is longer and lights more easily."
	if _descent().is_golden():
		return "This eye matches every colour."
	var lesson := super()
	if lesson:
		return lesson
	if night.number == 1 and _throws < 7:
		return "Eyes killed by magic light the magic of their own colour."
	return ""


func _tally() -> String:
	return str(_body.hearts())
