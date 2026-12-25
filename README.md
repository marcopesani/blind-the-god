# Blind the God

A portrait, one-thumb bubble shooter with deck building, for Android and iOS.
Made with [Godot 4.8](https://godotengine.org/download/archive/4.8-stable/) (standard build, GDScript).

## Run it

Open `project.godot` in Godot 4.8 and press F5. The mouse works as a finger.

## Folders

| Folder | What goes in it |
|---|---|
| `rules/` | Game rules with no drawing, sound or input |
| `save/` | What the game remembers between two starts, and its file |
| `content/` | Words and pictures of the cards, colours, places and nights |
| `game/` | Scenes, drawing, sound and input. It calls `rules/`, never the other way round |
| `icon/` | App icons for Android, and the dark and tinted ones for iOS. The main icon is `icon.png` |
| `store/` | Store texts, images and release steps. It is not exported with the game |
| `tests/` | Tests, run with [GUT](https://github.com/bitwes/Gut) |
| `addons/` | Third-party code. GUT 9.7.1 is the only one. It is not exported with the game |

How the parts fit together, and how to add a card, an effect or a screen: [docs/architecture.md](docs/architecture.md).

## Test it

```sh
godot --headless --import   # first time, and after adding a class_name
godot --headless -s addons/gut/gut_cmdln.gd
```

## Export it

First install the export templates: Editor > Manage Export Templates.

| Preset | Result | You also need |
|---|---|---|
| Android | APK for a test phone | JDK 17 or later, Android SDK |
| Google Play | AAB (the format Google Play accepts) | The same, plus Project > Setup Android Build |
| iOS | Xcode project in `build/ios/` | A Mac with Xcode 26 or later, an Apple team ID |

Godot's guides list the exact SDK packages:
[Android](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html),
[iOS](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_ios.html).

GitHub Actions runs the tests and builds all three presets on each push.
The `android-debug` artifact holds an APK that you can install on a phone.

## Release it

The Release workflow on GitHub builds the signed files, and a version tag can send the iOS app to TestFlight. The one-time setup, the steps for each
release and the store texts are in [store/README.md](store/README.md).

`com.example.blindthegod` in the presets is only for test builds. The workflow puts the real ID in its place.
