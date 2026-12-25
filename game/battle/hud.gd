class_name Hud
extends Control
## The night, the score, and what the god will do next.

@onready var _night: Label = $Night
@onready var _score: Label = $Score
@onready var _icon: TextureRect = $Icon
@onready var _throws: Label = $Icon/Throws
@onready var _warning: Label = $Warning


func show_night(night: Night) -> void:
	_night.text = "Night " + Content.roman(night.number)
	_score.text = str(night.score)
	var move := Content.move(&"barred" if night.barred else night.intent)
	var is_soon := night.candles == 1
	_icon.texture = move.icon
	_icon.modulate = Color(1.5, 0.8, 0.7) if is_soon else Color.WHITE
	_throws.text = str(night.candles)
	_warning.text = "%s %s" % ["After this throw" if is_soon else "Next:", move.warning]
	for part: CanvasItem in [_icon, _warning]:
		part.visible = night.outcome == Night.Outcome.NONE
