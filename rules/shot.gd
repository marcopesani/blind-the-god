class_name Shot
extends RefCounted
## Everything that a throw or an aimed card will do. [method Night.plan] makes it and changes nothing:
## the aim guide draws it, and [method Night.land] plays it out.

## Corners of the way that it flies. Only the cannon when nothing flies.
var points: PackedVector2Array = [Board.CANNON]
## Where the thrown eye stops. [constant Board.NOWHERE] when no eye is thrown.
var cell := Board.NOWHERE
## Its colour when it stays there.
var hue := Magic.NONE
## Cells of each burst by colour, the thrown eye first.
var groups: Dictionary[int, Array] = {}
## Costs no candle and draws no card.
var free := false
## Candles that light up again.
var relit := 0
## Burst in a group. The thrown eye is not here, because it is not on the board yet.
var matched: Array[Eye] = []
## Destroyed by magic or by a card, with the name of what did it.
var struck: Dictionary[Eye, StringName] = {}
## Hits on each heart that lives on.
var wounds: Dictionary[Eye, int] = {}
var slain: Array[Eye] = []
## Cut loose.
var fallen: Array[Eye] = []
## Lose their stitches.
var opened: Array[Eye] = []
## Become rot.
var turned: Array[Eye] = []
