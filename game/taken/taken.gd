class_name Taken
extends Screen
## The night is lost.

## The night that was lost. Set before the screen opens.
var night: Night
## The best score before this night.
var best := 0


func _ready() -> void:
	$SafeArea/Rows/Score.text = "%d points on night %s.%s" % [night.score, Content.roman(night.number), " Your best is %d." % maxi(best, night.score)]
	mood_changed.emit(&"calm")


func _on_again_pressed() -> void:
	finished.emit(null)
