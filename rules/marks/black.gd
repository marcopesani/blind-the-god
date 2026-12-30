extends Mark


func links(night: DescentNight, _cast: Cast) -> int:
	return (night.hearts_at_start - night.body.hearts().size()) * level
