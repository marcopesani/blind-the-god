class_name Battle
extends Screen
## One night against the god.

## Set before the screen opens. Without it, the scene starts a first night, for tests in the editor.
var night: Night

@onready var _stage: Stage = $Stage
@onready var _mass: Mass = $Stage/Mass
@onready var _effects: Effects = $Stage/Effects


func _ready() -> void:
	if not night:
		night = Night.new(1, Run.FIRST_CARDS, Dice.new(1))
	cued.connect(_effects.play)
	cued.connect($Stage/Mass/God.play)
	$Room.texture = Content.place(night.number).picture
	resized.connect(_fit)
	_fit()
	_mass.hang(night.board)
	mood_changed.emit(&"battle")


func _fit() -> void:
	_stage.fit(Rect2(Vector2.ZERO, size))
