class_name Progress
extends RefCounted
## All that the game remembers about how far the player is.

var best := 0
var run := Run.new()
## The night that is being played, or null between two nights.
var night: Night = null
var chance := Dice.new(randi())


## An empty dictionary gives a new game.
static func from_data(data: Dictionary) -> Progress:
	var progress := Progress.new()
	if data.is_empty():
		return progress
	progress.best = data.best
	progress.chance = Dice.new(data.chance)
	progress.run = Run.from_data(data.run)
	# A night with a card that no longer exists starts again.
	if data.night and progress.run.cards.size() == data.run.cards.size():
		progress.night = Night.from_data(data.night, progress.chance)
	return progress


## Back to the first night with the first cards. The best score stays.
func start_again() -> void:
	run = Run.new()
	night = null


func start_night(deck: Array[StringName]) -> void:
	night = run.start_night(deck, chance)


## The cards to choose from after this night. They stay the same until the night has ended,
## so closing the game does not bring others.
func offer() -> Array[StringName]:
	return run.offer(Dice.new(chance.state))


## The night is won. The player goes up with this card, or with an empty name when none was offered.
func climb(card: StringName) -> void:
	run.climb(night, card)


## Whether it was won or lost, its score can be the best.
func end_night() -> void:
	best = maxi(best, night.score)
	night = null


func to_data() -> Dictionary:
	return {
		best = best,
		chance = chance.state,
		run = run.to_data(),
		night = night.to_data() if night else {},
	}
