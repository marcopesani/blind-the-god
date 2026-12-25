class_name Main
extends Control
## The order of the screens, and nothing else.

const TITLE := preload("res://game/title/title.tscn")
const BATTLE := preload("res://game/battle/battle.tscn")

var _screen: Screen

@onready var _audio: Audio = $Audio
@onready var _lids: Lids = $Lids


func _ready() -> void:
	await _open(TITLE.instantiate())
	var run := Run.new()
	var chance := Dice.new(randi())
	while true:
		await _play_night(run, chance)


## A lost night is played again. The deck and the reward screens go before and after the battle.
func _play_night(run: Run, chance: Dice) -> void:
	var battle: Battle = BATTLE.instantiate()
	battle.night = run.start_night(run.cards.slice(-Run.DECK), chance)
	await _open(battle)
	if battle.night.outcome == Night.Outcome.CLEARED:
		run.climb(battle.night, run.offer(chance)[0])


## Closes the eye, changes the screen behind it, and waits for what the player chooses there.
func _open(screen: Screen) -> Variant:
	await _lids.shut()
	if _screen:
		_screen.queue_free()
	_screen = screen
	screen.cued.connect(_audio.play)
	screen.mood_changed.connect(_audio.set_mood)
	add_child(screen)
	move_child(screen, 0)
	_lids.open()
	return await screen.finished
