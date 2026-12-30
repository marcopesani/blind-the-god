# Rules

Game rules: grid, aim, burst, cards, the god's turns.
Scripts here extend `RefCounted` and never touch nodes, drawing, sound or input.
This way `tests/` can check them without a scene.

Start from two scripts:

- `run.gd`: the climb through the nights, the cards that the player owns, and the offer after each night.
- `night.gd`: one night. `plan()` says all that a throw would do and changes nothing, so the aim guide
  can call it on every frame. `land()` plays that plan out.

The descent is a second game with the same cards, colours and throw, but with its own rules in `descent/`:

- `descent/descent.gd`: the way down, what the player keeps for ever, and the choices between two nights.
- `descent/descent_night.gd`: one night, again with `plan()` and `land()`. A plan is a `Cast`: waves of magic, one
  after the other. `descent/chain.gd` works them out.
- Each mark that the player can collect is a script in `marks/`.

`Vigil` is what both kinds of night have in common: candles, blood, cards and the two eyes in the claws.

Each card is a script in `cards/`, and what each colour does is a script in `magics/`.

All chance comes from `dice.gd`. The same seed and the same moves always give the same game.
