class_name Room
extends TextureRect
## The place behind the god. It gets darker when candles go out.

const DARKEST := 1.0
const BRIGHTEST := 0.42

## The share of the candles that burn, from 0 to 1.
var light := 1.0:
	set(value):
		light = value
		create_tween().tween_property($Gloom, ^"modulate:a", lerpf(DARKEST, BRIGHTEST, light), 0.5)
