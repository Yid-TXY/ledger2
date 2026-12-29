package com.ffshen.ledger

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONObject
import java.io.File

/**
 * 支付通知监听服务：
 * 监听微信 / 支付宝的付款、收款、红包、退款通知，
 * 解析金额和收支方向后写入 pending_records.jsonl，
 * App 打开时由 Dart 端读取并导入数据库。
 */
class PayNotificationListener : NotificationListenerService() {

    companion object {
        const val WECHAT_PKG = "com.tencent.mm"
        const val ALIPAY_PKG = "com.eg.android.AlipayGphone"
        // 命中这些词的直接跳过（与收付款无关）
        val SKIP_WORDS = listOf("提现", "流水", "账单", "登录", "验证", "验证码")
        // 收入特征词：收到 / 到账 / 领取 / 退回
        val INCOME_WORDS = listOf("收到", "到账", "已领取", "退回", "退还给")
        // 支出特征词：付款 / 支付 / 转给 / 发给
        val EXPENSE_WORDS = listOf("付款", "支付", "转给", "发给", "扫码付")
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val pkg = sbn.packageName
        if (pkg != WECHAT_PKG && pkg != ALIPAY_PKG) return

        val extras = sbn.notification.extras ?: return
        val title = extras.getCharSequence("android.title")?.toString() ?: ""
        val text = extras.getCharSequence("android.text")?.toString() ?: ""
        val full = "$title $text"

        if (SKIP_WORDS.any { full.contains(it) }) return

        // 判断收支方向：收入词优先（"退款到账"同时含"退款"和"到账"）
        val isIncome = INCOME_WORDS.any { full.contains(it) }
        val isExpense = EXPENSE_WORDS.any { full.contains(it) }
        if (!isIncome && !isExpense) return   // 无关通知

        val amount = when (pkg) {
            WECHAT_PKG -> parseWechat(full)
            else -> parseAlipay(full)
        } ?: return

        val channel = if (pkg == WECHAT_PKG) "微信支付" else "支付宝"
        val type = if (isIncome && !isExpense) "income" else "expense"
        saveRecord(amount, channel, type, title, text)
    }

    /** 微信：「付款金额¥12.50」「金额¥100.00」「已领取¥8.88」 */
    private fun parseWechat(s: String): Double? {
        val patterns = listOf(
            Regex("付款金额\s*[¥￥]\s*(\d+(?:\.\d{1,2})?)"),
            Regex("金额\s*[¥￥]\s*(\d+(?:\.\d{1,2})?)"),
            Regex("已领取\s*[¥￥]\s*(\d+(?:\.\d{1,2})?)"),
            Regex("[¥￥]\s*(\d+(?:\.\d{1,2})?)")
        )
        for (re in patterns) {
            val v = re.find(s)?.groupValues?.get(1)?.toDoubleOrNull()
            if (v != null) return v
        }
        return null
    }

    /** 支付宝：「成功支付12.50元」「向你转账100.00元」「退款12.50元」 */
    private fun parseAlipay(s: String): Double? {
        val patterns = listOf(
            Regex("(?:成功支付|支付金额|付款金额)\s*[¥￥]?\s*(\d+(?:\.\d{1,2})?)"),
            Regex("(?:转账|退款)\s*[¥￥]?\s*(\d+(?:\.\d{1,2})?)"),
            Regex("[¥￥]\s*(\d+(?:\.\d{1,2})?)")
        )
        for (re in patterns) {
            val v = re.find(s)?.groupValues?.get(1)?.toDoubleOrNull()
            if (v != null) return v
        }
        return null
    }

    private fun saveRecord(amount: Double, channel: String, type: String, title: String, text: String) {
        try {
            val obj = JSONObject().apply {
                put("ts", System.currentTimeMillis())
                put("amount", amount)
                put("channel", channel)
                put("type", type)
                put("merchant", if (text.length > 40) text.substring(0, 40) else text)
            }
            val f = File(filesDir, "pending_records.jsonl")
            f.appendText(obj.toString() + "\n")
        } catch (_: Exception) { }
    }
}
