import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

const String apiUrl = String.fromEnvironment(
  'RAMSTORE_API',
  defaultValue: 'https://YOUR-DOMAIN.example/ramstore/api/apps.php',
);

void main() => runApp(const RamStoreApp());

class RamStoreApp extends StatelessWidget {
  const RamStoreApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'رام‌استور',
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFD6AD65),
            brightness: Brightness.dark,
          ),
          scaffoldBackgroundColor: const Color(0xFF101010),
        ),
        home: const StoreHomePage(),
      );
}

class StoreApp {
  final String name, description, version, apkUrl;
  final String? iconUrl, size;

  const StoreApp({
    required this.name,
    required this.description,
    required this.version,
    required this.apkUrl,
    this.iconUrl,
    this.size,
  });

  factory StoreApp.fromJson(Map<String, dynamic> json) => StoreApp(
        name: (json['name'] ?? '').toString(),
        description: (json['description'] ?? '').toString(),
        version: (json['version'] ?? '').toString(),
        apkUrl: (json['apk_url'] ?? '').toString(),
        iconUrl: json['icon_url']?.toString(),
        size: json['size']?.toString(),
      );
}

class StoreHomePage extends StatefulWidget {
  const StoreHomePage({super.key});

  @override
  State<StoreHomePage> createState() => _StoreHomePageState();
}

class _StoreHomePageState extends State<StoreHomePage> {
  late Future<List<StoreApp>> future;
  bool _isDownloading = false;
  double? _downloadProgress;
  String? _downloadingName;

  @override
  void initState() {
    super.initState();
    future = loadApps();
  }

  Future<List<StoreApp>> loadApps() async {
    if (apiUrl.contains('YOUR-DOMAIN')) {
      throw Exception('آدرس API هنوز تنظیم نشده است.');
    }
    final response = await http
        .get(Uri.parse(apiUrl), headers: {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw Exception('خطا در دریافت فهرست: ${response.statusCode}');
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    final list = data is List ? data : (data['apps'] as List? ?? []);
    return list
        .whereType<Map>()
        .map((item) => StoreApp.fromJson(Map<String, dynamic>.from(item)))
        .where((app) => app.name.isNotEmpty && app.apkUrl.isNotEmpty)
        .toList();
  }

  Future<void> downloadAndInstall(StoreApp app) async {
    if (_isDownloading) return;
    final uri = Uri.tryParse(app.apkUrl);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      message('پیوند دریافت برنامه معتبر نیست.');
      return;
    }

    setState(() {
      _isDownloading = true;
      _downloadProgress = 0;
      _downloadingName = app.name;
    });

    final client = http.Client();
    File? apkFile;
    IOSink? sink;
    try {
      final request = http.Request('GET', uri);
      request.headers['Accept'] = 'application/vnd.android.package-archive';
      final response = await client.send(request).timeout(
            const Duration(seconds: 45),
          );
      if (response.statusCode != 200) {
        throw Exception('سرور دریافت فایل پاسخ ${response.statusCode} داد.');
      }

      final directory = await getTemporaryDirectory();
      final safeName = app.name
          .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')
          .replaceAll(RegExp(r'_+'), '_');
      apkFile = File(
        '${directory.path}/${safeName}_${app.version.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')}.apk',
      );
      sink = apkFile.openWrite();
      var received = 0;
      final total = response.contentLength;

      await for (final chunk in response.stream.timeout(
        const Duration(seconds: 90),
      )) {
        sink.add(chunk);
        received += chunk.length;
        if (mounted) {
          setState(() {
            _downloadProgress =
                total != null && total > 0 ? received / total : null;
          });
        }
      }

      await sink.flush();
      await sink.close();
      sink = null;

      if (await apkFile.length() < 1024) {
        throw Exception('فایل دریافتی معتبر نیست یا ناقص است.');
      }

      if (mounted) message('دریافت کامل شد؛ در حال باز کردن نصب‌کننده اندروید…');
      final result = await OpenFilex.open(
        apkFile.path,
        type: 'application/vnd.android.package-archive',
      );
      if (result.type != ResultType.done && mounted) {
        message('باز کردن نصب‌کننده ممکن نشد: ${result.message}');
      }
    } catch (error) {
      if (apkFile != null && await apkFile.exists()) {
        await apkFile.delete();
      }
      if (mounted) message('دریافت برنامه ناموفق بود: $error');
    } finally {
      await sink?.close();
      client.close();
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _downloadProgress = null;
          _downloadingName = null;
        });
      }
    }
  }

  void message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Widget _buildCatalog() => RefreshIndicator(
        onRefresh: () async => setState(() => future = loadApps()),
        child: FutureBuilder<List<StoreApp>>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ListView(
                padding: const EdgeInsets.all(28),
                children: [
                  const SizedBox(height: 100),
                  const Icon(Icons.cloud_off,
                      size: 54, color: Colors.white54),
                  const SizedBox(height: 16),
                  const Center(
                      child: Text('فعلاً امکان دریافت برنامه‌ها وجود ندارد.')),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white54),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => future = loadApps()),
                    child: const Text('تلاش دوباره'),
                  ),
                ],
              );
            }

            final apps = snapshot.data ?? [];
            if (apps.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 130),
                  Icon(Icons.apps, size: 58, color: Color(0xFFD6AD65)),
                  SizedBox(height: 16),
                  Center(child: Text('هنوز برنامه‌ای منتشر نشده است.')),
                  SizedBox(height: 8),
                  Center(
                    child: Text(
                      'به‌زودی ساخته‌های جدید اینجا قرار می‌گیرند.',
                      style: TextStyle(color: Colors.white54),
                    ),
                  ),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: apps.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final app = apps[index];
                final isThisDownloading =
                    _isDownloading && _downloadingName == app.name;
                return Card(
                  color: const Color(0xFF1D1D1D),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: const Color(0xFF302719),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: app.iconUrl == null || app.iconUrl!.isEmpty
                              ? const Icon(Icons.apps,
                                  color: Color(0xFFD6AD65), size: 32)
                              : Image.network(
                                  app.iconUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.apps,
                                    color: Color(0xFFD6AD65),
                                  ),
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(app.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16)),
                              const SizedBox(height: 4),
                              Text(
                                app.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'نسخه ${app.version}'
                                '${app.size == null ? '' : ' • ${app.size}'}',
                                style: const TextStyle(
                                    color: Color(0xFFD6AD65), fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: _isDownloading
                              ? null
                              : () => downloadAndInstall(app),
                          child: Text(isThisDownloading ? 'دریافت…' : 'دریافت'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF191919),
          foregroundColor: const Color(0xFFD6AD65),
          centerTitle: true,
          title: const Column(
            children: [
              Text('RAM STORE',
                  style: TextStyle(
                      fontWeight: FontWeight.w900, letterSpacing: 2)),
              Text('رام‌استور', style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
        body: Column(
          children: [
            if (_isDownloading)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'در حال دریافت ${_downloadingName ?? 'برنامه'}'
                      '${_downloadProgress == null ? '' : ' • ${(_downloadProgress! * 100).toStringAsFixed(0)}٪'}',
                      style: const TextStyle(
                          color: Color(0xFFD6AD65), fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(value: _downloadProgress),
                  ],
                ),
              ),
            Expanded(child: _buildCatalog()),
          ],
        ),
      );
}
