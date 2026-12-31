# Architecture

```
rules/     what happens          no drawing, no sound, no input, knows nothing below
save/      what is remembered    one file on the phone, knows only the rules
content/   words and pictures    data files with the same names as in the rules
game/      what you see, hear and touch
  main.gd    the order of the screens
  title/     one folder for each screen
  battle/
  effects/   one scene for each visual effect
  audio/     one file for each sound, and the music
  art/       pictures
```

`game/` may use `save/`, `content/` and `rules/`. None of these uses `game/` code.

## How the parts talk

- **Main** opens one `Screen` at a time and waits for its `finished` signal, which carries the player's
  choice. The whole order of the game is in `main.gd`. Screens do not know each other.
- **A screen gets its data before it opens**, for example `battle.night`. Nothing is global.
- **A screen on the lids** (`is_on_lids`) is shown on the closed eye: the deck and the reward.
- **Cues.** When something happens, the screen emits `cued` with a `Cue`: a name, places, a strength,
  a colour and a text. `Audio` plays the sound with that name, and in a battle `Effects` shows the scene with that name.
  A cue without a file does nothing. A cue is sent at the moment when it happens, so listeners need no timers.
- **Moods.** A screen emits `mood_changed` with `calm`, `battle` or `danger`, and `Audio` changes the music.
- **Music and sounds** have an audio bus each, `Music` and `Sound`. Settings change only the buses.
  `Effects.calm` stops shakes, flashes, slow motion and blood on the glass, and `Rumble.is_on` allows vibration.
- **The battle stage** has its own units: one eye is always 100 wide (`Stage.EYE`). The stage is scaled to
  fit the phone, so scenes and effects inside it use fixed sizes.

## Saving

- **`Progress`** holds the climb (`Run`), the night that is being played and the best score. `Descent` does the
  same for the descent, in a file of its own. `Main` writes both
  after each step and when the phone hides or closes the game.
- What comes after a restart is read from `Progress` alone: a night with no outcome goes on, a won night
  goes to its reward, and with no night the next one is prepared.
- A new field in `Night` or `Run` that must survive a restart needs its name in the `SAVED` list of its
  class. An older file does not have it, so the field keeps its first value. Do not rename a saved field.
- **`SaveFile`** keeps the last two saves, each with a seal, so a damaged file costs one step at most.

- **`Settings`** has its own file. It holds no values itself: it reads and changes them where they work
  (audio buses, `Rumble.is_on`, `Effects.calm`). A screen opens the panel with `settings_wanted`.

## The descent

The descent is a second way to play. Its rules are in `rules/descent/`, next to those of the climb, and share only
`Vigil`, the cards, the colours, the deck and the dice. The title screen shows a `ModeCard` for each, and each has its own save file.

- **The body** (`Body`) can have hundreds of rows, so a cell is one number and everything is kept in packed arrays.
  The climb keeps its small `Board` with one `Eye` for each cell.
- **A chain.** Eyes that magic kills light their own magic. If enough of one colour die in a wave, that colour goes
  off in the next wave, as long as there are links left. `Chain` works this out at once, `Cast.waves` holds the result.
- **Marks** never go away. Most only fill in `gives`, and `Marks.sum` adds the gifts of all marks up.
- **Between two nights** `Descent.steps` says what the player still has to choose, and `Descent.options` holds the
  options of the first step. Both are saved, so a restart shows the same choice.
- **Stigmata.** From the third guardian on, the player can burn to ashes: the descent starts again with one more mark
  that stays for ever. A pact gives an evolution, but the next defeat starts the descent again with the stigmata only.

### The screens of the descent

- **`Choice`** shows any step of `Descent.steps`, and one button to take the chosen option. Marks are `Tile`s below a
  `Vision`. Doors and offers are a list of `Tablet`s, which are tiles with more words.
- **`Vision`** is a close view of what a mark does. Each mark has a `Sample`: a few eyes and one throw. A `Trial` plays it
  with the real rules, always at the first level of the mark. The window shows the throw without the mark, then with it,
  again and again. Gold is only for what the mark looks at and what it changes. A `Ledger` below the eyes has what cannot
  be seen on them: candles, blood, rage, the links of the chain. Without shakes and flashes, only the results are shown.
  It makes no sound. [previews.md](previews.md) tells how to write or change a preview.
- **`Threshold`** comes before each night, also when a lost night starts again. It shows what is special about the
  night, and all the power that the player has.
- A `TabletFace` in `content/` holds the picture and the words of a tablet. The pictures are in `marks.webp`.

### The battle of the descent

`Battle` holds what both battles share: touches, cards, words, candles and the pause. `ClimbBattle` and `DescentBattle`
extend it, and their scenes inherit `battle_base.tscn`.
`Hud` is the header of both. It shows numbers as a `Dial`: a round picture in a ring with one segment for each throw or
heart. A tap on the god's next move explains it in the hint.

- The rules finish a throw, and the night is saved, before anything is shown. Then `ChainShow` plays the waves of the
  `Cast` one by one. It follows the magic up the body by moving the node `Shaft`.
- The show does not stop the player. The next eye is in the claws at the landing, and cards work. A finger that aims makes
  the show faster, and a throw that is let go before the end waits for it. Only a short tap throws nothing. The header
  counts the hearts of the body on the screen, all the rest already shows the rules.
- `ChainShow.fell` comes when everything loose is falling. Then the body moves to its new place and the game says why.
- **`BodyView`** draws the rows that can be seen, all from `body.webp`, in one piece of work for the phone.
- **`Storm`** holds one **`Cloud`** for each kind of particle. A cloud is one mesh with many copies: the script only
  says where each one starts, and `cloud.gdshader` moves it. `capacity` is the most that can live at the same time.
- **The wound closes** after a throw that kills many: `Body.close_wound` lets the thin rows fall out and says which rows
  moved where, so the show can drop the same eyes and slide every row from its old place. Rows move by an even number only,
  because odd rows are shifted by half an eye.
- While the player aims, `DescentNight.peek` works out the first magic only. How far the chain goes is a surprise.

## How to add

| New | Files |
|---|---|
| Card | `rules/cards/<name>.gd` (cost, kind, what it does) and `content/cards/<name>.tres`, with a `sample` burst or `counted` numbers for the figure on the reward screen |
| Colour | `rules/magics/<name>.gd`, `content/eyes/<name>.tres`, its name in `Magic.NAMES`, and the nights that have it in `Layout.hues_of` |
| Mark of the descent | `rules/marks/<name>.gd`: its kind, and what it gives or which hook of `Mark` it overrides. And `content/marks/<name>.tres`, with a `sample` throw for its [preview](previews.md), or with `counted` words and a `Still` in `game/descent/stills/` if no throw can show it |
| Night, door or rule of the descent | `rules/descent/chamber.gd` and `content/tablets/<name>.tres` |
| Step between two nights of the descent | A constant in `Descent`, where `_win` adds it, and one case each in `choose` and `_open_step`, and its heading in `Choice` |
| Move of the god | One case in `God.act`, the nights that have it in `God.moves_of`, and `content/moves/<name>.tres` |
| Place | `content/places/<next number>.tres` |
| News of a night | `content/nights/<night>.tres` |
| Visual effect | `game/effects/<cue name>.tscn`: an `Effect` with parts from `game/effects/parts/` as its children |
| Part of an effect | `game/effects/parts/<name>.gd`: a node with `where` and `play(cue, effects)` that frees itself |
| Sound | `game/audio/<cue name>.tres`, a `Sound` with files from `game/audio/sounds/` |
| Mood | `game/audio/moods/<name>.tres`, a `Mood` with loops from `game/audio/music/` |
| Setting | A property in `game/settings/settings.gd`, its name in `SAVED`, and a row in `settings_panel.tscn` |
| Screen | A folder in `game/` with a scene that extends `Screen`, and one line in `main.gd` |

`tests/test_content.gd` fails if something in the rules has no words.

## Layers of the battle

The `z_index` of each layer, from back to front: room -30, blood on the wall -20, god -10, eyes 0, flesh on
the altar 5, effects 10, hand and other controls 15, glass of the screen 20, big words 25, pause menu 30, lids 100, settings 110.

## Cues of the battle

`points[0]` is where it happens, in stage units. `text` holds words to show there, for the magics, the god and the cards.

| Name | When | More |
|---|---|---|
| `night` | The night starts | |
| `throw` | An eye or an aimed card leaves the claws. With a card, `throw_<card>` instead | `targets`: the eyes that an aimed card will hit |
| `stick` | A thrown eye stays on the mass. With an aimed card that is not an eye, `land_<card>` instead | |
| `fire`, `acid`, `frost`, `bolt`, `rot`, `void` | A group bursts | `points`: the cells, the thrown eye first. `targets`: what it reached, in order. `strength`: the power of its rite |
| `eye_match`, `eye_fire`, `eye_nail`, ... | One eye dies, with what killed it | `strength`: its place in the order. `colour`: its iris |
| `opened`, `turned` | An eye loses its stitches, or becomes rot | |
| `heart_hit`, `heart_torn` | A heart is hit, or dies | `strength`: how many hits |
| `fall` | Eyes are cut loose | `points`: all of them |
| `splat` | A falling eye lands on the altar | `colour` |
| `blood` | Blood flies to the flask | `targets[0]`: the flask. `strength`: how much |
| `score` | Points are won | `strength`: how many |
| `snuff`, `relight` | A candle goes out, or burns again | |
| `god_lean`, `god_grow`, `god_sew`, `god_drink`, `god_lunge`, `god_barred` | The god moves | `targets[0]`: its eye. `god_drink` starts at the flask |
| `grown`, `sewn` | The god grew or sewed one eye | |
| `pick`, `arm`, `swap` | A card is touched, an aimed card is in the claws, the eyes change places | |
| `play_<card>` | A spell works at once | `text`: its title |
| `rite` | A rite hangs itself on the wire | `points[0]`: its place there. `text`: its title |
| `flare` | A rite helped | `targets[0]`: where |
| `burn` | A card burns on the flask | |
| `ready` | The blood is now enough for one more card | |
| `cleared`, `taken` | The night is won or lost | |

In the descent, these come in place of `fire`, `eye_match` and the like:

| Name | When | More |
|---|---|---|
| `link` | The next wave of a chain | `strength`: its number |
| `chain_fire`, `chain_acid`, ... | A magic goes off in a chain | |
| `chain`, `ritual`, `massacre`, `apocalypse` | The chain is long enough for the next tier | `strength`: the tier |
| `said` | A magic goes off in a short chain, the wound closes, or the body falls apart | `text`: the words |
| `heart_struck`, `heart_burst` | A heart is hit, or dies | `strength`: how many hits |
| `collapse` | The end of a great chain | |
| `total` | A chain is over | `strength`: how many died |
| `learned` | A magic grew | `text`: its name and level |

The other screens send `toll` when a night is announced, `pick` when a card is touched, and `take` when the
reward is taken.
