class_name Sound
extends Resource
## What one cue sounds like.

## One of them is played, by chance.
@export var files: Array[AudioStream]
@export_range(0, 1) var volume := 0.7
@export var pitch := 1.0
## Higher for each step of the cue's strength, up to twelve steps.
@export var pitch_per_strength := 0.0
## The pitch is up to this much higher, by chance.
@export var pitch_chance := 0.0
## Seconds before it starts.
@export var delay := 0.0
## Seconds before the same cue can be heard again, so that many eyes at once do not sound too loud.
@export var rest := 0.05
## Another sound for the same cue.
@export var also: Sound
