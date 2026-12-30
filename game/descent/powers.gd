class_name Powers
extends HBoxContainer
## The six magics, each with its level.

const LEVEL := preload("res://game/descent/power.tscn")


func show_marks(marks: Marks) -> void:
	for hue in Magic.NAMES.size():
		var power: Control = LEVEL.instantiate()
		var eye := Content.eye(hue)
		power.get_node(^"Icon").texture = eye.icon
		power.get_node(^"Level").text = Content.roman(marks.power_of(hue) + 1)
		power.get_node(^"Level").modulate = eye.glow
		add_child(power)
