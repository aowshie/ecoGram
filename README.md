<p align="center">
  <img src="Branding/Icon/readme.svg" width="128" height="128" alt="ecoGram">
</p>

<h1 align="center">ecoGram</h1>

<p align="center">
  Telegram for iOS built on <a href="https://github.com/TelegramMessenger/Telegram-iOS">Telegram's own releases</a>, with <a href="https://github.com/AyuGram">AyuGram</a> features
</p>

<p align="center">
  <a href="../../releases">Download</a> · <a href="https://t.me/ecoGramiOS">Channel</a> · <a href="#install">Install</a> · <a href="#build">Build</a>
</p>

---

> ecoGram is now built on Telegram's release tags. The Swiftgram-based version stays in the [`swift`](../../tree/swift) branch and is no longer developed.

## Features

<img src="Branding/Readme/ayugram.svg" width="16" height="16"> AyuGram &nbsp; <img src="Branding/Readme/swiftgram.png" width="16" height="16"> Inspired by Swiftgram &nbsp; <img src="Branding/Readme/ecogram.svg" width="16" height="16"> ecoGram

Every setting lives in one ecoGram screen, grouped by category, each showing how many of its options are on. A search in its navigation bar finds any of them.

### <img src="Branding/Readme/ayugram.svg" width="20" height="20"> Spy essentials

AyuGram

- Ghost Mode is marked as removed in Settings. This branch contains no Ghost Mode implementation.
- Deleted messages stay in the chat, marked as deleted, in secret chats too
- Edit history of edited messages, for channels optional, for groups with exceptions
- One-time and self-destructing photos and videos are kept and can be reopened

ecoGram

- Protected chats: screenshots, copying text and saving media where content is restricted
- Forward from protected chats as a Shot image

### <img src="Branding/Readme/ecogram.svg" width="20" height="20"> Appearance

- Liquid Glass: turn it off on iOS 26 and later, for the look ecoGram has on iOS 18
- Profile: Dynamic Island animation on any iPhone, hidden profile suggestions
- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Profile details: profile ID, data center, registration and creation dates, phone hidden in Settings, account color saturation with a live preview
- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Tabs: hide the tab bar, Contacts and Calls tabs, tab names, search button, wide tab bar
- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Chat folders: folders at the bottom, hide or rename "All Chats", compact names, open the last folder
- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Chat list: swipe actions
- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Stories: hide stories
- Badges: ecoGram badges for the developer, the official channel and the first 30 users, AyuGram badges, whose to show and in what order, in chats, profiles and the chat header
- Experiments: Telegram's Profile v2 and its Dynamic Island effect next to ecoGram's

### <img src="Branding/Readme/ecogram.svg" width="20" height="20"> Integrations

- Streaks: a fire after the name with the days in a row you and a friend both wrote, in the chat list, the chat header and profiles. The fire changes color as the streak grows and turns grey when it is about to end. Tap it in a profile to see the other colors
- MadGram: accounts people linked in [MadGram](https://mad.tg) (Steam, GitHub, Spotify and more) in their profiles, off until turned on

### <img src="Branding/Readme/ecogram.svg" width="20" height="20"> Chat

- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Selection bar and message menu: choose and reorder their buttons, Save to Cloud, Hide Sender Names, Select from Author, Restrict, JSON
- Shot: share messages as an image with its own theme, tails, reactions, edited marks, sides, hidden names, photos and badges, up to 100 messages
- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Messages: seconds in timestamps, double-tap to edit, wide channel posts, compact reactions, deletion effect, "Send as" button, voice button, send with Return, channel bottom panel, pull to the next channel or topic

### <img src="Branding/Readme/ecogram.svg" width="20" height="20"> Media

- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Photos: quality of sent photos and stories, HD photos by default, also when sharing from other apps and for live photos
- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Stickers and emoji: sticker size, sticker time, emoji tab first, standard emoji first
- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Round videos: start with the rear camera, or send a video from the gallery as one
- Voice messages from an audio file or a video
- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Viewer: photos, videos and GIFs in one gallery, video controls at the bottom, swipe for Picture in Picture
- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Camera in the gallery and its live preview, each on its own

### <img src="Branding/Readme/ecogram.svg" width="20" height="20"> Translation

- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Service: Telegram, Google or the system translator
- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Quick translate button on messages
- Translate whole chats without Premium

### <img src="Branding/Readme/ecogram.svg" width="20" height="20"> Voice and calls

- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Voice-to-text by Telegram or on the device, without Premium
- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Always record with the device microphone
- Calls over TCP

### <img src="Branding/Readme/ecogram.svg" width="20" height="20"> Confirmations

- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Ask before audio and video calls

### <img src="Branding/Readme/ecogram.svg" width="20" height="20"> Notifications

- Push notifications through APNs
- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Hide the account name in notifications

### <img src="Branding/Readme/ecogram.svg" width="20" height="20"> Data and Storage

- Streaks in Storage Usage, never selected at first, so clearing the cache keeps them
- ecoGram Usage: what deleted messages, their media, disappearing media and edit history take up, per chat, cleared like Telegram's cache
- Open what was saved as a regular chat, for one chat or all of them, and search it by words or by person
- Delete saved data older than a chosen period, or on every launch
- <img src="Branding/Readme/swiftgram.png" width="14" height="14"> Upload and download boost

## Privacy

No analytics. Message history stays on the device.

The only ecoGram server is `api.ecogram.cc`. It serves the public badge list, and the app sends it your Telegram ID to hand out the early user badge until the server answers. Streaks are counted on the device from your chat history. MadGram integrations, when turned on, sign in to MadGram's server through its Telegram bot. AyuGram badges come from the AyuGram server, or exteraGram's as a fallback. Turning a badge source off stops its requests. The Google translator is used only when it is chosen as the translation service.

## Install

Download the IPA from [releases](../../releases) and sign it with SideStore, AltStore, Sideloadly, Feather or ESign.

## Build

GitHub Actions: run the `Build` workflow with the `TELEGRAM_API_ID` and `TELEGRAM_API_HASH` secrets set. `upstream.json` pins the newest `release-*` tag of Telegram-iOS.

Locally, on a Mac with Python 3.11+, `librsvg` (`brew install librsvg`) and the Xcode version from Telegram's `versions.json`:

```bash
python -m Tools.ecogram prepare
```

```bash
TELEGRAM_API_ID=… TELEGRAM_API_HASH=… python -m Tools.ecogram build
```

For the iOS Simulator, on an Apple silicon Mac:

```bash
TELEGRAM_API_ID=… TELEGRAM_API_HASH=… python -m Tools.ecogram simulator
```

Editing patches: check out the pinned Telegram release with patches applied, commit changes there, then write them back to `Patches/`.

```bash
python -m Tools.ecogram sync
```

```bash
python -m Tools.ecogram export
```

## Structure

| Path | |
| --- | --- |
| `EcoGram/Ayu/` | AyuGram features |
| `EcoGram/Settings/` | ecoGram settings |
| `EcoGram/Preferences/` | Preferences |
| `EcoGram/ContextMenu/` | Message menu |
| `EcoGram/Badges/` | ecoGram badges |
| `EcoGram/Strings/` | Strings: en, ru, ja |
| `Patches/` | Telegram patches |
| `Branding/` | Icons and names |
| `Tools/ecogram/` | Build tooling |

## Credits

[Telegram](https://github.com/TelegramMessenger/Telegram-iOS), [AyuGram](https://github.com/AyuGram/AyuGramDesktop), and [Swiftgram](https://github.com/Swiftgram/Telegram-iOS), whose features inspired ecoGram's own.

## License

GPL-2.0. AyuGram badges and logo are from AyuGram Desktop (GPL-3.0).
