import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'parser.dart';

/// 通知监听服务写入的 jsonl 文件 -> 导入数据库
class Importer {
  static Future<int> importPending(Database db) async {
    // Kotlin 端 filesDir 对应 path_provider 的 app_flutter 目录
    final dir = await getApplicationDocumentsDirectory();
    final f = File("${dir.parent.path}/files/pending_records.jsonl"); // Kotlin filesDir
    if (!await f.exists()) return 0;

    final lines = (await f.readAsString()).split("\n").where((l) => l.trim().isNotEmpty).toList();
    if (lines.isEmpty) return 0;

    final accounts = await db.query("accounts");
    int count = 0;
    final failed = <String>[];
    for (final line in lines) {
      try {
        final j = jsonDecode(line);
        final cents = ((j["amount"] as num) * 100).round();
        final merchant = (j["merchant"] ?? "") as String;
        final channel = (j["channel"] ?? "") as String;
        final type = (j["type"] ?? "expense") as String;
        final accountId = matchAccountId(accounts, channel);

        await db.insert("records", {
          "ts": j["ts"],
          "amount": cents,
          "merchant": merchant,
          "category": classify(merchant),
          "account_id": accountId,
          "note": channel,
          "source": "auto",
          "type": type,
        });
        // 支出扣余额，收入加余额
        if (accountId != null) {
          final delta = type == "income" ? cents : -cents;
          await db.rawUpdate(
            "UPDATE accounts SET balance = balance + ? WHERE id = ?", [delta, accountId]);
        }
        count++;
      } catch (_) {
        failed.add(line); // 导入失败的行保留，下次重试，不丢记录
      }
    }
    if (failed.isEmpty) {
      await f.delete();
    } else {
      await f.writeAsString(failed.join("\n") + "\n");
    }
    return count;
  }
}
