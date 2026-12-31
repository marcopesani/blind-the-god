class_name ModeCard
extends Button
## One way to play, on the title: what it is, and how far the player is. All of it is one button.

@export var title := ""
@export var kind := ""
@export var about := ""
@export var picture: Texture2D

## The night to go on with, or 0 when nothing has begun.
var night := 0:
	set(value):
		night = value
		%Action.text = "Continue, night " + Content.roman(night) if night else "Start"


func _ready() -> void:
	%Title.text = title
	%Kind.text = kind
	%About.text = about
	%Picture.texture = picture
