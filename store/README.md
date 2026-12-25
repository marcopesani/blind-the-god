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

**Android upload key.** Run this outside the repository folder, on a computer with Java. It asks for a password.
Keep the file and the password in a password manager.

```sh
keytool -genkeypair -keystore blind-the-god-upload.keystore -alias upload \
  -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=Blind the God"
base64 < blind-the-god-upload.keystore   # copy the output into ANDROID_KEYSTORE_BASE64
```

The alias must be `upload`. If you lose this key,
[Google can reset it](https://support.google.com/googleplay/android-developer/answer/9842756).

The Apple secrets are not here. They belong in two environments: see [Protection](#protection-ios) and
[Signing](#signing-ios).

**App records.** Register the app ID under
[Identifiers](https://developer.apple.com/account/resources/identifiers/list), then create the app in App Store Connect
(it asks for that ID, a name and an SKU, which is any code of your own). Create the app in
[Play Console](https://play.google.com/console) too.

## Release on iOS

| Trigger | What happens | Changes at Apple |
|---|---|---|
| Push to any branch, pull requests from this repository | CI: tests, debug builds, an unsigned iOS archive, tests of the release scripts | None. CI has no secrets |
| Pull request from a fork | Nothing | None |
| Actions > Release > Run workflow | Tests and an unsigned archive. With "sign": also the signed app, as a file on the run page | None |
| Push of a version tag, `v0.1.0` | The same, and with the variable `AUTO_RELEASE` set to `true`: signed, validated, uploaded to TestFlight | One new build |
| Actions > TestFlight > Run workflow | Takes one signed app from an earlier Release run. Apple validates it. With "upload": it is uploaded | None, or one new build |

Google Play is postponed. The Android job of the Release workflow is as it was, and runs only when it is chosen by hand.

Nothing here sends the game to App Review, changes the draft of a version, or publishes it. Do that by hand in App Store
Connect.

**The normal release.** Raise `config/version` in `project.godot`, merge it, then push the tag:

```sh
git switch main && git pull
git tag v0.2.0 && git push origin v0.2.0
```

The run stops when the tag and `config/version` differ, when the commit is not on `main`, when a test fails, or when a
[protection](#protection-ios) is missing. Before it signs and before it uploads, GitHub waits for the approval of the reviewer.

**Numbers.** Players see `config/version`. The build number is the run number and the attempt: `7.1`, and `7.2` after "Re-run all
jobs". It only grows, as long as `release.yml` keeps its name.

**Who gets a build.** Each uploaded build goes at once to the internal TestFlight groups with automatic distribution. The
upload stops unless every such group has exactly one tester, with the email in the secret `TESTFLIGHT_TESTER`. It also stops when a group has people
from outside the team, or when an answer from Apple is incomplete or has a second page. Groups without automatic distribution get a build only by hand.

The workflow looks three times: before the validation, just before the upload, and after it. **It cannot lock the groups.** Somebody with
access to App Store Connect can add a tester between two looks, or later, and that tester can then install the builds that are already there. When
the last look fails, the build is already at Apple: open it in App Store Connect and choose "Expire Build".

**The same file.** The signed app is saved once. The TestFlight workflow downloads that file, checks its app ID, number, signature and
certificate, prints its SHA-256, and uploads it. It never signs again.

**Which run it accepts.** The name `main` or `v0.1.0` does not prove that a run can be trusted. Before the approval, `check_source.sh` asks GitHub, and stops
unless all of this is true: the run is from `release.yml` in this repository, by a version tag or by hand; its number fits the build; its commit is on `main`; it
started after the last change of the environments and the rulesets; it has exactly one file with that number, made while a successful signing job of the same commit was
running; and the owner approved the environment `app-store-sign` as many times as a signing job ran. An approval of the upload does not count. So a
build from before the protections, or from an older workflow without the approval, is never uploaded. After a change of a protection, make a new build.

GitHub does not store the attempt or the time of an approval, so the workflow compares only the number of approvals with the number of signings. The link between the file and
its signing job uses the times that GitHub stores.

### When something fails

| What failed | What to do |
|---|---|
| Tests, tag or version | Nothing was signed. Fix it on `main`. Delete the tag, and push it again on the new commit |
| A download (Godot, runner) | "Re-run failed jobs" |
| Protection | A setting on GitHub is missing. The message names it |
| Signing | Nothing reached Apple. The message says which file ended or does not fit |
| Validation by Apple | Nothing was uploaded. Fix the cause, then make a new build |
| Upload, no answer from Apple | "Re-run failed jobs". It sends the same file with the same number. If Apple has it already, nothing is sent |
| "The build is not ready (PROCESSING)" | Apple is still working. Wait for its email, then "Re-run failed jobs" |
| "Someone else than the approved tester" | Correct the group in App Store Connect, or the secret. If the build was uploaded already, expire it |
| "Apple's answer about this build is not clear" | Look at the build in App Store Connect. Nothing was sent, or, after an upload, the build is there but its state is unknown |
| "Apple refused this build" | That number is used up. "Re-run all jobs" makes a new build with a new number |
| The tag run cannot be saved | Actions > Release on the tag, with "sign". Then Actions > TestFlight on `main`, with the number of that run |

To stop a build that is already in TestFlight, open it in App Store Connect and choose "Expire Build". An upload cannot be deleted.

**Later.** From April 2027, Apple asks for the iOS 27 SDK. The runner `macos-26` has Xcode 26, so `runs-on` has to change before that.

## Signing, iOS

The Release workflow signs with a certificate and a profile that a person made. It has no Apple key while it signs, and does not
use `-allowProvisioningUpdates`, so it cannot make, renew or delete anything in the Apple account. When a file ends, it stops.

Before, it used Apple's cloud certificate. That needs `-allowProvisioningUpdates`: each run made a new provisioning profile,
and Apple [makes a new certificate](https://developer.apple.com/help/account/certificates/cloud-managed-certificates/) at the first
signing in the last 90 days of the old one. That cannot be turned off.

**Files to make once a year** (Account Holder or Admin, on a Mac):

1. In Keychain Access, [make a certificate request](https://developer.apple.com/help/account/certificates/create-a-certificate-signing-request/).
   The private key stays in the keychain.
2. In [Certificates](https://developer.apple.com/account/resources/certificates/list), add an **Apple Distribution** certificate with it.
   Download and open it.
3. In [Profiles](https://developer.apple.com/account/resources/profiles/list), add an **App Store Connect** profile for the app ID, with that
   certificate. Download it.
4. In Keychain Access > My Certificates, export the certificate with its key as a `.p12` file, with a long random password. Keep
   it in a password manager.
5. Put the SHA-1 fingerprint of the certificate (Get Info, at the bottom) in `.github/release/certificates.txt`, by pull request.
6. Add the three secrets to the environment `app-store-sign`:

| Name | Value |
|---|---|
| `IOS_CERTIFICATE_P12` | `base64 < certificate.p12` |
| `IOS_CERTIFICATE_PASSWORD` | The password of that file |
| `IOS_PROFILE` | `base64 < profile.mobileprovision` |

**What this costs.** The private key now exists as a file, on GitHub and in the password manager. With Apple's cloud certificate it never left Apple.
Who has it can sign apps as this team, but cannot upload them without the App Store Connect key. If it leaks, revoke the
certificate: apps in the store keep working, but builds that were not yet sent to App Review can become invalid. Both files end after a year.

## Protection, iOS

Checks inside a workflow stop mistakes. They do not stop a person or a program that can push to this repository, because it can
change the workflow, and the check with it. Only the settings on GitHub do. **The workflow cannot turn them on.** Its first job reads them, and
signing and uploading stay off when one is missing, weaker than here, or not readable.

| Setting | Exact value |
|---|---|
| Two environments, `app-store-sign` and `app-store` | The first for the signature, the second for the upload. The next three lines are for both |
| Required reviewers | Only the owner of the repository. "Prevent self-review" off, or the only reviewer cannot approve |
| Administrators | "Allow administrators to bypass configured protection rules" off |
| Deployment branches and tags | "Selected branches and tags": the branch `main` and the tag `v*`, nothing else |
| Apple secrets | The signing files only in `app-store-sign`, the App Store Connect key only in `app-store`. None in the repository |
| One active ruleset for branches, on `main`, without exclusions | Require a pull request with 1 approval, dismiss old approvals after a push, and require approval of the last push. Require the checks `test`, `android` and `ios`, each with the source GitHub Actions. Block force pushes. Restrict deletions. Bypass list empty |
| One active ruleset for tags, on `v*`, without exclusions | Restrict creations, updates and deletions. Bypass list: only the role "Repository admin" |

**How the environment keeps the secrets away.** GitHub, not the workflow, compares the ref of the run with the allowed refs, and gives the secrets only to a job that
names the environment, after the approval. A run on another branch or from a pull request (`refs/pull/...`) fails before its job starts,
whatever its workflow says. The limit: a run on `main` or on a tag `v*` has the right ref, whatever its code does. That is why `main` and the tags need their own rules,
and why the reviewer has to look at the commit.

**After you make or change a ruleset**, run Release with "sign" once. It stops, and prints the ID and the time of the last change. Read
the bypass list on GitHub, then add that line to `.github/release/rulesets.txt` by pull request. GitHub
[shows the bypass list](https://docs.github.com/en/rest/repos/rules#get-a-repository-ruleset) only to those who can edit the ruleset, so the
workflow cannot check it.

**Who writes and who approves.** GitHub
[does not let authors approve their own pull requests](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/reviewing-changes-in-pull-requests/approving-a-pull-request-with-required-reviews),
and this ruleset also refuses the approval of the person who pushed last. So automation needs its own identity: a
[machine account](https://docs.github.com/en/site-policy/github-terms/github-terms-of-service#3-account-requirements) that is only a collaborator, opens the pull
requests and pushes. The owner approves them, and no automation may act with the account of the owner. Do not lower the approvals to 0 and
do not add a bypass to get around this: both also open the way for a program that acts as the owner.

What stays open:

- The approval is the real lock. The settings can change after the check, and an administrator can change all of them.
- A program that acts as the owner has the bypass for administrators, so the tag ruleset does not stop it. It still needs the approval.
- GitHub [accepts an approval](https://docs.github.com/en/rest/actions/workflow-runs#review-pending-deployments-for-a-workflow-run) from a program that acts
  as the reviewer, when its token has "Deployments: write", or the scope `repo` for older tokens. So the approval is only a barrier against
  programs without them. A program that uses a browser with the owner logged in can approve too.
- With "Administration: write" a program can change the rules, and with "Environments: write" the secrets. Do not give these to an automation either.
- The documentation does not say if a change of only the bypass list also changes the time of a ruleset.
- Before you approve, look at the commit and at the changes in `.github/`.

Secrets in the environment `app-store`:

| Name | Value |
|---|---|
| `TESTFLIGHT_TESTER` | The email of the only person who may get builds, as App Store Connect shows it in the TestFlight group |
| `APP_STORE_CONNECT_KEY` | The whole text of the `.p8` file of a team key, from [Users and Access > Integrations](https://appstoreconnect.apple.com/access/integrations/api) |
| `APP_STORE_CONNECT_KEY_ID` | The Key ID next to that key |
| `APP_STORE_CONNECT_ISSUER_ID` | The Issuer ID above the list of keys |

The key only validates, uploads and reads, so it does not need the Admin role any more. Apple
[lists](https://developer.apple.com/help/account/access/roles/) App Manager and Developer as roles that can upload builds. A key with
one of them was not tested here: the workflow also reads the TestFlight groups.

**To test the locks:** `ruby .github/release/test_gates.rb`, and on a Mac `ruby .github/release/test_signing.rb`. Both use fake
files and a fake Apple. CI runs them on each push.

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
