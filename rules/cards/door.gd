extends Card


func _init() -> void:
	cost = 8
	kind = ONCE


func play(night: Night) -> void:
	night.barred += 1
