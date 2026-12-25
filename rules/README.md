# Rules

Game rules: grid, aim, burst, cards, the god's turns.
Scripts here extend `RefCounted` and never touch nodes, drawing, sound or input.
This way `tests/` can check them without a scene.

Start from two scripts:

- `run.gd`: the climb through the nights, the cards that the player owns, and the offer after each night.
- `night.gd`: one night. `plan()` says all that a throw would do and changes nothing, so the aim guide
  can call it on every frame. `land()` plays that plan out.

Each card is a script in `cards/`, and what each colour does is a script in `magics/`.

All chance comes from `dice.gd`. The same seed and the same moves always give the same game.
