class_name Battle
extends Screen
## One night against the god: turns touches into moves of a [Vigil], and lets the parts of the stage show them.
## What hangs from the roof, and what a throw does to it, is up to the class that extends this one.

## The rules changed something, so there is something new to save.
signal night_changed

## Height that the header needs.
const TOP_BAR := 186.0
## A touch that moves less than this is a tap.
const TAP := 40.0

## Set before the screen opens.
var night: Vigil

var _angle := PI / 2
var _aiming := false
var _pressed_at := Vector2.INF
## The last place that the finger aimed at, on the stage.
var _finger := Vector2.ZERO
var _throws := 0
var _cards_used := 0

@onready var _safe_area: SafeArea = $SafeArea
@onready var _stage: Stage = $Stage
@onready var _wire: Wire = $Stage/Wire
@onready var _claws: Claws = $Stage/Claws
@onready var _candles: Candles = $Stage/Candles
@onready var _flask: Flask = $Stage/Flask
@onready var _thrown: Thrown = $Stage/Thrown
@onready var _dragged: Medal = $Stage/Dragged
@onready var _hud: Hud = $SafeArea/Hud
@onready var _hand: Hand = $SafeArea/Hand
@onready var _pause: Pause = $Pause
@onready var _hint: Label = $Hint


func _ready() -> void:
	cued.connect($Stage/Effects.play)
	$Room.texture = Content.place(night.number).picture
	_safe_area.sort_children.connect(_fit)
	_flask.fill(night.blood, false)
	_refresh()
	_say(coach())
	cued.emit(Cue.new(&"night"))


func _process(_delta: float) -> void:
	_claws.point(_angle, _focus())
	_hand.is_quiet = _aiming and not night.armed


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_stop_aiming()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and night.outcome == Vigil.Outcome.NONE:
		_open_pause()


#region What the player can do

func can_act() -> bool:
	return night.outcome == Vigil.Outcome.NONE and not _thrown.is_flying()


## Throws what is in the claws. Nothing happens while something flies or while the god moves.
func throw_at(angle: float) -> void:
	if not _can_throw():
		return
	_angle = clampf(angle, Vigil.AIM_MARGIN, PI - Vigil.AIM_MARGIN)
	_throws += 1
	_say("")
	_throw()


func swap() -> void:
	if not can_act():
		return
	if night.armed:
		return _disarm()
	night.swap_eyes()
	night_changed.emit()
	_say("")
	cued.emit(Cue.new(&"swap", [Stage.at(Board.CANNON)]))
	_refresh()


## Plays a card that works at once, or puts an aimed one in the claws. The second time takes it back.
func use(card: Card) -> void:
	if card.kind != Card.SHOT:
		_play(card)
	elif night.armed == card:
		_disarm()
	else:
		_arm(card)


func burn(card: Card) -> void:
	if not can_act():
		return
	night.burn(card)
	night_changed.emit()
	cued.emit(Cue.new(&"burn", [Stage.FLASK], Vigil.BURN_BLOOD))
	_refresh()
	_say(coach())

#endregion
#region Rules and pictures

func _can_throw() -> bool:
	return can_act()


## Throws what is in the claws at [member _angle], and shows all that follows.
func _throw() -> void:
	pass


## Returns when what was thrown gets to the end of its way. [param targets] is what an aimed card will hit.
func _fly(points: PackedVector2Array, hue: int, targets: PackedVector2Array = []) -> void:
	var card := night.armed
	cued.emit(Cue.new(StringName("throw_" + card.name) if card else &"throw", [Stage.at(Board.CANNON)], 1.0, Color.WHITE, targets))
	_claws.release()
	await _thrown.fly(points, hue, card)


## Shows what the player has after a throw. [param could_afford] are the cards that were ready before it.
func _settle(card: Card, could_afford: Array[Card]) -> void:
	if card:
		_cards_used += 1
	if night.deck.hand.any(func(held: Card) -> bool: return night.can_afford(held) and held not in could_afford):
		cued.emit(Cue.new(&"ready"))
	_refresh()
	_say(coach())
	if night.outcome != Vigil.Outcome.NONE:
		_end()


func _end() -> void:
	_stop_aiming()
	_say("")
	_hand.is_away = true
	await _play_end()
	finished.emit(null)


## The end of a night that is won or lost. Returns when the screen may close.
func _play_end() -> void:
	pass


func _arm(card: Card) -> void:
	if not can_act():
		return
	if not night.can_afford(card):
		return _say(_lack(card))
	night.arm(card)
	_say(Content.card(card.name).details)
	cued.emit(Cue.new(&"arm", [Stage.at(Board.CANNON)]))
	_refresh()


func _disarm() -> void:
	if not can_act():      # it flies already, and is paid for when it lands
		return
	night.armed = null
	_refresh()
	_say(coach())


func _play(card: Card) -> void:
	if not can_act():
		return
	if not night.can_afford(card):
		return _say(_lack(card))
	var candles_before := night.candles
	night.play(card)
	night_changed.emit()
	_cards_used += 1
	_refresh()
	var played := Cue.new(StringName("play_" + card.name), [Stage.at(Board.CANNON - Vector2(0, 3))], 1.0, Color("#ffd98a"))
	if card.kind == Card.RITE:
		played = Cue.new(&"rite", [_wire.place_of(card.name)], 1.0, played.colour)
	played.text = Content.card(card.name).title
	cued.emit(played)
	for candle in range(candles_before, night.candles):
		cued.emit(Cue.new(&"relight", [Candles.flame_of(candle)]))
	_say(coach())


## Shows the state of the night on everything that does not move by itself.
func _refresh() -> void:
	_claws.hold(night, _held_eye())
	_candles.light(night.candles, night.candles_full)
	$Room.light = float(night.candles) / night.candles_full
	_flask.fill(night.blood)
	_wire.is_in_danger = _is_in_danger()
	_hud.show_night(night, _tally())
	_hand.show_cards(night)
	_hand.is_teaching = _should_teach_cards()
	mood_changed.emit(&"danger" if _is_in_danger() else &"battle")


## How the eye in the claws looks. An aimed card can change it.
func _held_eye() -> EyeFace:
	var card := Content.card(night.armed.name) if night.armed else null
	return card.eye if card and card.eye else Content.eye(night.loaded)


## Something hangs right over the wire.
func _is_in_danger() -> bool:
	return false


## What the player counts in this night, in large letters.
func _tally() -> String:
	return ""


func _fit() -> void:
	var room := Rect2(_safe_area.get_child(0).get_rect())
	_hand.fit(room.size)
	room = room.grow_side(SIDE_TOP, -TOP_BAR).grow_side(SIDE_BOTTOM, -_hand.get_resting_height())
	_stage.fit(room)
	_hint.position.y = _stage.to_canvas(Vector2(0, Stage.WIRE - 45)).y - _hint.size.y


## What the eyes look at.
func _focus() -> Vector2:
	if _thrown.is_flying():
		return _thrown.position
	return _finger if _aiming else Stage.at(Board.CANNON)

#endregion
#region Words

func _say(text: String) -> void:
	_hint.text = text


func _lack(card: Card) -> String:
	return "%s: %d more blood needed." % [Content.card(card.name).title, night.price(card) - night.blood]


## A new player has not used a card yet, and can.
func _should_teach_cards() -> bool:
	return night.number == 1 and _throws > 0 and _cards_used == 0 and night.deck.hand.any(night.can_afford)


## The one thing that a new player should learn next.
func coach() -> String:
	if night.number == 1 and _throws == 0:
		return "Drag to aim. Let go to throw."
	if _should_teach_cards():
		return "Drag a glowing card up to play it."
	if night.number == 1 and _throws < 4:
		return "Tap the small eye to swap."
	if night.number == 2 and _throws == 1:
		return "Drag a card onto the flask to burn it for blood."
	if night.candles == 1:
		return _warning()
	return ""


## What the god will do, and when.
func _warning() -> String:
	var when := "After this throw" if night.candles == 1 else "After %d throws" % night.candles
	return "%s %s." % [when, Content.move(night.next_move()).warning]

#endregion
#region Pause

func _open_pause() -> void:
	_stop_aiming()
	_pause.open()


## The player leaves. The night has no outcome, so it can go on later.
func _on_pause_left() -> void:
	finished.emit(null)


func _on_threat_pressed() -> void:
	_say(_warning())


func _on_pause_settings_wanted() -> void:
	settings_wanted.emit()

#endregion
#region Touch

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.canceled:
			_stop_aiming()
		elif event.pressed:
			_pressed_at = event.position
			_aim(event.position)
		elif _pressed_at.is_finite():
			_release(event.position)
	elif event is InputEventMouseMotion and _pressed_at.is_finite():
		_aim(event.position)


## Aims at this point of the screen, or stops when it is below the wire.
func _aim(at: Vector2) -> void:
	_finger = _stage.from_canvas(at)
	_aiming = _finger.y < Stage.WIRE
	if _aiming:
		var way := _finger - Stage.at(Board.CANNON)
		_angle = clampf(atan2(-way.y, way.x), Vigil.AIM_MARGIN, PI - Vigil.AIM_MARGIN)


func _release(at: Vector2) -> void:
	var is_tap := at.distance_to(_pressed_at) < TAP
	var was_aiming := _aiming
	var point := _stage.from_canvas(at)
	_stop_aiming()
	var rite := _wire.rite_at(point) if is_tap else &""
	if rite:
		_say("%s: %s" % [Content.card(rite).title, Content.card(rite).details])
	elif was_aiming:
		throw_at(_angle)
	elif is_tap and Claws.SWAP_AREA.has_point(point):
		swap()


func _stop_aiming() -> void:
	_aiming = false
	_pressed_at = Vector2.INF


func _on_hand_picked(card: Card) -> void:
	cued.emit(Cue.new(&"pick"))
	_say("Pull it up over the wire." if night.can_afford(card) else _lack(card))


## A card follows the finger: over the board it is played or aimed, over the flask it burns.
func _on_hand_dragged(card: Card, at: Vector2) -> void:
	var point := _stage.from_canvas(at)
	var can_play := can_act() and night.can_afford(card)
	var is_burning := can_act() and _flask.is_under(point)
	var is_playing := can_play and not is_burning and point.y < Stage.WIRE
	if is_playing and card.kind == Card.SHOT:
		if night.armed != card:
			_arm(card)
		_aim(at)
	else:
		_aiming = false
		if night.armed == card:
			_disarm()
		if is_burning:
			_say("Let go to burn it for %d blood." % Vigil.BURN_BLOOD)
		elif is_playing:
			_say("Let go. " + Content.card(card.name).details)
		else:
			_say("Pull it up over the wire." if night.can_afford(card) else _lack(card))
	_hand.is_card_out = is_burning or is_playing
	_dragged.visible = _hand.is_card_out and night.armed != card
	if _dragged.visible:
		_claws.call_magic(is_playing)
	_dragged.picture = Content.card(card.name).picture
	_dragged.position = point - Vector2(0, 70)
	_dragged.scale = Vector2.ONE * (1.4 if is_burning else 2.1)


func _on_hand_dropped(card: Card, at: Vector2) -> void:
	var point := _stage.from_canvas(at)
	var was_aiming := _aiming
	_aiming = false
	_put_down()
	if was_aiming:
		throw_at(_angle)
	elif _flask.is_under(point):
		burn(card)
	elif point.y < Stage.WIRE and card.kind != Card.SHOT:
		_play(card)
	else:
		_say(coach())


func _on_hand_cancelled() -> void:
	_aiming = false
	_put_down()
	if night.armed:
		_disarm()


func _put_down() -> void:
	_dragged.hide()
	_claws.call_magic(night.armed != null)

#endregion
