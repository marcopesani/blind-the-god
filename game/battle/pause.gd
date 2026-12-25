class_name Pause
extends ColorRect
## Stops the night until the player goes on or leaves.

signal left
signal settings_wanted


func open() -> void:
	show()
	get_tree().paused = true


func close() -> void:
	hide()
	get_tree().paused = false


func _on_leave_pressed() -> void:
	close()
	left.emit()


func _on_settings_pressed() -> void:
	settings_wanted.emit()
