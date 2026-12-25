extends Button
## A switch that says in words how it stands.


func _ready() -> void:
	toggled.connect(_show_state)
	_show_state(button_pressed)


func _show_state(is_on: bool) -> void:
	text = "On" if is_on else "Off"
