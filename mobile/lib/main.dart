import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

const String apiUrl = String.fromEnvironment('RAMSTORE_API', defaultValue: 'https://YOUR-DOMAIN.example/ramstore/api/apps.php');
void main() => runApp(const RamStoreApp());

class RamStoreApp extends StatelessWidget {
  const RamStoreApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'رام‌استور',
    theme: ThemeData(useMaterial3: true, brightness: Brightness.dark, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFD6AD65), brightness: Brightness.dark), scaffoldBackgroundColor: const Color(0xFF101010)),
    home: const StoreHomePage(),
  );
}

class StoreApp {
  final String name, description, version, apkUrl;
  final String? iconUrl, size;
  const StoreApp({required this.name, required this.description, required this.version, required this.apkUrl, this.iconUrl, this.size});
  factory StoreApp.fromJson(Map<String, dynamic> j) => StoreApp(name: (j['name'] ?? '').toString(), description: (j['description'] ?? '').toString(), version: (j['version'] ?? '').toString(), apkUrl: (j['apk_url'] ?? '').toString(), iconUrl: j['icon_url']?.toString(), size: j['size']?.toString());
}

class StoreHomePage extends StatefulWidget {
  const StoreHomePage({super.key});
  @override
  State<StoreHomePage> createState() => _StoreHomePageState();
}

class _StoreHomePageState extends State<StoreHomePage> {
  late Future<List<StoreApp>> future;
  @override
  void initState() { super.initState(); future = loadApps(); }
  Future<List<StoreApp>> loadApps() async {
    if (apiUrl.contains('YOUR-DOMAIN')) throw Exception('آدرس API هنوز تنظیم نشده است.');
    final r = await http.get(Uri.parse(apiUrl), headers: {'Accept': 'application/json'}).timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw Exception('خطا در دریافت فهرست: ' + r.statusCode.toString());
    final data = jsonDecode(utf8.decode(r.bodyBytes));
    final list = data is List ? data : (data['apps'] as List? ?? []);
    return list.whereType<Map>().map((e) => StoreApp.fromJson(Map<String, dynamic>.from(e))).where((a) => a.name.isNotEmpty && a.apkUrl.isNotEmpty).toList();
  }
  Future<void> download(StoreApp app) async {
    final uri = Uri.tryParse(app.apkUrl);
    if (uri == null || !uri.hasScheme || !['https', 'http'].contains(uri.scheme)) { message('پیوند دانلود معتبر نیست.'); return; }
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) message('باز کردن پیوند دانلود ممکن نشد.');
  }
  void message(String s) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s))); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(backgroundColor: const Color(0xFF191919), foregroundColor: const Color(0xFFD6AD65), centerTitle: true, title: const Column(children: [Text('RAM STORE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)), Text('رام‌استور', style: TextStyle(fontSize: 12))])),
    body: RefreshIndicator(onRefresh: () async => setState(() => future = loadApps()), child: FutureBuilder<List<StoreApp>>(future: future, builder: (context, snap) {
      if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
      if (snap.hasError) return ListView(padding: const EdgeInsets.all(28), children: [const SizedBox(height: 100), const Icon(Icons.cloud_off, size: 54, color: Colors.white54), const SizedBox(height: 16), const Center(child: Text('فعلاً امکان دریافت برنامه‌ها وجود ندارد.')), const SizedBox(height: 8), Center(child: Text(snap.error.toString(), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54))), TextButton(onPressed: () => setState(() => future = loadApps()), child: const Text('تلاش دوباره'))]);
      final apps = snap.data ?? [];
      if (apps.isEmpty) return ListView(children: const [SizedBox(height: 130), Icon(Icons.apps, size: 58, color: Color(0xFFD6AD65)), SizedBox(height: 16), Center(child: Text('هنوز برنامه‌ای منتشر نشده است.')), SizedBox(height: 8), Center(child: Text('به‌زودی ساخته‌های جدید اینجا قرار می‌گیرند.', style: TextStyle(color: Colors.white54)))]);
      return ListView.separated(padding: const EdgeInsets.all(16), itemCount: apps.length, separatorBuilder: (_, __) => const SizedBox(height: 12), itemBuilder: (context, i) {
        final a = apps[i];
        return Card(color: const Color(0xFF1D1D1D), child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
          Container(width: 56, height: 56, decoration: BoxDecoration(color: const Color(0xFF302719), borderRadius: BorderRadius.circular(14)), clipBehavior: Clip.antiAlias, child: a.iconUrl == null || a.iconUrl!.isEmpty ? const Icon(Icons.apps, color: Color(0xFFD6AD65), size: 32) : Image.network(a.iconUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.apps, color: Color(0xFFD6AD65)))),
          const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(a.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), const SizedBox(height: 4), Text(a.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12)), const SizedBox(height: 5), Text('نسخه ' + a.version + (a.size == null ? '' : ' • ' + a.size!), style: const TextStyle(color: Color(0xFFD6AD65), fontSize: 11))])),
          const SizedBox(width: 8), FilledButton(onPressed: () => download(a), child: const Text('دریافت'))
        ])));
      });
    })),
  );
}
