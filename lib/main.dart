import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'config.dart';

void main() => runApp(const RamStoreApp());

class RamStoreApp extends StatelessWidget {
  const RamStoreApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'رام‌استور',
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xffbd9147), brightness: Brightness.light), useMaterial3: true, fontFamily: 'Roboto'),
    home: const StoreHome(),
  );
}

class StoreHome extends StatefulWidget {
  const StoreHome({super.key});
  @override
  State<StoreHome> createState() => _StoreHomeState();
}

class _StoreHomeState extends State<StoreHome> {
  late Future<List<dynamic>> apps;
  @override
  void initState() { super.initState(); apps = loadApps(); }
  Future<List<dynamic>> loadApps() async {
    final response = await http.get(Uri.parse(AppConfig.apiUrl)).timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) throw Exception('پاسخ سرور نامعتبر است');
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    return data['apps'] as List<dynamic>;
  }
  String sizeText(dynamic bytes) {
    final n = (bytes as num?)?.toDouble() ?? 0;
    if (n < 1024*1024) return '${(n/1024).toStringAsFixed(0)} KB';
    return '${(n/(1024*1024)).toStringAsFixed(1)} MB';
  }
  Future<void> download(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('بازکردن لینک دانلود ممکن نشد')));
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xfff7f6f3),
    appBar: AppBar(title: const Text('رام‌استور', style: TextStyle(fontWeight: FontWeight.bold)), centerTitle: true, backgroundColor: const Color(0xff171717), foregroundColor: const Color(0xffe0b766)),
    body: FutureBuilder<List<dynamic>>(
      future: apps,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snap.hasError) return Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [const Text('اتصال به مارکت برقرار نشد'), const SizedBox(height: 12), FilledButton(onPressed: () => setState(() => apps=loadApps()), child: const Text('تلاش دوباره'))])));
        final items = snap.data ?? [];
        if (items.isEmpty) return const Center(child: Text('هنوز برنامه‌ای منتشر نشده است.'));
        return RefreshIndicator(onRefresh: () async => setState(() => apps=loadApps()), child: ListView(padding: const EdgeInsets.all(14), children: [
          const Text('برنامه‌های من', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ...items.map((a) => Card(margin: const EdgeInsets.only(bottom: 12), child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
            Container(width: 58,height: 58,decoration: BoxDecoration(color: const Color(0xffeee6d8),borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.apps, color: Color(0xff9a7134), size: 32)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold,fontSize: 16)),
              Text('نسخه ${a['version'] ?? '-'}  •  ${sizeText(a['size_bytes'])}', style: const TextStyle(color: Colors.black54,fontSize: 12)),
              const SizedBox(height: 5),
              Text(a['description'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
            ])),
            const SizedBox(width: 8),
            FilledButton(onPressed: () => download(a['download_url']), child: const Text('دانلود')),
          ])))),
        ]));
      },
    ),
  );
}
