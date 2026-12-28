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
    $apkUrl = trim((string)($_POST['apk_url'] ?? ''));
    $size = trim((string)($_POST['size'] ?? ''));
    $iconUrl = trim((string)($_POST['icon_url'] ?? ''));

    if ($name === '' || $version === '' || $apkUrl === '') {
        redirect_with('نام، نسخه و نشانی دانلود APK الزامی است.');
    }
    if (!filter_var($apkUrl, FILTER_VALIDATE_URL) || strtolower((string)parse_url($apkUrl, PHP_URL_SCHEME)) !== 'https') {
        redirect_with('نشانی فایل APK باید یک لینک معتبر HTTPS باشد.');
    }
    if ($iconUrl !== '' && (!filter_var($iconUrl, FILTER_VALIDATE_URL) || strtolower((string)parse_url($iconUrl, PHP_URL_SCHEME)) !== 'https')) {
        redirect_with('نشانی تصویر باید یک لینک معتبر HTTPS باشد.');
    }

    $record = [
        'name' => $name,
        'description' => $description,
        'version' => $version,
        'apk_url' => $apkUrl,
        'size' => $size,
        'published_at' => date('Y-m-d'),
    ];
    if ($iconUrl !== '') $record['icon_url'] = $iconUrl;

    $catalog = [];
    $catalogFile = catalog_path();
    if (is_file($catalogFile)) {
        $decoded = json_decode((string)file_get_contents($catalogFile), true);
        if (is_array($decoded)) $catalog = $decoded;
    }
    array_unshift($catalog, $record);
    if (file_put_contents($catalogFile, json_encode($catalog, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES), LOCK_EX) === false) {
        redirect_with('فایل فهرست قابل ذخیره نیست؛ دسترسی نوشتن پوشه data را بررسی کنید.');
    }
    redirect_with('برنامه در فهرست رام‌استور منتشر شد؛ فایل APK روی هاست ذخیره نشده است.');
}
?>
<!doctype html>
<html lang="fa" dir="rtl">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>مدیریت رام‌استور</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#101010;color:#eee;font-family:Tahoma,Arial,sans-serif;padding:24px}.wrap{max-width:620px;margin:35px auto;background:#1c1c1c;border:1px solid #393127;border-radius:18px;padding:24px}h1{color:#d6ad65;margin-top:0}label{display:block;margin:16px 0 7px}input,textarea{width:100%;padding:12px;border-radius:9px;border:1px solid #555;background:#111;color:#fff;font:inherit}button{margin-top:20px;padding:12px 22px;background:#d6ad65;color:#17120a;border:0;border-radius:9px;font-weight:bold;font:inherit;cursor:pointer}.notice{background:#302719;padding:12px;border-radius:8px;margin:15px 0}.top{display:flex;justify-content:space-between;align-items:center}.top a{color:#d6ad65}.hint{color:#aaa;font-size:12px;line-height:1.9}
</style></head><body><main class="wrap">
<div class="top"><h1>رام‌استور</h1><?php if (!empty($_SESSION['ramstore_admin'])): ?><a href="?logout=1">خروج</a><?php endif; ?></div>
<?php if ($notice !== ''): ?><div class="notice"><?=h($notice)?></div><?php endif; ?>
<?php if (empty($_SESSION['ramstore_admin'])): ?>
<h2>ورود مدیر</h2><form method="post"><input type="hidden" name="csrf" value="<?=h((string)$_SESSION['ramstore_csrf'])?>"><label>رمز مدیریت</label><input type="password" name="password" required autocomplete="current-password"><button>ورود</button></form>
<?php else: ?>
<h2>انتشار برنامه جدید</h2>
<p class="hint">فایل APK باید قبلاً در فضای ذخیره‌سازی خارجی منتشر شده باشد. این پنل فقط نشانی و اطلاعات برنامه را ثبت می‌کند و هیچ APK روی هاست بارگذاری نمی‌شود.</p>
<form method="post">
<input type="hidden" name="csrf" value="<?=h((string)$_SESSION['ramstore_csrf'])?>">
<label>نام برنامه</label><input name="name" required maxlength="100">
<label>توضیحات کوتاه</label><textarea name="description" rows="3" maxlength="500"></textarea>
<label>شماره نسخه</label><input name="version" required placeholder="1.0.0">
<label>نشانی HTTPS فایل APK در فضای خارجی</label><input type="url" name="apk_url" required placeholder="https://..." dir="ltr">
<label>حجم فایل (اختیاری)</label><input name="size" maxlength="30" placeholder="مثلاً ۲۵ مگابایت">
<label>نشانی تصویر برنامه (اختیاری)</label><input type="url" name="icon_url" placeholder="https://..." dir="ltr">
<button>انتشار در رام‌استور</button></form>
<?php endif; ?>
</main></body></html>
