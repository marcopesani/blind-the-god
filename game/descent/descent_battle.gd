class_name DescentBattle
extends Battle
## A night of the descent: a long body, and chains of magic that burn their way up.

const TAKEN_SECONDS := 1.6
const CLEARED_SECONDS := 2.2

var _peeked: Cast
## The angle of the last look ahead. NAN asks for a new one.
var _peeked_at := NAN

@onready var _body: BodyView = $Stage/Shaft/Body
@onready var _guide: DescentGuide = $Stage/Guide
@onready var _hearts: Dial = %Hearts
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
	_body.show_body(_descent().body)
	super()


func _process(delta: float) -> void:
	super(delta)
	_body.focus = _focus()
	_guide.show_plan(_look_ahead() if can_act() and (_aiming or night.armed) else null, _body, _held_eye())


func can_act() -> bool:
	return super() and not _show.is_playing()


## A touch while a chain burns makes it burn faster.
func _gui_input(event: InputEvent) -> void:
	if not _show.is_playing():
		super(event)
	elif event is InputEventMouseButton and event.pressed:
		_show.hurry()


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
	night_changed.emit()
	await _play_out(blows[0], card)
	if twin:
		await _thrown.fly(twin.points, twin.hue, null)
		await _play_out(blows[1], null)
	_show_gains(blood, candles, blows[0].landing.turn != null)
	_settle(card, could_afford)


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
	await _show.play(cast)
	for hue in blow.landing.grown:
		var cue := Cue.new(&"learned", [Vector2(Stage.WIDTH / 2, Stage.HEIGHT * 0.45)], 1, Content.eye(hue).glow)
		cue.text = "%s %s" % [Content.eye(hue).title, Content.roman(blow.landing.grown[hue] + 1)]
		cued.emit(cue)
	var turn := blow.landing.turn
	var closing := blow.landing.closing
	if closing:
		_show.rain(closing.fallen)
	_body.show_body(blow.body, turn.grown if turn else PackedInt32Array(), closing.rows if closing else PackedInt32Array())
	if turn:
		_show_turn(turn)


func _show_turn(turn: DescentGod.Move) -> void:
	var from := Stage.FLASK if turn.name == &"drink" else Vector2(Stage.WIDTH / 2, 0)
	var cue := Cue.new(StringName("god_" + turn.name), [from], 1, Color("#ff5a44"), [from])
	cue.text = Content.move(turn.name).cry
	cued.emit(cue)


func _show_gains(blood: int, candles: int, has_new_candles: bool) -> void:
	if night.blood > blood:
		cued.emit(Cue.new(&"blood", [Stage.at(Board.CANNON) - Vector2(0, 400)], night.blood - blood, Color.WHITE, [Stage.FLASK]))
	if night.candles < candles:
		cued.emit(Cue.new(&"snuff", [Candles.flame_of(night.candles)]))
	elif not has_new_candles:
		for candle in range(candles, night.candles):
			cued.emit(Cue.new(&"relight", [Candles.flame_of(candle)]))


func _play_end() -> void:
	if night.outcome == Vigil.Outcome.TAKEN:
		cued.emit(Cue.new(&"taken", [Vector2(Stage.WIDTH / 2, Stage.WIRE)]))
		await create_tween().tween_interval(TAKEN_SECONDS).finished
		return
	cued.emit(Cue.new(&"cleared", [Vector2(Stage.WIDTH / 2, 0)]))
	_show.rain(_body.alive())
	await create_tween().tween_interval(CLEARED_SECONDS).finished


func _refresh() -> void:
	_peeked_at = NAN
	_hearts.show_count(_descent().body.hearts().size(), _descent().hearts_at_start)
	super()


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
	return str(_descent().body.hearts().size())
