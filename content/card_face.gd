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
