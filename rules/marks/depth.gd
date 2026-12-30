extends Mark


func links(_night: DescentNight, cast: Cast) -> int:
	return 2 * level if cast.is_deep else 0
