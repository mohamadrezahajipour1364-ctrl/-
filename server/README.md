# Ram Store server

Upload the contents of this directory into a folder on PHP hosting, for example `public_html/ramstore/`.

## Requirements
- PHP 8.0 or newer
- HTTPS enabled
- Writable `data/` and `uploads/` directories

The public catalog endpoint is `/ramstore/api/apps.php`. It reads `data/apps.json`.

## Private publishing panel
1. Upload the server directory contents to the hosting.
2. Copy `admin/config.sample.php` to `admin/config.php`.
3. Generate a password hash on the hosting with PHP:
   `php -r "echo password_hash('YOUR-STRONG-PASSWORD', PASSWORD_DEFAULT), PHP_EOL;"`
4. Put the generated hash in `admin/config.php` as the value of `password_hash`.
5. Open `/ramstore/admin/` over HTTPS and sign in.

The admin panel accepts APK files up to 200 MB and adds them to the catalog. Only the owner should have access to this panel. Keep `admin/config.php` private and never commit it.

## Mobile build
The GitHub Actions workflow builds the Android APK. Set the repository variable `RAMSTORE_API` to the full HTTPS URL of `api/apps.php` in GitHub repository Settings -> Secrets and variables -> Actions -> Variables. If it is not set, the build uses a placeholder address until the real hosting URL is known.

Catalog fields: `name`, `description`, `version`, `apk_url`, optional `icon_url` and `size`.
