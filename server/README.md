# Ram Store server

Upload the contents of this directory into a dedicated folder on PHP hosting, for example `public_html/ramstore/`. This folder contains only the catalog API and private admin panel.

## Requirements
- PHP 8.0 or newer
- HTTPS enabled
- Writable `data/` directory

The public catalog endpoint is `/ramstore/api/apps.php`. It reads `data/apps.json`.

## Private publishing panel
1. Upload the server directory contents to the hosting.
2. Copy `admin/config.sample.php` to `admin/config.php`.
3. Generate a secure password hash on the hosting with PHP:
   `php -r "echo password_hash('YOUR-STRONG-PASSWORD', PASSWORD_DEFAULT), PHP_EOL;" `
4. Put the generated hash in `admin/config.php` as the value of `password_hash`.
5. Open `/ramstore/admin/` over HTTPS and sign in.

The admin panel stores only app metadata and an HTTPS APK URL. APK binaries are hosted externally and are never uploaded to this hosting account. Keep `admin/config.php` private and never commit it.

## Mobile build
The GitHub Actions workflow builds the Android APK. Set the repository variable `RAMSTORE_API` to the full HTTPS URL of `api/apps.php` in GitHub repository Settings -> Secrets and variables -> Actions -> Variables. If it is not set, the build uses a placeholder address until the real hosting URL is known.

Catalog fields: `name`, `description`, `version`, `apk_url`, optional `icon_url` and `size`.
