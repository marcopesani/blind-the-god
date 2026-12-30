extends Card


func _init() -> void:
	cost = 8
	kind = ONCE


func play(night: Vigil) -> void:
	night.barred += 1
