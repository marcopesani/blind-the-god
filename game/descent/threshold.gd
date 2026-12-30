class_name Threshold
extends Screen
## Before a night of the descent: what waits there, and all the power that the player has.

const TABLET := preload("res://game/descent/tablet.tscn")
const MARK_SIZE := Vector2(150, 150)

## Set before the screen opens. Its night is ready.
var descent: Descent


func _ready() -> void:
	var night := descent.night
	%Number.text = Content.roman(descent.number)
	%News.text = _news()
	%News.visible = %News.text != ""
	%Powers.show_marks(descent.marks)
	%Strength.text = "Chains go on for up to %d links. Fervour: %d." % [night.links + descent.marks.sum(Mark.Gift.LINKS) + 1, descent.fervor]
	var topics := _topics(night.chamber)
	if descent.is_bound:
		topics.push_front(Descent.PACT)
	for topic in topics:
		var tablet: Tablet = TABLET.instantiate()
		tablet.face = Content.tablet(topic)
		%Topics.add_child(tablet)
	for mark in descent.marks.owned():
		_add(mark)
	mood_changed.emit(&"calm")
	cued.emit(Cue.new(&"toll"))


func _news() -> String:
	if descent.defeats:
		return "You were taken. The body keeps its wounds, you keep your power, and your chains are longer."
	if descent.number == 1 and descent.stigmata:
		return "You rise from your ashes. Your stigmata are yours for ever: %d." % descent.stigmata.size()
	if descent.number == 1:
		return "The god has a long body, and you go down along it. Whatever you gain is yours for ever."
	return ""


## What is special about this night.
static func _topics(chamber: Chamber) -> Array[StringName]:
	var topics: Array[StringName] = []
	if chamber.is_guardian:
		topics.append(&"guardian")
	if chamber.is_revenge:
		topics.append(&"revenge")
	if chamber.special:
		topics.append(chamber.special)
	return topics + chamber.rules


func _add(mark: Mark) -> void:
	var button := Button.new()
	button.theme_type_variation = &"PlainButton"
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.custom_minimum_size = MARK_SIZE
	button.icon = Content.mark(mark.name).picture
	button.expand_icon = true
	button.pressed.connect(_tell.bind(mark))
	%Marks.add_child(button)


func _tell(mark: Mark) -> void:
	var face := Content.mark(mark.name)
	var level := " " + Content.roman(mark.level) if mark.level > 1 else ""
	%About.text = "%s%s: %s" % [face.title, level, face.details]
	cued.emit(Cue.new(&"pick"))


func _on_enter_pressed() -> void:
	finished.emit(null)
