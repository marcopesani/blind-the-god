extends Mark


const WEIGHT := 12


func on_end(chain: Chain) -> void:
	@warning_ignore("integer_division")
	var force := chain.cast.fallen.size() / WEIGHT * level
	if force:
		chain.hurt_lowest_heart(force)
