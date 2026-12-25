class_name Mood
extends Resource
## The music of a mood: how loud each loop is, from 0 to 1. Loops that are not here fall silent.

@export var loops: Dictionary[AudioStream, float]
