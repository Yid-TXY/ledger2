import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

/// 数据库：账户表 + 账单流水表（金额一律用"分"存储，避免浮点误差）
class DB {
  static Database? _db;

  static Future<Database> get() async {
    _db ??= await openDatabase(
      join(await getDatabasesPath(), "ledger.db"),
      version: 3,
      onCreate: (db, v) async {
        await db.execute("""
          CREATE TABLE accounts(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            balance INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL
          )""");
        await db.execute("""
          CREATE TABLE records(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            ts INTEGER NOT NULL,
            amount INTEGER NOT NULL,
            merchant TEXT NOT NULL,
            category TEXT NOT NULL,
            account_id INTEGER,
            note TEXT NOT NULL DEFAULT '',
            source TEXT NOT NULL DEFAULT 'auto',
            type TEXT NOT NULL DEFAULT 'expense'
          )""");
        // 预置两个默认账户（渠道自动记账会关联到它们）
        final now = DateTime.now().millisecondsSinceEpoch;
        await db.insert("accounts", {"name": "微信零钱", "balance": 0, "created_at": now});
        await db.insert("accounts", {"name": "支付宝余额", "balance": 0, "created_at": now});
      },
      onUpgrade: (db, oldV, newV) async {
        // 兼容历史版本：缺 type 列就补上（幂等，不会重复添加）
        final cols = await db.rawQuery("PRAGMA table_info(records)");
        final names = cols.map((c) => c["name"] as String).toSet();
        if (!names.contains("type")) {
          await db.execute("ALTER TABLE records ADD COLUMN type TEXT NOT NULL DEFAULT 'expense'");
        }
      },
    );
    return _db!;
  }
}
