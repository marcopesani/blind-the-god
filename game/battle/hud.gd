class_name Hud
extends Control
## The night, what the player counts, and what the god will do next. The middle stays free for the god's eye.

@onready var _night: Label = %Night
@onready var _tally: Label = %Tally
@onready var _threat: Button = $Threat
@onready var _throws: Label = %Throws
@onready var _move_dial: Dial = %MoveDial
@onready var _move: Label = %Move


func show_night(night: Vigil, tally: String) -> void:
	_night.text = "Night " + Content.roman(night.number)
	_tally.text = tally
	var move := Content.move(night.next_move())
	_throws.text = str(night.candles)
	_move_dial.picture = move.icon
	_move_dial.show_count(night.candles, night.candles_full)
	_move.text = move.title
	_threat.visible = night.outcome == Vigil.Outcome.NONE
