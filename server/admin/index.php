<?php
declare(strict_types=1);
session_start();

$configFile = __DIR__ . '/config.php';
if (!is_file($configFile)) {
    http_response_code(503);
    exit('پنل هنوز تنظیم نشده است. ابتدا config.php را طبق config.sample.php بسازید.');
}
$config = require $configFile;
$hash = (string)($config['password_hash'] ?? '');
if ($hash === '' || password_verify('CHANGE_THIS_PASSWORD', $hash)) {
    http_response_code(503);
    exit('رمز مدیریت پیش‌فرض است یا تنظیم نشده؛ ابتدا آن را تغییر دهید.');
}

function h(string $value): string { return htmlspecialchars($value, ENT_QUOTES, 'UTF-8'); }
function catalog_path(): string { return dirname(__DIR__) . '/data/apps.json'; }
function redirect_with(string $message): never {
    $_SESSION['notice'] = $message;
    header('Location: index.php');
    exit;
}

if (isset($_GET['logout'])) {
    $_SESSION = [];
    session_destroy();
    header('Location: index.php');
    exit;
}

if (empty($_SESSION['ramstore_csrf'])) $_SESSION['ramstore_csrf'] = bin2hex(random_bytes(32));
$notice = (string)($_SESSION['notice'] ?? '');
unset($_SESSION['notice']);

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    if (!hash_equals((string)$_SESSION['ramstore_csrf'], (string)($_POST['csrf'] ?? ''))) {
        http_response_code(403); exit('درخواست نامعتبر است.');
    }

    if (empty($_SESSION['ramstore_admin'])) {
        if (!password_verify((string)($_POST['password'] ?? ''), $hash)) {
            redirect_with('رمز عبور اشتباه است.');
        }
        session_regenerate_id(true);
        $_SESSION['ramstore_admin'] = true;
        redirect_with('با موفقیت وارد شدید.');
    }

    $name = trim((string)($_POST['name'] ?? ''));
    $description = trim((string)($_POST['description'] ?? ''));
    $version = trim((string)($_POST['version'] ?? ''));
    if ($name === '' || $version === '' || empty($_FILES['apk']['tmp_name'])) redirect_with('نام، نسخه و فایل APK الزامی است.');

    $file = $_FILES['apk'];
    if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) redirect_with('بارگذاری فایل ناموفق بود.');
    if (($file['size'] ?? 0) > 200 * 1024 * 1024) redirect_with('حجم APK نباید بیشتر از ۲۰۰ مگابایت باشد.');
    $original = (string)($file['name'] ?? '');
    if (strtolower(pathinfo($original, PATHINFO_EXTENSION)) !== 'apk') redirect_with('فقط فایل APK پذیرفته می‌شود.');

    $uploadDir = dirname(__DIR__) . '/uploads';
    if (!is_dir($uploadDir) && !mkdir($uploadDir, 0755, true)) redirect_with('ساخت پوشه بارگذاری ممکن نشد.');
    $safeName = bin2hex(random_bytes(16)) . '.apk';
    if (!move_uploaded_file((string)$file['tmp_name'], $uploadDir . '/' . $safeName)) redirect_with('ذخیره فایل ناموفق بود.');

    $https = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off');
    $scheme = $https ? 'https' : 'http';
    $base = $scheme . '://' . $_SERVER['HTTP_HOST'] . rtrim(str_replace('\\', '/', dirname(dirname($_SERVER['SCRIPT_NAME']))), '/');
    $record = [
        'name' => $name,
        'description' => $description,
        'version' => $version,
        'apk_url' => $base . '/uploads/' . $safeName,
        'size' => round(((int)$file['size']) / 1048576, 1) . ' MB',
        'published_at' => date('Y-m-d'),
    ];

    $catalog = [];
    $catalogFile = catalog_path();
    if (is_file($catalogFile)) {
        $decoded = json_decode((string)file_get_contents($catalogFile), true);
        if (is_array($decoded)) $catalog = $decoded;
    }
    array_unshift($catalog, $record);
    if (file_put_contents($catalogFile, json_encode($catalog, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES), LOCK_EX) === false) redirect_with('فایل فهرست قابل ذخیره نیست؛ دسترسی نوشتن پوشه data را بررسی کنید.');
    redirect_with('برنامه با موفقیت منتشر شد.');
}
?>
<!doctype html>
<html lang="fa" dir="rtl">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>مدیریت رام‌استور</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#101010;color:#eee;font-family:Tahoma,Arial,sans-serif;padding:24px}.wrap{max-width:620px;margin:35px auto;background:#1c1c1c;border:1px solid #393127;border-radius:18px;padding:24px}h1{color:#d6ad65;margin-top:0}label{display:block;margin:16px 0 7px}input,textarea{width:100%;padding:12px;border-radius:9px;border:1px solid #555;background:#111;color:#fff;font:inherit}button{margin-top:20px;padding:12px 22px;background:#d6ad65;color:#17120a;border:0;border-radius:9px;font-weight:bold;font:inherit;cursor:pointer}.notice{background:#302719;padding:12px;border-radius:8px;margin:15px 0}.top{display:flex;justify-content:space-between;align-items:center}.top a{color:#d6ad65}
</style></head><body><main class="wrap">
<div class="top"><h1>رام‌استور</h1><?php if (!empty($_SESSION['ramstore_admin'])): ?><a href="?logout=1">خروج</a><?php endif; ?></div>
<?php if ($notice !== ''): ?><div class="notice"><?=h($notice)?></div><?php endif; ?>
<?php if (empty($_SESSION['ramstore_admin'])): ?>
<h2>ورود مدیر</h2><form method="post"><input type="hidden" name="csrf" value="<?=h((string)$_SESSION['ramstore_csrf'])?>"><label>رمز مدیریت</label><input type="password" name="password" required autocomplete="current-password"><button>ورود</button></form>
<?php else: ?>
<h2>انتشار برنامه جدید</h2><form method="post" enctype="multipart/form-data">
<input type="hidden" name="csrf" value="<?=h((string)$_SESSION['ramstore_csrf'])?>">
<label>نام برنامه</label><input name="name" required maxlength="100">
<label>توضیحات کوتاه</label><textarea name="description" rows="3" maxlength="500"></textarea>
<label>شماره نسخه</label><input name="version" required placeholder="1.0.0">
<label>فایل APK (حداکثر ۲۰۰ مگابایت)</label><input type="file" name="apk" accept=".apk,application/vnd.android.package-archive" required>
<button>انتشار در رام‌استور</button></form>
<?php endif; ?>
</main></body></html>
