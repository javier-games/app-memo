<p align="center"> 
  <img src="https://github.com/javier-games/app-memo/blob/7aee97544898cb6218156752bda6733306ada3dc/Documentation.docc/Resources/memo_github_branding-banner.png"/>
</p>

[![Itch.io](https://img.shields.io/badge/itch.io-%23FF0B34.svg?logo=Itch.io&logoColor=white)](https://javier-games.itch.io/memo)

# Memo Decks

Designed to enhance your learning experience by using customizable flash cards. Whether you're learning a new language, studying complex terms, or memorizing facts, Memo Decks provides a simple, user-friendly interface to create, manage, and practice with your own flash card decks.

<p align="center"> 
  <img src="https://github.com/javier-games/app-memo/blob/7aee97544898cb6218156752bda6733306ada3dc/Documentation.docc/Resources/memo_github_branding-screen_shots.png"/>
</p>

## Features

- **Create Decks and Cards**: Organize your study material by creating decks. Each deck can contain multiple cards with customizable "front" and "back" texts, and a name, icon and colour of its own.
- **Add Optional Hints**: Cards can include an optional hint field to provide additional help or a small clue.
- **Practice**: Cards appear one-by-one so you can focus on individual items.
    - **Mark as Correct, Wrong, or Skip**: Correct and wrong both settle a card; skipping sends it to the back of the deck for later, and does not count as an answer.
    - **Session results**: Finishing a deck counts up how many you got right, wrong and skipped, and offers another run. Tap any of the three to see its cards, and tap a card there to edit it without leaving the results. **End** (top left) leaves a run early after asking; the cards you hadn't answered count as skipped. A quiet **Discard Results** at the bottom of the results puts the cards' progress back to where it was before the run.
- **Practice Options**: Four modes to practise in, each shuffled or not, an inverse mode that flips which side asks the question, and a limit so you can drill part of a deck. Each deck has its own. See [Practice Options](#practice-options).
- **Quick Practice**: One button on the deck list deals a short random run from all your decks, or the ones you pick. See [Quick Practice](#quick-practice).
- **Bookmarks**: Mark the cards you want to come back to and practise only those.
- **Audio**: Record audio for either side of a card and for its hints. It plays as each side is shown while practising, or only when you tap, as you choose. See [Card Audio](#card-audio).
- **Progress per Card**: Each card counts consecutive correct answers towards a target. A wrong answer sends it back to zero, so the count reflects what you currently know rather than what you once did.
- **Import and Export Decks**: Import decks from the **Add** menu on the deck list, and share a deck from its **Deck Settings**. Both work in JSON and CSV. **Settings → Decks → Export All Decks** puts every deck in one JSON file. A JSON file exported from Memo can be imported again to update the decks it came from.
- **Repository Sync**: Keep decks in a GitHub repository and push or pull the ones you pick. See [Repository Sync](#repository-sync).
- **AI-Assisted Import**: Turn a text file or a PDF into a deck with Claude or ChatGPT, using your own API key. See [AI-Assisted Import](#ai-assisted-import).
- **Search**: Find a deck or a card from the deck list, or a card from inside its deck. Choosing a card takes you to it, lights it up, and opens it for editing.
- **Reorder**: Long-press and drag to rearrange decks or cards. Card order is what *All Cards* deals with **Shuffle** off.
- **Flexible Study**: Perfect for language learning, memorizing trivia, studying for exams, or any topic that benefits from flash cards.

## Requirements

- iOS 17.0 or later, iPhone
- Xcode 16 or later to build

## Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/javier-games/app-memo
   ```

2. Open the project in Xcode:
   ```bash
   open Memo.xcodeproj
   ```

3. Build and run the project on your iOS simulator or device.

## Usage

1. **Create a Deck**: On the deck list, tap **Add** → **New Deck**, then give it a name, an icon and a colour.
2. **Add Cards to Deck**: Open a deck and tap **Add**. Enter text for both sides, and optionally a hint for each. Both text fields grow to fit, so a term above its reading stays readable while you type it.
3. **Practice a Deck**: Open a deck and tap **Practice**. Tap or drag the card to flip it; swipe it right for correct, left for wrong.
4. **Mark as Correct, Wrong, or Skip**: Correct and wrong both move the deck on. Skipping sends the card to the back and does not move the progress bar — the card is deferred, not answered, so a run cannot end on a skip.
5. **Adjust How You Practise**: Tap the **sliders** button at the top of a deck to open its **Deck Settings**, which hold its name, icon and colour, its practice options, and sharing. See [Practice Options](#practice-options).
6. **Edit a Deck**: Tap the **pencil** button at the top of a deck to change its name, icon or colour.
7. **Edit a Card**: Tap it in the deck, or tap the **pencil** button while practising to fix the card in front of you.
8. **Reorder**: Long-press a deck or a card and drag.
9. **Import Decks**: On the deck list, tap **Add** and choose **JSON** or **CSV**. Pick one file or several. Memo shows what they would add and change before anything is written, and asks about anything that conflicts with an edit of yours — see [Importing a file again](#importing-a-file-again).
10. **Export a Deck**: Open a deck's **Deck Settings** and choose **JSON** or **CSV** under Share.

## Practice Options

Each deck has its own options, in its **Deck Settings** (the **sliders** button
at the top of it), and **Reset Practice Options** puts them back as they
started. They are captured
when a run starts, so changing them mid-run will not reshape a session already
in progress.

| Option | Default | What it does |
| --- | --- | --- |
| **Inverse** | Off | Swaps which side asks and which answers, hints included. |
| **Mode** | All Cards | Which cards are dealt, and in what order — see below. |
| **Shuffle** | On | Deal in a different order each run. |
| **Cards** | All | Practise a slice of the deck rather than all of it. Stored as "no limit" rather than a number, so it keeps meaning across decks of different sizes. |
| **Practice Target** | 10 | Correct answers a card needs before it counts as learned. **0** turns progress tracking off entirely, without discarding progress already recorded. |
| **After a Wrong Answer** | Keep Progress | What a wrong answer does to a card's progress — see [Progress](#progress). |

### Modes

| Mode | Shuffle off | Shuffle on |
| --- | --- | --- |
| **All Cards** | The deck as you arranged it. | The deck, shuffled. |
| **Least Practiced** | Lowest progress first, ties keeping the deck's order. | Lowest progress first, ties shuffled. |
| **Bookmarked** | Only bookmarked cards, in deck order. | Only bookmarked cards, shuffled. |
| **Review** | Only learned cards whose progress has dropped since, most faded first. | The same, ties shuffled. |

*Least Practiced* puts the cards you keep getting wrong — and the ones you have
never seen — ahead of the ones you have already learned. Combined with
**Cards**, it gives you "the twenty I am worst at". With **Practice Target** set
to 0 every card sits at zero progress, so it deals the deck as if it were All
Cards.

*Review* deals the cards the [Review Schedule](#review-schedule) has faded (and
any other learned card a wrong answer has pulled below the target).

Versions before the **Shuffle** switch had *Random*, *In Order* and *Least
Practiced, Shuffled* as modes of their own; saved options carry over as the
matching mode and switch.

### Bookmarks

Bookmark a card by swiping it to the right in the deck, with the **Bookmarked**
switch in the card editor, or with the **Bookmark** button under the card while practising it.
**Bookmarked** mode then deals only those cards. A deck with no bookmarks is
practised in another mode instead, **All Cards** unless you pick a different one
under **Settings → Decks → When a Mode Has No Cards**; that choice applies to every deck,
and to Review mode when there is nothing to review.

### Progress

A card's progress goes up by one for each correct answer, up to the Practice
Target. What a wrong answer does is the deck's **After a Wrong Answer** option:
**Keep Progress** (the default) changes nothing, **Lose One** takes one correct
answer back, and **Back to Zero** starts the card again.

During a run you can overrule this for a single card by **holding** a button:
holding **correct** offers **Mark as Learned**, which takes the card straight
to the target, and holding **incorrect** offers the two wrong-answer behaviours
the deck is not set to. While practising, the card's progress shows under it,
such as **3/10**, turning green with a tick once the card is learned. Where an option would change nothing — the card is
already at zero, already at the target, or the deck's target is 0 — the menu
says so instead. The deck list shows each card's standing
— grey while short of the target, green once reached. If you have already
practised a card elsewhere, you can set its count by hand in the card editor.

### Review Schedule

Once a card reaches its target for the first time, its **Review Schedule**
starts: its progress slowly goes down again, so cards you have not seen for a
while come back up in **Least Practiced**. The default steps, one after
another from the day the card was learned:

| Every | Progress | For |
|---|---|---|
| week | −1 | 4 weeks |
| month | −1 | 6 months |
| year | −1 | 2 years |

A period in which you answered the card takes nothing off. Edit the steps in
**Settings → Practice → Review Schedule**: each one lowers progress by any
amount or back to zero. Each card can turn its schedule off, or restart it
from today, in the card editor, which also shows when the card was last
answered and what happens next. These dates live in the app and iCloud only,
not in exported JSON.

### Quick Practice

**Quick Practice** at the bottom of the deck list starts a run drawn from
several decks at once: 10 cards, picked at random by default. Each card keeps
its own deck's colour.

Its options are in **Settings → Practice → Quick Practice**: which decks it
draws from (**All Decks** by default, which includes decks added later), how
many cards it deals, the **Mode** (any of the [modes](#modes); **In Order**
goes deck by deck in the order of your deck list), **Inverse**, the **Practice Target**, and **After a Wrong
Answer**. These apply to quick runs only; each deck's own options are
unchanged. Like the other settings, they sync through iCloud.

## Card Audio

Each card can carry four recordings: its front, its back, and each hint. In the
card editor, the button at the end of each field's row records for it (a red dot when there is
nothing yet). Once recorded it plays the clip, and holding it offers **Record
Again** and **Remove**. Clips are recorded as AAC, mono, at speech quality, and
stop on their own at 30 seconds.

While practising, a side with audio shows a button in the card's corner, with
a ring that fills as the clip plays: tap it to stop, or to hear it again. A
recorded hint gets its own **Hint** button under the card. Only one clip plays
at a time: turning the card, playing the hint and moving to the next card each
stop whatever was playing.

**Settings → Practice → Audio** decides when audio plays by itself:

| Mode | What happens |
| --- | --- |
| **Automatic** (default) | Each side plays its audio as it is shown. |
| **Manual** | Audio plays only when you tap a play button. |
| **Automatic with Headphones** | Automatic while headphones are connected, manual when they are not. |

Audio that plays by itself is silenced by the silent switch; audio you start
with a button is not. Either way, music or anything else playing on the phone
carries on at full volume.

Recordings sync through iCloud with the cards they belong to, and travel in
exports as described under [Packages](#packages). Repository sync carries
them too: see [Repository Sync](#repository-sync).

## File Formats

Decks are exported to JSON in the following structure:

```json
{
  "deckList": [
    {
      "id": "6F1C2B3A-9D4E-4F5A-8B6C-7D8E9F0A1B2C",
      "modifiedAt": "2026-10-08T09:30:00.000Z",
      "name": "Food",
      "icon": "🥩",
      "color": "253,251,102,255",
      "cardList": [
        {
          "id": "0A1B2C3D-4E5F-4A6B-8C7D-9E0F1A2B3C4D",
          "modifiedAt": "2026-10-08T09:30:00.000Z",
          "frontText": "Tea",
          "frontHintText": "",
          "backText": "お茶",
          "backHintText": "「お」ちゃ"
        },
        {
          "frontText": "Sushi",
          "frontHintText": "",
          "backText": "お寿司",
          "backHintText": "🍣"
        }
      ]
    }
  ]
}
```

Everything except `cardList` is optional, so a hand-written file needs only what
you care about. Cards with no front or no back are skipped, and the import
summary says how many were left out. A file may hold any number of decks, and
several files can be picked at once.

### Packages

A deck with recordings can be shared as **JSON and Audio**, from its Deck
Settings, or every deck at once with **Export All with Audio** in Settings →
Decks. Either makes a zip:

```
Verbs.zip
├── Verbs.json
└── audio/
    └── 0A1B2C3D-4E5F-4A6B-8C7D-9E0F1A2B3C4D.m4a
```

The JSON is the ordinary format plus one reference per recording on each card:
`frontAudio`, `frontHintAudio`, `backAudio` and `backHintAudio`, each a path
relative to the JSON file, such as `"frontAudio": "audio/0A1B….m4a"`.
Recordings are AAC (`.m4a`); MP3, AAC, WAV and CAF files are accepted on
import, up to 5 MB each. A plain JSON export leaves the references out, and a
plain JSON import ignores any it finds, since there is no audio to go with
them.

Import a package with **Add → Import → JSON and Audio**. It follows the same
rules as any other import, and for recordings: a card that has none in a slot
gets the package's, and a recording already on a card is never replaced or
removed.

### Backup

**Settings → Decks → Back Up Everything** saves a package (zip) like the
one above, plus everything practising has left on the decks: each card's
progress, bookmark and Review Schedule dates, and each deck's practice
options. Exports for sharing leave all of that out. Importing a backup into
an empty library brings it all back. The app-wide settings (Review Schedule
intervals, Quick Practice, the fallback mode) are not in it.

### Importing a file again

`id` and `modifiedAt` are what make a file an update rather than a copy. Memo
writes both on export; a file without them always imports as new decks.

A deck whose `id` matches one in your library updates that deck:

- Cards in the file that the deck does not have are added.
- A card that differs, where the file's `modifiedAt` is newer, is updated.
- A card that differs, where the file is **not** newer, is a conflict: you
  changed it here after the file was made, or the file was edited without its
  date being moved. Memo shows your version and the file's side by side and
  asks. **Overwrite** takes the file's, **Don't Apply** keeps yours; the rest
  of the import goes ahead either way.
- The deck's own name, icon and colour are compared the same way.
- Nothing is ever deleted: a card missing from the file stays.

Practice progress and bookmarks are not in the file and are never changed by an
import.

### CSV

CSV has nowhere to record a deck's name, icon or colour, so the **file name
becomes the deck name** — a CSV export is named after its deck, and a CSV import
names the new deck after the file. The columns are:

```csv
front,frontHint,back,backHint
Tea,a hot drink,Té,
"a, b",,"say ""hi""",
```

The header row is optional, and short rows are padded, so a plain two-column
file imports fine.

## AI-Assisted Import

Memo can hand a file to an AI model and turn the answer into decks. It works
with Claude (Anthropic) and ChatGPT (OpenAI), and uses **your own API key**:
neither company lets another app sign in to a Claude or ChatGPT subscription,
so a key is the only way to connect.

1. Open **Settings → AI Connection** (the gear on the deck list), choose the assistant, paste
   an API key and tap **Connect**. The key is checked against the service
   before it is saved, and is kept in the device's Keychain.
2. In the **Add** menu, the **AI Assisted** section offers **Text File** (plain
   text, CSV, JSON, Markdown…) and **PDF**. Until a tool is connected it shows
   **Connect an AI Tool…** instead, which opens Settings.
3. Pick the file and, if you like, add instructions of your own — "only chapter
   2", "answers in Spanish". They are added to Memo's instructions, never used
   in place of them.
4. Memo shows the decks and card counts it got back. Nothing is added to your
   library until you confirm.

The model is asked to answer in the JSON format above, and its answer goes
through the same importer as a file you picked yourself, so the same rules
apply: cards with no front or no back are skipped, and the decks always arrive
as new ones.

**Using this costs money.** The file is sent to the service you connected,
which charges your API account for every request, separately from any Claude or
ChatGPT subscription. Settings and the import screen both say so. Text files are limited to 1 MB and PDFs to 20 MB; a larger file is
refused, not trimmed.

## Repository Sync

Decks can be kept in a GitHub repository and pushed or pulled when you choose.
This is separate from iCloud: iCloud keeps your own devices the same without
being asked, while a repository is a copy you update on purpose, can edit by
hand, and can share.

1. In **Settings → Sync**, under GitHub Repository, tap **Sign In with GitHub**. Memo shows a
   code; you enter it on github.com and approve. Memo never sees your password.
   The access it is given is kept in iCloud Keychain, so signing in once covers
   all your devices, and signing out signs them all out.
2. Choose the repository. An empty one is set up the first time it is opened.
3. Choose the layout with **One File for All Decks**: on, every deck lives in
   `Memo Decks.json`; off, each deck has a file of its own, named after it.
4. The **Repository** button on the deck list then compares the two sides.
   Each deck is one of: not in the repository yet, not on this device, up to
   date, or different. Tick the ones you want and tap **Pull** or **Push**.

Pulling goes through the same review as importing a file, so an edit of yours
is never replaced without being shown first. Pushing writes your version; if
the repository changed since it was read, the push is refused and you are asked
to refresh.

Decks are matched by the `id` inside the files, not by file name, so files can
be renamed in the repository. A deck found in more than one file is reported
and left alone until one copy is removed, since there is no telling which is
the right one. Practice progress, bookmarks and practice options are never
pushed.

Recordings travel with their decks, laid out as in a [package](#packages): an
`audio/` folder of files named by each recording's id, and a reference to each
on its card. A push uploads only the recordings the repository does not have
yet, before the deck file that refers to them. A pull downloads only the ones a
card here is missing, and never replaces a recording already on a card. A deck
counts as different when a recording is on one side and not the other.

The feature appears only in a build with `gitHubClientID` set in
`Memo/Shared/AppConfiguration.swift`: the client ID of a GitHub OAuth app with
the device flow enabled.

## iCloud Sync

Decks are stored in SwiftData and replicated across your devices through
CloudKit, in the private database of the iCloud account signed in on the
device. There is nothing to switch on: with an account signed in the decks
sync, and with none they stay on the device until one is. **Settings → Sync**
shows the account, whether a sync is running, when the last one finished, and the error
if it failed.

What is synced stays in your own private iCloud, which only you can open: it is
not shared with the developer or with anyone else.

Settings follow you as well. A deck's practice options, bookmarks and card
progress are part of the decks and sync with them. The app-wide settings — the
mode used for a deck with no bookmarks, and which AI assistant and model are
chosen — travel through iCloud's key-value store, and the GitHub sign-in
through iCloud Keychain. The one thing that never leaves a device is the AI API
key, which stays in that device's Keychain, so each device connects with its
own.

The data model has the shape CloudKit requires: a default on every property,
optional relationships with inverses, no unique constraints, explicit sort
indices.

### What sync depends on

1. `isCloudSyncAvailable` is `true` in `Memo/Shared/AppConfiguration.swift`.
2. The **Memo** target is signed with `Memo/Memo.entitlements` (iCloud with
   CloudKit, key-value storage and the container `iCloud.com.javier.memo`,
   plus Push Notifications) and declares the remote-notification background mode. The
   container identifier is independent of the bundle identifier and should not
   be changed to follow it.
3. In the Apple developer portal, the App ID has **iCloud** (with that
   container assigned) and **Push Notifications** enabled. This needs a paid
   Apple Developer Program membership; with a free personal team, set the flag
   to `false` and remove `CODE_SIGN_ENTITLEMENTS` from the target, or the build
   will not sign.
4. The CloudKit schema is deployed to production; see below.

With the flag `false` the app stays on-device and Settings says nothing about iCloud.

### Checking whether sync is working

Sync needs two devices signed in to the *same* iCloud account, and is not
instant. Filter Console on the subsystem matching the target's bundle
identifier (the app derives it from there); the app reports its store mode and
account status at launch. With an account signed in:

```
[<bundle-id>:Persistence] Opened store with CloudKit configuration.
[<bundle-id>:Sync] iCloud account status: Signed in to iCloud
```

The first line only reports how the store was *configured*. SwiftData opens a
CloudKit-backed store even with no entitlement and no account and simply never
replicates — the `Sync` line is the one that tells you whether replication can
actually happen.

### The CloudKit schema

CloudKit keeps separate development and production schemas, and TestFlight and
App Store builds only ever use production. The record types are created in the
development schema the first time a development build saves a deck and a card
while signed in to iCloud. They then have to be copied across with **Deploy
Schema Changes** in the [CloudKit Console](https://icloud.developer.apple.com).
Until that is done, a TestFlight build keeps working on-device but replicates
nothing.

## Project Structure

```
Memo/
├── AI/           the AI services, the prompt, and AI-assisted import
├── Models/       Deck and Card, the SwiftData models
├── Persistence/  the store, its CloudKit configuration, the one-time migration
├── Practice/     the practice rules, the session, and the screens that use them
├── Repository/   GitHub sign-in, and the rules for pushing and pulling decks
├── Settings/     the app-wide settings: decks, the AI connection, iCloud status
├── Transfer/     the JSON and CSV file formats, import and export
└── Shared/       small pieces used in more than one place
```

The practice rules — modes, the card limit, which side asks, how progress is
recorded — are plain values with no SwiftUI and no storage, kept apart from the
views that show them and the store that persists them. Adding a rule means
adding it to `PracticeSettings` and, if it affects ordering, to
`PracticePlanner`; the options panel builds itself from `PracticeMode.allCases`.

## Tests

```bash
xcodebuild test -project Memo.xcodeproj -scheme Memo \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

Unit tests cover the practice session, the settings and planner, per-card
progress, reordering, and the file formats — including the legacy
`UserDefaults` migration against the exact JSON documented above. UI tests cover
launch and deck creation.

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.
