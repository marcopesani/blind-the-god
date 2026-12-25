class_name CardFace
extends Resource
## How a card looks, and its words.

@export var title: String
## A few words for the card itself.
@export var words: String
## All that it does.
@export var details: String
@export var picture: Texture2D
## For an aimed card that throws an eye: how that eye looks.
@export var eye: EyeFace
## For an aimed card that throws something else: its picture, pointing up.
@export var missile: Texture2D
@export_group("What it does, on the reward screen")
## For a card that changes the board: the cells of a burst that shows it, the thrown eye first.
## On an aimed card, half of them have one colour and half another.
@export var sample: Array[Vector2i]
## For the other cards: what is counted, without the card and with it.
@export var counted: String
@export var before: String
@export var after: String
