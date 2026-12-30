class_name Cloud
extends MultiMeshInstance2D
## Hundreds of small pictures that fly on their own, all drawn in one piece of work. The script only says where
## and how fast each one starts. The shader does the rest.

const SHADER := preload("res://game/descent/cloud.gdshader")
## The clock of the shader starts again after this many seconds. Nothing may live as long.
const WRAP := 16.0

@export var capacity := 200
@export var grid := Vector2i.ONE
@export var first_frame := 0
## More than one: they play from birth to death.
@export var frames := 1
## Each picture has its own frame, see [method emit_frame].
@export var has_own_frames := false
@export var gravity := 0.0
@export var drag := 0.0
@export var spin := 0.0
@export var stretch := 0.0
## 1 adds light, 0 covers what is behind.
@export_range(0, 1) var light := 1.0
## Size at the end, as a part of the size at the start.
@export var growth := 1.0
@export var hold := 1.6

var _now := 0.0
## The oldest one that can still be alive, and the place for the next one.
var _oldest := 0
var _next := 0
var _count := 0
var _deaths := PackedFloat64Array()


func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.mesh = _make_square()
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.instance_count = capacity
	_deaths.resize(capacity)
	for i in capacity:
		_clear(i)
	var look := ShaderMaterial.new()
	look.shader = SHADER
	for setting: StringName in [&"grid", &"first_frame", &"frames", &"gravity", &"drag", &"spin", &"stretch", &"light", &"growth", &"hold"]:
		look.set_shader_parameter(setting, get(setting))
	look.set_shader_parameter(&"frame_from_red", has_own_frames)
	look.set_shader_parameter(&"wrap", WRAP)
	material = look
	# The pictures move in the shader, so the engine does not know where they are.
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-1e5, -1e5, 2e5, 2e5))


## Lets time pass.
func move(delta: float) -> void:
	_now += delta
	(material as ShaderMaterial).set_shader_parameter(&"now", fmod(_now, WRAP))
	while _count and _deaths[_oldest] < _now:
		_clear(_oldest)
		_oldest = (_oldest + 1) % capacity
		_count -= 1
	visible = _count > 0


## How many can still start now.
func get_room() -> int:
	return capacity - _count


## Starts one. When there is no room, nothing happens.
func emit(at: Vector2, speed: Vector2, seconds: float, size: float, colour := Color.WHITE) -> void:
	if _count == capacity:
		return
	multimesh.set_instance_transform_2d(_next, Transform2D(0, at))
	multimesh.set_instance_color(_next, Color(colour, size / 100))
	multimesh.set_instance_custom_data(_next, Color(speed.x, speed.y, fmod(_now, WRAP), seconds))
	_deaths[_next] = _now + seconds
	_next = (_next + 1) % capacity
	_count += 1


## Starts one with this frame of the sheet.
func emit_frame(frame: int, at: Vector2, speed: Vector2, seconds: float, size: float) -> void:
	emit(at, speed, seconds, size, Color(frame / 32.0, 0, 0))


func _clear(i: int) -> void:
	multimesh.set_instance_custom_data(i, Color(0, 0, 0, 0))


static func _make_square() -> ArrayMesh:
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)])
	parts[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	parts[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var square := ArrayMesh.new()
	square.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	return square
