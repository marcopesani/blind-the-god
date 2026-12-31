# Previews of marks

When the player chooses a mark, a window shows what it does: one throw without the mark, then the same throw with it. A
preview is data. You write down a few eyes and one throw in `content/marks/<name>.tres`, and nothing else. The rules of the
game work out the result, and one player, `Vision`, draws every preview in the same way.

## Write one

Add a `Sample` to the mark, in the editor or as text. This is the one of Lance:

```
[sub_resource type="Resource" id="sample"]
script = ExtResource("3_sample")
counts = 2
rows = PackedStringArray(
"..rHr",
"..rrr",
"..rrr",
"..ww*")
loaded = 3
```

`rows` is the body from the roof down, one letter for each place. An odd row lies half an eye to the right.

| Letter | What it is |
| --- | --- |
| `r` `y` `b` `w` `g` `v` | An eye: fire, acid, frost, lightning, rot, void. A capital is sewn |
| `H` | A heart |
| `S` | A scar |
| `d` | An eye that a relic paints. Without the relic it is white |
| `*` | Where the thrown eye lands. The angle is found by itself. A card flies towards it |
| `.` | Nothing |

The other fields say what else the mark needs. Leave out what does not matter: what is not in the sample is not in the window.

| Field | Meaning |
| --- | --- |
| `counts` | What the mark makes more of: eyes, links, hits on hearts, rotten eyes, candles, blood, rage, coloured eyes or kept links. It picks the numbers in the words, and what stands after the arrow below the eyes |
| `note` | What must be true, if the picture cannot show it |
| `loaded`, `card`, `off_wall` | The thrown eye, or a card in its place, or a throw that must bounce off a wall |
| `links` | How many times the chain can go on without the mark |
| `tells_falls` | The mark looks at the eyes that fall with this throw. They are counted below |
| `heart_life`, `nailed_rows` | The hits that a heart can take, and the rows with nails |
| `dead_hearts`, `candles`, `blood`, `rage`, `eaten`, `last_falls`, `stuck_throws` | The night before the throw. What the mark looks at is also shown below the eyes |

The names and the letters are in `content/sample.gd`. If the mark needs a sign that no field gives, add a field there and draw it in `Ledger`, so that all previews can use it.

## Make it easy to read

- Use as few eyes as you can. The window comes close to what is there, so fewer eyes are larger eyes. Five in a row are good.
- Use white eyes (`w`) for all that is only in the way, or red ones if the thrown eye is white. Without a heart, lightning kills only its own group.
- For a card, mix the colours. Four dead eyes of one colour set off their magic, and then the card seems to do that.
- Show one effect. If the throw also does something else, both throws must do it.
- A chain needs five eyes of one colour killed at once for its second link, six for the third, and so on.
- The target needs an eye above it, a free way from below, and a place not far from the middle.
- A row that must break from wall to wall needs all its 9 or 8 places.

## See it

This saves a picture with four moments for each mark that you name, or for all of them:

```
godot --fixed-fps 30 -s tests/previews.gd -- /tmp web lance
```

The tests in `tests/test_vision.gd` then check every sample: the eye hits its target, the mark makes more of what it counts, the window shows what the rules say, and all eyes fit on each kind of screen.

## The look

The look is in one place, for all previews: the times and the distance in `game/descent/vision.gd`, the gold marks in
`game/descent/trial_guide.gd`, and the row below in `game/descent/ledger.gd`. Gold is only for what the mark looks at and what it
changes.

A mark that no throw can show has a `Still` in `game/descent/stills/`, which looks different with the mark and without it.
