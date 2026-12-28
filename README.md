# RAM STORE | رام‌استور

A private Android app catalog for applications created by the owner. There is no public developer submission or user account system.

- `mobile/`: Flutter Android application with in-app APK download progress and Android installer handoff.
- `catalog/apps.json`: public app catalog served directly from GitHub Raw.
- APK files are hosted as assets in GitHub Releases. They are not stored on the web hosting account.
- The PHP files under `server/` are optional legacy hosting components and are not required by the mobile app.

## Publishing an app

1. Build the target Android APK.
2. Create a GitHub Release and attach the APK as a release asset.
3. Edit `catalog/apps.json` and add an entry with `name`, `description`, `version`, `apk_url`, and optionally `size` and `icon_url`.
4. Set `apk_url` to the browser download URL of the APK asset, typically a URL beginning with `https://github.com/` and ending in `/releases/download/...`.

The Android app reads the catalog from GitHub Raw and downloads APKs directly from GitHub Releases. No API endpoint or APK storage on the hosting account is needed.
