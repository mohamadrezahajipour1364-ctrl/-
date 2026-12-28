# Ram Store server

Upload this directory's contents into a folder on PHP hosting, for example `public_html/ramstore/`.

Requirements: PHP 8.0+ and HTTPS. The public catalog endpoint is `/ramstore/api/apps.php` and reads `data/apps.json`.

Each catalog item uses `name`, `description`, `version`, and `apk_url`; optional fields are `icon_url` and `size`. Use absolute HTTPS URLs. Only the owner should publish entries. Do not commit passwords, signing keys, or private credentials.

Build the Android app with `--dart-define=RAMSTORE_API=https://YOUR-DOMAIN/ramstore/api/apps.php` after deploying the API.
