import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

/// 诊断页：显示通知监听服务听到的所有微信/支付宝通知原文
class DebugPage extends StatefulWidget {
  const DebugPage({super.key});
  @override
  State<DebugPage> createState() => _DebugPageState();
}

class _DebugPageState extends State<DebugPage> {
  List<Map<String, dynamic>> _items = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final dir = await getApplicationDocumentsDirectory();
    final f = File("${dir.parent.path}/files/debug_notifications.jsonl");
    final list = <Map<String, dynamic>>[];
    if (await f.exists()) {
      final lines = (await f.readAsString()).split("\n").where((l) => l.trim().isNotEmpty);
      for (final line in lines) {
        try {
          list.add(jsonDecode(line) as Map<String, dynamic>);
        } catch (_) {}
      }
    }
    if (!mounted) return;
    setState(() {
      _items = list.reversed.toList();
      _loaded = true;
    });
  }

  Future<void> _clear() async {
    final dir = await getApplicationDocumentsDirectory();
    final f = File("${dir.parent.path}/files/debug_notifications.jsonl");
    if (await f.exists()) await f.delete();
    setState(() => _items = []);
  }

  @override
  Widget build(BuildContext ctx) {
    final fmt = DateFormat("HH:mm:ss");
    return Scaffold(
      appBar: AppBar(
        title: const Text("诊断"),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), tooltip: "刷新", onPressed: _load),
          IconButton(icon: const Icon(Icons.delete_outline), tooltip: "清空", onPressed: _clear),
        ],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(
                  child: Text("还没有监听到任何微信/支付宝通知\n\n先去做一笔收付款，再点右上角刷新",
                      textAlign: TextAlign.center))
              : ListView.builder(
                  itemCount: _items.length,
                  itemBuilder: (c, i) {
                    final j = _items[i];
                    final t = DateTime.fromMillisecondsSinceEpoch((j["ts"] ?? 0) as int);
                    final isWx = (j["pkg"] ?? "") == "com.tencent.mm";
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text("${fmt.format(t)}   ${isWx ? "微信" : "支付宝"}",
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          const SizedBox(height: 2),
                          Text("标题: ${j["title"]}", style: const TextStyle(fontSize: 12)),
                          Text("内容: ${j["text"]}", style: const TextStyle(fontSize: 12)),
                        ]),
                      ),
                    );
                  },
                ),
    );
  }
}
