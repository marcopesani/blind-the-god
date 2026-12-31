class_name Choice
extends Screen
## Between two nights of the descent: one step of [member Descent.steps]. Its result is the chosen option.
## Marks are tiles below a [Vision], which shows what the touched one does. Everything else is a list of tablets.

const TABLET := preload("res://game/descent/tablet.tscn")
const TILE := preload("res://game/descent/tile.tscn")
const VISION := preload("res://game/descent/vision.tscn")
const HEADINGS: Dictionary[StringName, String] = {
	Descent.REWARD: "Take a mark",
	Descent.SECOND_REWARD: "One more",
	Descent.ALTAR: "The altar",
	Descent.PLUNGE: "The floor opens",
	Descent.FATE: "The crossroads",
	Descent.STIGMA: "One stays",
	Descent.BARGAIN: "The pact",
	Descent.DOORS: "Choose a door",
}
const TAKE_SECONDS := 0.5

## Set before the screen opens.
var descent: Descent

var _group := ButtonGroup.new()


func _ready() -> void:
	%Heading.text = HEADINGS[descent.steps[0]]
	%About.text = _about()
	%Powers.show_marks(descent.marks)
	var has_marks := descent.steps[0] not in [Descent.DOORS, Descent.ALTAR, Descent.FATE]
	%Choices.vertical = not has_marks
	%Window.visible = has_marks
	%Words.visible = has_marks
	for option in descent.options:
		_add(_tile_of(option) if has_marks else _tablet_of(option))
	_tiles()[0].button_pressed = true
	if has_marks:
		_show_mark(_tiles()[0])
		_group.pressed.connect(_show_mark)
	_group.pressed.connect(func(_tile: BaseButton) -> void: cued.emit(Cue.new(&"pick")))
	mood_changed.emit(&"calm")


func _add(tile: Tile) -> void:
	tile.toggle_mode = true
	tile.button_group = _group
	%Choices.add_child(tile)
	tile.come(tile.get_index() * 0.1)


func _tile_of(mark: StringName) -> Tile:
	var tile: Tile = TILE.instantiate()
	tile.face = Content.mark(mark)
	return tile


func _tablet_of(option: StringName) -> Tablet:
	var tablet: Tablet = TABLET.instantiate()
	tablet.face = Content.tablet(option)
	if descent.steps[0] == Descent.DOORS:
		tablet.tag = "Reward: " + descent.door_rewards[option]
	return tablet


## A new window each time, so that nothing goes on from the mark before.
func _show_mark(tile: BaseButton) -> void:
	var mark := Mark.named(descent.options[tile.get_index()])
	var face := Content.mark(mark.name)
	var level := descent.marks.level_of(mark.name)
	%Title.text = face.title
	%Tag.text = Content.kind_of(mark) + (", level " + Content.roman(level + 1) if level else "")
	%Details.text = face.details
	%Take.text = "Take " + face.title
	for old in %Window.get_children():
		old.queue_free()
	var vision: Vision = VISION.instantiate()
	vision.mark = mark
	%Window.add_child(vision)
	var counted := vision.counted()
	%Counted.text = counted[0]
	%Without.text = "%d without it" % counted[1]
	%With.text = "%d with it" % counted[2]
	%Note.text = face.sample.note if face.sample else ""


func _about() -> String:
	match descent.steps[0]:
		Descent.SECOND_REWARD: return "You won at the first try, where it was hard to win."
		Descent.ALTAR: return "Your fervour is %d. It grows with each victory and halves with a defeat." % descent.fervor
		Descent.PLUNGE: return "You won so fast that you fall past a whole night. A relic lies there."
		Descent.FATE: return "Nobody makes you choose. You can just go on."
		Descent.STIGMA: return "This mark will be yours in every descent. All the rest burns."
		Descent.BARGAIN: return "Take what your magic is not ready for."
		Descent.DOORS: return "Night %s waits behind it." % Content.roman(descent.number)
	return "It stays with you, also after a defeat."


func _tiles() -> Array[BaseButton]:
	return _group.get_buttons()


func _on_take_pressed() -> void:
	%Take.disabled = true
	var chosen := _group.get_pressed_button()
	cued.emit(Cue.new(&"take"))
	var leave := create_tween().set_parallel()
	for tile in _tiles():
		tile.disabled = true
		if tile == chosen:
			leave.tween_property(tile, ^"modulate", Color(2.2, 1.7, 1.2, 0), TAKE_SECONDS).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		else:
			leave.tween_property(tile, ^"modulate:a", 0.0, TAKE_SECONDS / 2)
	await leave.finished
	finished.emit(descent.options[chosen.get_index()])
