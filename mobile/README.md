# Ram Store mobile app

Flutter Android client for the private Ram Store catalog. The app reads its catalog from the PHP endpoint configured through `RAMSTORE_API` at build time.

When a user taps دریافت, the app downloads the APK inside Ram Store, displays download progress, saves the file temporarily on the device, and opens Android's package installer. Android still requires the user to confirm installation and may ask them to allow installs from Ram Store.

APK URLs point to external storage; APK files are not stored on the PHP hosting account. The app has no user accounts and does not accept third-party app submissions.
