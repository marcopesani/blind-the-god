extends Card


func _init() -> void:
	cost = 1
	kind = SPELL


func play(night: Vigil) -> void:
	night.deck.swap_hand()
