# Store release

Texts for the store pages are in `listing/`, images in `images/`. The game never loads this folder.

## Set up once

Open the repository on GitHub, then Settings > Secrets and variables > Actions.
Never put a secret in a file, an issue or a chat. This repository is public.

**Variables tab**

| Name | Value |
|---|---|
| `APP_ID` | The app's permanent ID, for example `com.yourname.blindthegod`. Lowercase letters, digits and dots only. It cannot change after the first upload |
| `APPLE_TEAM_ID` | 10 characters, from [Membership details](https://developer.apple.com/account#MembershipDetailsCard) |

**Secrets tab**

| Name | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | The upload key, as text. See below |
| `ANDROID_KEYSTORE_PASSWORD` | The password you chose for that key |
| `APP_STORE_CONNECT_KEY` | The whole text of the `.p8` file. See below |
| `APP_STORE_CONNECT_KEY_ID` | The Key ID next to that key |
| `APP_STORE_CONNECT_ISSUER_ID` | The Issuer ID above the list of keys |

**Android upload key.** Run this outside the repository folder, on a computer with Java. It asks for a password.
Keep the file and the password in a password manager.

```sh
keytool -genkeypair -keystore blind-the-god-upload.keystore -alias upload \
  -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=Blind the God"
base64 < blind-the-god-upload.keystore   # copy the output into ANDROID_KEYSTORE_BASE64
```

The alias must be `upload`. If you lose this key,
[Google can reset it](https://support.google.com/googleplay/android-developer/answer/9842756).

**App Store Connect key.** Open
[Users and Access > Integrations](https://appstoreconnect.apple.com/access/integrations/api) and make a
team key with the **Admin** role. Lower roles cannot use Apple's cloud certificate. The file can be downloaded one time only.
With this key, Apple makes the certificate and the profile. You do not need to make them.

**App records.** Register the app ID under
[Identifiers](https://developer.apple.com/account/resources/identifiers/list), then create the app in App Store Connect
(it asks for that ID, a name and an SKU, which is any code of your own). Create the app in
[Play Console](https://play.google.com/console) too.

## Each release

1. Raise `config/version` in `project.godot` and merge it. Players see this number.
   The build number needs no work: it is the number of the workflow run.
2. On GitHub: Actions > Release > Run workflow, on `main`.
3. Download the two files from the bottom of the run page. They stay there for 90 days. On a public repository, any
   signed-in GitHub user can download them.
4. Upload the `.aab` in Play Console, to a test track first. For iOS, tick "Upload the iOS build to TestFlight" in
   step 2, once the app exists in App Store Connect. The first upload makes the app ID permanent. Or upload the `.ipa` with
   [Transporter](https://apps.apple.com/app/transporter/id1450874784) on a Mac. It then appears in TestFlight.

To build again after an upload, start a new run. "Re-run jobs" keeps the old build number, and the stores refuse it.

## Screenshots

```sh
godot --path . -s store/capture.gd --audio-driver Dummy
```

The images go to `build/screenshots/`, in the sizes for iPhone and Google Play. Without a screen (on a server), put
`xvfb-run -s "-screen 0 1400x3000x24"` in front. Show no gore: Apple's guideline 2.3.8 asks for images that fit a 4+
rating, and Google Play refuses graphic violence in promotional images.

Google Play needs 2 to 8 screenshots, and 3 or more for large promotions. The App Store takes up to 10. From April 2027, Apple asks for
[iPhone Duo sizes](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)
too, for apps built with the iOS 27.1 SDK or later.

The iOS app is for iPhone, and iPads run it in iPhone size. So no iPad screenshots are needed. iPad support can be added later
with `application/targeted_device_family`, but Apple does not let an app remove it.

## Store forms

These answers follow the game as it is now: no ads, no purchases, no account, no network, no user content.
Check them again when that changes.

| Question | Answer |
|---|---|
| Privacy policy URL (both) | <https://github.com/marcopesani/blind-the-god/blob/main/PRIVACY.md> |
| Support URL (Apple) | <https://github.com/marcopesani/blind-the-god/issues> |
| Category | Apple: Games, with Puzzle and Card. Google: Game, Puzzle |
| App privacy (Apple) | Data Not Collected |
| Data safety (Google) | No data collected, no data shared |
| Encryption (Apple) | Already answered inside the app: none that needs a declaration |
| Content rights (Apple) | No third-party content that needs rights |
| Ads, sign-in details (Google) | No ads. All parts are open without sign-in |
| Target age (Google) | 16 to 17, and 18 and over. Ages under 13 would add the Families policy |
| Trader status (Apple, EU) | Only the account holder can answer. An app without an answer is not shown in the EU |

**Age rating, Apple.** Answer "none" or "no" to all questions except these. By
[Apple's table](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions)
this gives 13+.

| Question | Answer | Why |
|---|---|---|
| Horror/Fear Themes | Frequent | The whole game is body horror |
| Cartoon or Fantasy Violence | Frequent | Eyes and hearts of a god burst, with painted blood |
| Guns or Other Weapons | Infrequent | The iron nail |

**Content rating, Google.** The questionnaire asks similar things in other words. The facts: violence against a fantasy
creature, no human victims, painted blood and gore, frequent horror, no sexual content, no bad language, no drugs, no
gambling, no contact between players.

**Google testing rule.** A personal developer account created after 13 November 2023 must first run a
[closed test](https://support.google.com/googleplay/android-developer/answer/14151465): at least 12 testers for
14 days in a row. Only then can it ask for access to production.

## AI-made art and sound

The art, music and sounds were made with AI models through OpenRouter. This is a reading of the official terms on
25 December 2026, not legal advice. OpenRouter's [terms](https://openrouter.ai/terms) (5.1) leave the rights in the
output to the terms of each model.

| Model | Files | What the terms say |
|---|---|---|
| Nano Banana 3 (Google) | The first 18 pictures, icon, title, splash and store images | [Google Cloud](https://cloud.google.com/terms/service-terms) claims no ownership of the output |
| Seed Audio 1.5 (BytePlus) | `night.ogg`, `danger.ogg` and the first 12 sounds | [BytePlus](https://docs.byteplus.com/en/docs/legal/AI-Services-terms) (2.1): "you own the Output". You must follow the laws on labels for AI content (1.4) |
| Not recorded | `game/art/fx_*.webp` (7 effects), `battle.ogg`, the later 12 sounds, the pictures after the first 18 (with `cards.webp`) | Not known until the model is known |

No ban on commercial use of the output was found for the two known models, and no sentence that expressly allows it.

**What the stores ask.** Google Play's [AI policy](https://support.google.com/googleplay/android-developer/answer/14094294)
is not meant for apps that only show AI-made content and cannot create it. No rule that asks to declare AI-made art was
found in Apple's [review guidelines](https://developer.apple.com/app-store/review/guidelines/). Check the forms again when you fill them in.
