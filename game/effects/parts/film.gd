class_name Film
extends Sprite2D
## Plays a sheet of painted frames once, and grows fast at the start.

@export var where: Effect.Where
@export var seconds := 0.7
## Width of the whole picture, in stage units.
@export var width := 200.0
## More width for each point of the cue.
@export var width_per_point := 0.0
@export var random_turn := true
## Goes away slowly at the end. For sheets that do not end empty.
@export var fades := false

var _age := 0.0
var _full_scale: float


func play(cue: Cue, _effects: Effects) -> void:
	_full_scale = (width + width_per_point * cue.points.size()) / (texture.get_width() / float(hframes))
	if random_turn:
		rotation = randf() * TAU
	_show()


func _process(delta: float) -> void:
	_age += delta
	if _age >= seconds:
		queue_free()
	else:
		_show()


func _show() -> void:
	var done := _age / seconds
	frame = int(done * hframes * vframes)
	scale = Vector2.ONE * _full_scale * minf(1, 0.45 + done * 5)
	if fades:
		modulate.a = minf(1, (1 - done) * 2.2)
