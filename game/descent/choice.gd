class_name Choice
extends Screen
## Between two nights of the descent: one step of [member Descent.steps]. Its result is the chosen option.

const TABLET := preload("res://game/descent/tablet.tscn")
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
	for option in descent.options:
		_add(option)
	_tablets()[0].button_pressed = true
	_group.pressed.connect(func(_tablet: BaseButton) -> void: cued.emit(Cue.new(&"pick")))
	mood_changed.emit(&"calm")


func _add(option: StringName) -> void:
	var tablet: Tablet = TABLET.instantiate()
	match descent.steps[0]:
		Descent.DOORS:
			tablet.face = Content.tablet(option)
			tablet.tag = "Reward: " + descent.door_rewards[option]
		Descent.ALTAR, Descent.FATE: tablet.face = Content.tablet(option)
		_:
			tablet.face = Content.mark(option)
			tablet.tag = Content.kind_of(Mark.named(option))
			var level := descent.marks.level_of(option)
			if level:
				tablet.tag += ", level " + Content.roman(level + 1)
	tablet.toggle_mode = true
	tablet.button_group = _group
	%Choices.add_child(tablet)
	tablet.come(tablet.get_index() * 0.1)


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


func _tablets() -> Array[BaseButton]:
	return _group.get_buttons()


func _on_take_pressed() -> void:
	%Take.disabled = true
	var chosen := _group.get_pressed_button()
	cued.emit(Cue.new(&"take"))
	var leave := create_tween().set_parallel()
	for tablet in _tablets():
		tablet.disabled = true
		if tablet == chosen:
			leave.tween_property(tablet, ^"modulate", Color(2.2, 1.7, 1.2, 0), TAKE_SECONDS).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		else:
			leave.tween_property(tablet, ^"modulate:a", 0.0, TAKE_SECONDS / 2)
	await leave.finished
	finished.emit(descent.options[chosen.get_index()])
