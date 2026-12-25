# Rules

Game rules go here: grid, aim, burst, cards, the god's turns.
Scripts here extend `RefCounted` and never touch nodes, drawing, sound or input.
This way `tests/` can check them without a scene.
