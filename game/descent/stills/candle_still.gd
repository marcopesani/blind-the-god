extends Candles
## The candles of a night with one more. The new one has a ring.

const COUNT := Vigil.CANDLES + 1
const RING := 36.0


func _ready() -> void:
	light(COUNT, COUNT)


func _draw() -> void:
	super()
	draw_arc(flame_of(COUNT - 1), RING, 0, TAU, 40, TrialGuide.GOLD, 2.5, true)
