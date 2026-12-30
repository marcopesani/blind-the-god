extends Mark


func on_killed(chain: Chain, cells: PackedInt32Array) -> void:
	for cell in cells:
		chain.left += chain.body.hook[cell] * level
