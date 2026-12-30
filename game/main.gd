class_name Main
extends Control
## The order of the screens, and when the game is saved. Nothing else.

const TITLE := preload("res://game/title/title.tscn")
const DECK := preload("res://game/deck/deck_screen.tscn")
const REWARD := preload("res://game/reward/reward.tscn")
const SETTINGS := preload("res://game/settings/settings_panel.tscn")
const BATTLE := preload("res://game/battle/battle.tscn")
const TAKEN := preload("res://game/taken/taken.tscn")
const CHOICE := preload("res://game/descent/choice.tscn")
const THRESHOLD := preload("res://game/descent/threshold.tscn")
const DESCENT_BATTLE := preload("res://game/descent/descent_battle.tscn")

## Where the progress is kept. The climb and the descent know nothing of each other.
var save_file := SaveFile.new("user://progress.save")
var descent_file := SaveFile.new("user://descent.save")
var settings_file := SaveFile.new("user://settings.save")

var _settings: Settings
var _progress: Progress
var _descent: Descent
var _screen: Screen

@onready var _audio: Audio = $Audio
@onready var _lids: Lids = $Lids


func _ready() -> void:
	_settings = Settings.new(settings_file)
	_progress = Progress.from_data(save_file.read())
	_descent = Descent.from_data(descent_file.read())
	while true:
		var title: Title = TITLE.instantiate()
		title.progress = _progress
		title.descent = _descent
		match await _open(title):
			Title.DESCEND:
				await _descend()
				continue
			Title.START_AGAIN: _progress.start_again()
		await _climb()


## A phone can close the game at any time after it is out of sight.
func _notification(what: int) -> void:
	if _descent and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_WM_CLOSE_REQUEST]:
		_save()
	# A battle opens its pause menu, and the settings close themselves.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _screen is not Battle and not has_node(^"SettingsPanel"):
		get_tree().quit()


func _save() -> void:
	save_file.write(_progress.to_data())
	descent_file.write(_descent.to_data())


## One night after the other, until the player leaves one before its end. What comes next is always read
## from the progress, so a game that was closed goes on at the same place.
func _climb() -> void:
	while true:
		if not _progress.night:
			var builder: DeckScreen = DECK.instantiate()
			builder.run = _progress.run
			_progress.start_night(await _open(builder))
			_save()
		if _progress.night.outcome == Night.Outcome.NONE:
			var battle: Battle = BATTLE.instantiate()
			battle.night = _progress.night
			battle.night_changed.connect(_save)
			await _open(battle)
		if _progress.night.outcome == Night.Outcome.NONE:
			_save()
			return
		if _progress.night.outcome == Night.Outcome.CLEARED:
			var offer := _progress.offer()
			var card := &""
			if offer:
				var reward: Reward = REWARD.instantiate()
				reward.offer = offer
				reward.owned = _progress.run.cards
				card = await _open(reward)
			_progress.climb(card)
		else:
			var taken: Taken = TAKEN.instantiate()
			taken.night = _progress.night
			taken.best = _progress.best
			await _open(taken)
		_progress.end_night()
		_save()


## The same for the descent. A lost night starts again at once, so only victories have something to choose.
func _descend() -> void:
	while true:
		if _descent.steps:
			var choice: Choice = CHOICE.instantiate()
			choice.descent = _descent
			_descent.choose(await _open(choice))
			_save()
			continue
		if not _descent.night:
			_descent.start_night()
			_save()
		if _descent.night.throws == 0:
			var threshold: Threshold = THRESHOLD.instantiate()
			threshold.descent = _descent
			await _open(threshold)
		if _descent.night.outcome == Vigil.Outcome.NONE:
			var battle: DescentBattle = DESCENT_BATTLE.instantiate()
			battle.night = _descent.night
			battle.night_changed.connect(_save)
			await _open(battle)
		if _descent.night.outcome == Vigil.Outcome.NONE:
			_save()
			return
		_descent.end_night()
		_save()


## Closes the eye, changes the screen behind it, and waits for what the player chooses there.
func _open(screen: Screen) -> Variant:
	await _lids.shut()
	if _screen:
		_screen.queue_free()
	_screen = screen
	screen.cued.connect(_audio.play)
	screen.mood_changed.connect(_audio.set_mood)
	screen.settings_wanted.connect(_change_settings)
	if screen.is_on_lids:
		_lids.add_child(screen)
	else:
		add_child(screen)
		move_child(screen, 0)
		_lids.open()
	return await screen.finished


func _change_settings() -> void:
	var panel: SettingsPanel = SETTINGS.instantiate()
	panel.settings = _settings
	panel.cued.connect(_audio.play)
	add_child(panel)
	await panel.closed
	panel.queue_free()
