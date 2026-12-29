import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'db.dart';
import 'importer.dart';
import 'pages/home_page.dart';
import 'pages/stats_page.dart';
import 'pages/accounts_page.dart';
import 'pages/add_page.dart';
import 'pages/debug_page.dart';

void main() => runApp(const LedgerApp());

class LedgerApp extends StatelessWidget {
  const LedgerApp({super.key});
  @override
  Widget build(BuildContext ctx) => MaterialApp(
    title: "记账本", debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
    home: const MainPage(),
  );
}

class MainPage extends StatefulWidget { const MainPage({super.key}); @override State<MainPage> createState() => _MainState(); }

class _MainState extends State<MainPage> {
  int _idx = 0;
  static const _ch = MethodChannel("ledger/settings");

  Future<void> _importNow() async {
    final db = await DB.get();
    final n = await Importer.importPending(db);
    if (n > 0 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("已自动导入 $n 笔付款记录")));
    }
  }

  Future<void> _openAccess() async {
    try { await _ch.invokeMethod("openNotificationAccess"); } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    DB.get().then((_) => _importNow());
  }

  @override
  Widget build(BuildContext ctx) {
    final pages = [const HomePage(), const StatsPage(), const AccountsPage()];
    return Scaffold(
      appBar: AppBar(title: const Text("记账本"), actions: [
        IconButton(icon: const Icon(Icons.notification_add), tooltip: "开启通知使用权", onPressed: _openAccess),
        IconButton(icon: const Icon(Icons.sync), tooltip: "立即同步付款记录", onPressed: _importNow),
        IconButton(icon: const Icon(Icons.bug_report_outlined), tooltip: "诊断", onPressed: () {
          Navigator.push(ctx, MaterialPageRoute(builder: (_) => const DebugPage()));
        }),
      ]),
      body: pages[_idx],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _idx,
        onDestinationSelected: (i) { setState(() => _idx = i); if (i == 0) _importNow(); },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.receipt_long), label: "流水"),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: "统计"),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet), label: "余额"),
        ],
      ),
      floatingActionButton: _idx == 0 ? FloatingActionButton(
        onPressed: () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const AddPage()))
            .then((_) => _importNow()),
        child: const Icon(Icons.add),
      ) : null,
    );
  }
}
