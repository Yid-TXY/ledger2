import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import '../db.dart';
import '../parser.dart';

class AddPage extends StatefulWidget { const AddPage({super.key}); @override State<AddPage> createState() => _AddState(); }

class _AddState extends State<AddPage> {
  final _amount = TextEditingController();
  final _merchant = TextEditingController();
  String _category = "其他";
  bool _isExpense = true;   // 支出/收入
  int? _accountId;

  @override
  Widget build(BuildContext ctx) {
    return Scaffold(appBar: AppBar(title: const Text("记一笔")),
      body: FutureBuilder(
        future: DB.get().then((db) => db.query("accounts")),
        builder: (_, snap) {
          final accounts = snap.data ?? <Map<String, Object?>>[];
          _accountId ??= accounts.isEmpty ? null : accounts.first["id"] as int;
          return ListView(padding: const EdgeInsets.all(16), children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text("支出"), icon: Icon(Icons.north_east)),
                ButtonSegment(value: false, label: Text("收入"), icon: Icon(Icons.south_west)),
              ],
              selected: {_isExpense},
              onSelectionChanged: (s) => setState(() => _isExpense = s.first),
            ),
            const SizedBox(height: 12),
            TextField(controller: _amount, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "金额（元）", prefixIcon: Icon(Icons.currency_yen))),
            TextField(controller: _merchant,
              decoration: InputDecoration(labelText: _isExpense ? "商户/备注" : "收入来源", hintText: _isExpense ? "如：学校食堂" : "如：工资/红包/转账")),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: ["其他", "餐饮", "交通", "购物", "生活缴费", "娱乐", "医疗", "工资", "红包", "转账"].map((c) =>
              ChoiceChip(label: Text(c), selected: _category == c,
                onSelected: (_) => setState(() => _category = c))).toList()),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              decoration: InputDecoration(labelText: _isExpense ? "付款账户" : "收款账户"),
              value: _accountId,
              items: accounts.map((a) => DropdownMenuItem(
                value: a["id"] as int, child: Text(a["name"] as String))).toList(),
              onChanged: (v) => setState(() => _accountId = v),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(onPressed: () async {
              final v = double.tryParse(_amount.text);
              if (v == null || v <= 0) return;
              final db = await DB.get();
              final cents = (v * 100).round();
              await db.insert("records", {
                "ts": DateTime.now().millisecondsSinceEpoch,
                "amount": cents,
                "merchant": _merchant.text.trim().isEmpty ? _category : _merchant.text.trim(),
                "category": _category,
                "account_id": _accountId,
                "note": "手动",
                "source": "manual",
                "type": _isExpense ? "expense" : "income",
              });
              if (_accountId != null) {
                final delta = _isExpense ? -cents : cents;
                await db.rawUpdate("UPDATE accounts SET balance = balance + ? WHERE id = ?", [delta, _accountId]);
              }
              if (ctx.mounted) Navigator.pop(ctx);
            }, icon: const Icon(Icons.check), label: const Text("保存")),
          ]);
        },
      ));
  }
}
