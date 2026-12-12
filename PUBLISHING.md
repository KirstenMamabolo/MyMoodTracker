# Building and publishing MyMoodTracker

| File | What it's for |
| --- | --- |
| `release/MyMoodTracker-1.2.0.apk` | Android app you can install directly or share as a download |
| `release/MyMoodTracker-1.2.0.aab` | Android app bundle to upload to Google Play |
| `store/` | Logo and store images (icon 512, icon 1024, feature graphic, `logo.svg`) |
| `PRIVACY.md` | Privacy policy, required by both app stores |

The app stores everything on the phone, so there's no server to host
before publishing. Store reviewers can create their own account in the app.

Ray is free for everyone by default: people download the on-phone AI
model (1.1 GB) inside the app, so there's no API cost to you. The Claude
option is only used by people who add their own API key. The app runs
on 64-bit phones only (Google Play requires 64-bit anyway).

The on-phone model is Qwen2.5 1.5B Instruct (Apache-2.0 licence), run with
llama.rn (MIT licence). Mention both in the store description or an
"About" page.

## Android

### Build

```powershell
.\build-android.ps1
```

This writes the `.apk` and `.aab` to `release/`. Before building an
update, raise `version` (e.g. `1.2.1`) and `android.versionCode`
(e.g. `4`) in `mobile/app.json`. Google Play rejects an upload whose
versionCode it has already seen.

### Option A: share the APK directly (no store)

1. Put `release/MyMoodTracker-1.2.0.apk` somewhere people can download
   it, e.g. Google Drive (set sharing to "Anyone with the link") or a
   GitHub release.
2. On the phone, open the file and allow "Install unknown apps" for the
   browser or file manager when Android asks.

### Option B: Google Play

1. Create a Google Play developer account at
   https://play.google.com/console (one-time US$25 fee, ID verification).
2. **Create app** → name "MyMoodTracker", type App, Free.
3. **Store listing**: upload `store/play-store-icon-512.png`,
   `store/feature-graphic-1024x500.png` and at least 2 phone screenshots
   (take them on your phone).
4. **App content**:
   - Privacy policy: host `PRIVACY.md` somewhere public (e.g. a GitHub
     repository page) and paste its link.
   - Data safety: check-ins and on-phone AI chats stay on the phone, but
     **if the user adds a Claude API key, data is sent to Anthropic**: messages ("Other in-app
     messages"), mood check-ins and notes ("Health info"), and first name.
     Declare these as shared with a third party for app functionality,
     encrypted in transit, and deletable by the user (Settings → Clear chat
     history, Forget everything, Delete account).
   - Health apps declaration: choose mood/mental wellness tracking. It is
     not a medical device.
   - Notifications: the app asks for notification permission only when
     the user turns on reminders.
5. **Release** → Testing → Closed testing → upload the `.aab`. Google
   Play uses Play App Signing; your key in `mobile/credentials/` becomes the
   "upload key".
6. New personal developer accounts must run a **closed test with at
   least 12 testers for 14 days** before Google allows a production release.
   After that, promote the release to Production.

**Back up `mobile/credentials/`.** Every Play update must be signed with
that upload key.

## iPhone (iOS)

iPhones don't use APK files. iOS apps can only be installed through the
App Store or TestFlight (Apple's beta app), and Apple only builds them on
a Mac. Without a Mac, use Expo's cloud build service (EAS):

1. Join the **Apple Developer Program**: https://developer.apple.com/programs/
   (US$99 per year).
2. Create a free Expo account at https://expo.dev/signup.
3. In PowerShell:
   ```powershell
   cd mobile
   npx eas-cli login
   npx eas-cli build -p ios --profile production
   ```
   Sign in with your Apple ID when it asks. EAS creates the certificates
   for you and builds the app in the cloud.
4. Send it to App Store Connect:
   ```powershell
   npx eas-cli submit -p ios --latest
   ```
5. In App Store Connect (https://appstoreconnect.apple.com):
   - Test it on your own iPhone through **TestFlight**.
   - Fill in the listing. Use `store/app-store-icon-1024.png`, screenshots
     and the privacy policy link. Under App Privacy, declare the data sent to Anthropic when chatting with Ray
     (user content and health info, not linked to identity, not used for tracking).
   - Then **Submit for Review**.

For an update, raise `version` and `ios.buildNumber` in `mobile/app.json`.

## Changing the app ID (only before first publish)

The app ID is `com.kirstenkgomotso.mymoodtracker` (`android.package` and
`ios.bundleIdentifier` in `mobile/app.json`). Once an app is published,
its ID can never change. To change it, do so before your first upload,
then rebuild.

## Changing the logo

The logo is drawn by `mobile/scripts/generate-icons.mjs`. Edit the colours
or shapes there, then run `npm run icons` in `mobile/` and rebuild.
