class_name Mass
extends Node2D
## The god and the mass of eyes and hearts that hangs from it.

var _views: Dictionary[Eye, EyeView] = {}


func hang(board: Board) -> void:
	for eye: Eye in board.eyes.values():
		_add(eye, board)


func _add(eye: Eye, board: Board) -> void:
	var view := EyeView.new()
	view.eye = eye
	view.position = Stage.at(board.centre(eye.cell) - Vector2(0, board.drop * Board.ROW_HEIGHT))
	_views[eye] = view
	add_child(view)
