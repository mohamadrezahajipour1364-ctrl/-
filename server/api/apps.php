<?php
declare(strict_types=1);
header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Cache-Control: no-store');
$file = dirname(__DIR__) . '/data/apps.json';
if (!is_file($file)) { echo json_encode(['apps' => []], JSON_UNESCAPED_UNICODE); exit; }
$data = json_decode((string) file_get_contents($file), true);
if (!is_array($data)) { http_response_code(500); echo json_encode(['error' => 'Invalid app catalog'], JSON_UNESCAPED_UNICODE); exit; }
$apps = array_values(array_filter($data, static function ($app): bool { return is_array($app) && !empty($app['name']) && !empty($app['apk_url']) && filter_var($app['apk_url'], FILTER_VALIDATE_URL); }));
echo json_encode(['apps' => $apps], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
