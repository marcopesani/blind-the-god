extends Screen


func _ready() -> void:
	mood_changed.emit(&"calm")


func _on_begin_pressed() -> void:
	finished.emit(null)
