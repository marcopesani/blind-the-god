class_name TabletFace
extends Resource
## A picture with a name and what it does: a mark of the descent, a door, or a rule of the night.

@export var title: String
@export var details: String
@export var picture: Texture2D
@export_group("What a mark does, on the choice screen")
## A throw that shows it.
@export var sample: Sample
## For a mark that no throw can show: what is counted, without the mark and with it.
@export var counted: String
@export var before: int
@export var after: int
