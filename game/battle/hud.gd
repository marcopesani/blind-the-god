class_name Hud
extends Control
## The night, what the player counts, and what the god will do next.

var _is_soon := false
var _age := 0.0

@onready var _night: Label = $Night
@onready var _tally: Label = $Tally
@onready var _icon: TextureRect = $Icon
@onready var _throws: Label = $Icon/Throws
@onready var _warning: Label = $Warning


func _process(delta: float) -> void:
	_age += delta
	_icon.modulate = Color.WHITE.lerp(Color(2, 0.6, 0.45), 0.6 + 0.4 * sin(_age * 9)) if _is_soon else Color.WHITE


func show_night(night: Vigil, tally: String) -> void:
	_night.text = "Night " + Content.roman(night.number)
	_tally.text = tally
	var move := Content.move(&"barred" if night.barred else night.intent)
	_is_soon = night.candles == 1
	_icon.texture = move.icon
	_throws.text = str(night.candles)
	_warning.text = "%s %s" % ["After this throw" if _is_soon else "Next:", move.warning]
	for part: CanvasItem in [_icon, _warning]:
		part.visible = night.outcome == Vigil.Outcome.NONE
