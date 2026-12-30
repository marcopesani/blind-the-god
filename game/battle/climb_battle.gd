class_name ClimbBattle
extends Battle
## A night of the climb: a small mass of eyes that hangs from the god's head.

@onready var _mass: Mass = $Stage/Mass
@onready var _guide: ClimbGuide = $Stage/Guide
@onready var _aftermath: Aftermath = $Stage/Aftermath


## Without a night, the scene starts the first one, for tests in the editor.
func _ready() -> void:
	if not night:
		night = Night.new(1, Run.FIRST_CARDS, Dice.new(1))
	cued.connect($Stage/Mass/God.play)
	_aftermath.cued.connect(cued.emit)
	_mass.hang(_climb().board)
	super()


func _process(delta: float) -> void:
	super(delta)
	var is_planning := _can_throw() and (_aiming or night.armed)
	_guide.show_plan(night, _climb().plan(_angle) if is_planning else null, _mass, _held_eye())
	_mass.focus = _focus()


func _climb() -> Night:
	return night


func _can_throw() -> bool:
	return super() and not _aftermath.is_god_moving


func _throw() -> void:
	var shot := _climb().plan(_angle)
	var card := night.armed
	await _fly(shot.points, shot.hue, _mass.places_of(shot.struck.keys()))
	var could_afford := night.deck.hand.filter(night.can_afford)
	var landing := _climb().land(shot)
	night_changed.emit()
	_aftermath.play_out(night, shot, landing, card)
	_settle(card, could_afford)


func _play_end() -> void:
	await _aftermath.play_end(night)


func _refresh() -> void:
	_wire.show_rites(_climb().boons)
	super()


func _is_in_danger() -> bool:
	var board := _climb().board
	return board.eyes.keys().any(func(cell: Vector2i) -> bool: return cell.y + board.drop >= Board.LIMIT - 2)


func _tally() -> String:
	return str(_climb().score)
