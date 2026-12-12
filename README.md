# MyMoodTracker

A mood tracker phone app for Android and iPhone. Accounts and check-ins
are stored **on the phone itself**, so the app works straight after it's
installed. There's no server to set up and no server address to type in.

```
MyMoodTracker/
  mobile/   The phone app (Expo / React Native)
  store/    Logo and app store images
  release/  Built Android apps (.apk to install, .aab for Google Play)
  server/   Optional API server, not used by the app right now (see below)
```

## What it does

- Create an account and sign in (the password is stored as a salted hash)
- Daily check-in: pick a mood from 1 to 5, add tags (Sleep, Study, Work…) and a note
- **Ray, the AI companion:** a warm chat companion that knows your recent check-ins and
  suggests practical next steps. **Free:** by default Ray runs a small open-source AI model
  (Qwen2.5 1.5B Instruct) on the phone itself: private, offline, no account or key needed.
  Optionally, add your own Claude API key for deeper replies and memory
- **Reminders that work on your watch:** pick times of day (morning, midday, afternoon,
  evening, night). Each reminder has Low / Okay / Good buttons, so you can check in from the
  notification on your phone or on a paired Wear OS, Galaxy Watch or Apple Watch
- History: see past check-ins and delete them
- Stats: average mood, day streak, last 7 days chart, mood breakdown
- Delete account: removes the account and all its check-ins (required by the app stores)
- Shows South African helplines (SADAG) after a low check-in and in Settings
- Several people can have their own account on the same phone

Data lives in a SQLite database inside the app, and uninstalling the app deletes it.
Nothing leaves the phone, including chats with Ray on the free on-phone AI. Only if you add
a Claude API key are your messages, recent check-ins and Ray's memories sent to Anthropic
to write replies (see [PRIVACY.md](PRIVACY.md)).

## Set up Ray

**Free (default):** open the Ray tab and tap **Download free AI** (about 1.1 GB, once,
on Wi-Fi). After that Ray works offline and nothing you say leaves the phone. It needs a
64-bit phone with about 4 GB of RAM or more; on older phones replies are slower.

**Optional, smarter:** create an API key at https://console.anthropic.com/settings/keys,
then paste it in **Settings → Optional: smarter replies with Claude**. Ray then uses
`claude-opus-5-5` (usage is billed by Anthropic) and can remember things about you.

## Install the app

Copy `release/MyMoodTracker-1.2.0.apk` to an Android phone (or share it as a
download link), open it, and allow "Install unknown apps" when Android asks.

## Build the app

```powershell
.\build-android.ps1
```

This writes the `.apk` and `.aab` to `release/`. See
[PUBLISHING.md](PUBLISHING.md) for Google Play, the App Store and iPhone builds.

## Work on the app

```bash
cd mobile
npm install
npm start
```

Scan the QR code with **Expo Go** on your phone to try changes live.
Run `npm run typecheck` to check for mistakes.

## The optional server (`server/`)

The `server/` folder holds a self-hosted API server (Node.js + SQLite).
The app doesn't use it right now. It's kept so the app can later sync data
between phones or keep it safe when a phone is lost. To try it, run
`cd server`, then `npm start`. Run its tests with `npm test`.
