import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';
import '../db.dart';
import '../parser.dart';

class HomePage extends StatefulWidget { const HomePage({super.key}); @override State<HomePage> createState() => _HomeState(); }

class _HomeState extends State<HomePage> {
  List<Map<String, Object?>> _records = [];
  int _todayExpense = 0;
  int _todayIncome = 0;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final db = await DB.get();
    final now = DateTime.now();
    final day0 = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    final list = await db.query("records", orderBy: "ts DESC", limit: 200);
    final e = Sqflite.firstIntValue(await db.rawQuery(
      "SELECT SUM(amount) FROM records WHERE ts >= ? AND type='expense'", [day0])) ?? 0;
    final i = Sqflite.firstIntValue(await db.rawQuery(
      "SELECT SUM(amount) FROM records WHERE ts >= ? AND type='income'", [day0])) ?? 0;
    setState(() { _records = list; _todayExpense = e; _todayIncome = i; });
  }

  @override
  Widget build(BuildContext ctx) {
    final df = DateFormat("MM-dd HH:mm");
    return Column(children: [
      Container(
        width: double.infinity, color: Colors.teal[50], padding: const EdgeInsets.all(16),
        child: Row(children: [
          Expanded(child: Column(children: [
            const Text("今日支出", style: TextStyle(fontSize: 13, color: Colors.grey)),
            Text("¥${fmtMoney(_todayExpense)}", style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.redAccent)),
          ])),
          Container(width: 1, height: 40, color: Colors.grey[300]),
          Expanded(child: Column(children: [
            const Text("今日收入", style: TextStyle(fontSize: 13, color: Colors.grey)),
            Text("¥${fmtMoney(_todayIncome)}", style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.green)),
          ])),
        ]),
      ),
      Expanded(child: RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
          itemCount: _records.length,
          itemBuilder: (_, i) {
            final r = _records[i];
            final auto = r["source"] == "auto";
            final income = r["type"] == "income";
            return ListTile(
              dense: true,
              leading: CircleAvatar(radius: 16,
                backgroundColor: income ? Colors.green[100] : Colors.teal[100],
                child: Icon(income ? Icons.south_west : Icons.north_east, size: 14,
                  color: income ? Colors.green[800] : Colors.teal[800])),
              title: Text((r["merchant"] as String).isEmpty ? (r["category"] as String) : r["merchant"] as String,
                maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text("${df.format(DateTime.fromMillisecondsSinceEpoch(r["ts"] as int))}  ${r["category"]}  ${auto ? "自动" : "手动"}"),
              trailing: Text("${income ? "+" : "-"}¥${fmtMoney(r["amount"] as int)}",
                style: TextStyle(color: income ? Colors.green : Colors.redAccent, fontWeight: FontWeight.bold)),
              onLongPress: () async {
                final db = await DB.get();
                // 删除时把余额还原
                final delta = (r["type"] == "income") ? -(r["amount"] as int) : (r["amount"] as int);
                if (r["account_id"] != null) {
                  await db.rawUpdate("UPDATE accounts SET balance = balance + ? WHERE id = ?", [delta, r["account_id"]]);
                }
                await db.delete("records", where: "id=?", whereArgs: [r["id"]]);
                _load();
              },
            );
          },
        ),
      )),
    ]);
  }
}
