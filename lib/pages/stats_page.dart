import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../db.dart';
import '../parser.dart';

class StatsPage extends StatefulWidget { const StatsPage({super.key}); @override State<StatsPage> createState() => _StatsState(); }

class _StatsState extends State<StatsPage> with SingleTickerProviderStateMixin {
  late final TabController _tab;
  int _total = 0;
  bool _isExpense = true;   // 支出/收入切换
  List<Map<String, Object?>> _byCategory = [];

  static const _tabDays = [1, 7, 30, 365];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
    _tab.addListener(() { if (!_tab.indexIsChanging) _load(); });
    _load();
  }

  Future<void> _load() async {
    final db = await DB.get();
    final now = DateTime.now();
    final from = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: _tabDays[_tab.index] - 1)).millisecondsSinceEpoch;
    final type = _isExpense ? "expense" : "income";
    _total = Sqflite.firstIntValue(await db.rawQuery(
      "SELECT SUM(amount) FROM records WHERE ts >= ? AND type=?", [from, type])) ?? 0;
    _byCategory = await db.rawQuery(
      "SELECT category, SUM(amount) AS s FROM records WHERE ts >= ? AND type=? GROUP BY category ORDER BY s DESC",
      [from, type]);
    setState(() {});
  }

  @override
  Widget build(BuildContext ctx) {
    final max = _byCategory.isEmpty ? 1 : (_byCategory.first["s"] as int);
    return Column(children: [
      TabBar(controller: _tab, tabs: const [Tab(text: "日"), Tab(text: "周"), Tab(text: "月"), Tab(text: "年")]),
      Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text("支出"), icon: Icon(Icons.north_east)),
            ButtonSegment(value: false, label: Text("收入"), icon: Icon(Icons.south_west)),
          ],
          selected: {_isExpense},
          onSelectionChanged: (s) { setState(() => _isExpense = s.first); _load(); },
        )),
      Padding(padding: const EdgeInsets.all(12),
        child: Text("合计${_isExpense ? "支出" : "收入"} ¥${fmtMoney(_total)}",
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
            color: _isExpense ? Colors.redAccent : Colors.green))),
      Expanded(child: ListView.builder(
        itemCount: _byCategory.length,
        itemBuilder: (_, i) {
          final c = _byCategory[i];
          final v = c["s"] as int;
          return Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [Text(c["category"] as String), Text("¥${fmtMoney(v)}")]),
              const SizedBox(height: 4),
              LinearProgressIndicator(value: v / max, minHeight: 6, backgroundColor: Colors.grey[200]),
            ]));
        },
      )),
    ]);
  }
}
