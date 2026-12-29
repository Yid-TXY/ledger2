import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../db.dart';
import '../parser.dart';

class AccountsPage extends StatefulWidget { const AccountsPage({super.key}); @override State<AccountsPage> createState() => _AccountsState(); }

class _AccountsState extends State<AccountsPage> {
  List<Map<String, Object?>> _accounts = [];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final db = await DB.get();
      final list = await db.query("accounts", orderBy: "id");
    setState(() => _accounts = List.from(list));
  }

  Future<void> _addAccount() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      title: const Text("添加账户（银行卡/现金等）"),
      content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: "如：工商银行卡(尾号1234)")),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("取消")),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text("确定")),
      ],
    ));
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      final db = await DB.get();
      await db.insert("accounts", {"name": ctrl.text.trim(), "balance": 0,
        "created_at": DateTime.now().millisecondsSinceEpoch});
      _load();
    }
  }

  Future<void> _adjustBalance(Map<String, Object?> acc) async {
    final ctrl = TextEditingController(text: ((acc["balance"] as int) / 100).toStringAsFixed(2));
    final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      title: Text("修改余额：${acc["name"]}"),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number,
        decoration: const InputDecoration(hintText: "当前实际余额")),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("取消")),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text("确定")),
      ],
    ));
    if (ok == true) {
      final v = double.tryParse(ctrl.text) ?? 0;
      final db = await DB.get();
      await db.update("accounts", {"balance": (v * 100).round()},
        where: "id=?", whereArgs: [acc["id"]]);
      _load();
    }
  }

  @override
  Widget build(BuildContext ctx) {
    final total = _accounts.fold<int>(0, (s, a) => s + (a["balance"] as int));
    return Scaffold(
      body: Column(children: [
        Container(width: double.infinity, color: Colors.blue[50], padding: const EdgeInsets.all(16),
          child: Column(children: [
            const Text("我的总余额", style: TextStyle(fontSize: 13, color: Colors.grey)),
            Text("¥${fmtMoney(total)}", style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
          ])),
        Expanded(child: ListView.builder(
          itemCount: _accounts.length,
          itemBuilder: (_, i) {
            final a = _accounts[i];
            return ListTile(
              leading: const Icon(Icons.account_balance_wallet),
              title: Text(a["name"] as String),
              subtitle: const Text("点按修改余额，长按删除"),
              trailing: Text("¥${fmtMoney(a["balance"] as int)}", style: const TextStyle(fontWeight: FontWeight.bold)),
              onTap: () => _adjustBalance(a),
              onLongPress: () async {
                final db = await DB.get();
                await db.delete("accounts", where: "id=?", whereArgs: [a["id"]]);
                _load();
              },
            );
          },
        )),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addAccount, icon: const Icon(Icons.add), label: const Text("添加账户")),
    );
  }
}
