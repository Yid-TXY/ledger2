package com.ffshen.ledger

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONObject
import java.io.File

class PayNotificationListener : NotificationListenerService() {

    companion object {
        const val WECHAT_PKG = "com.tencent.mm"
        const val ALIPAY_PKG = "com.eg.android.AlipayGphone"
        val SKIP_WORDS = listOf("提现", "流水", "账单", "登录", "验证", "验证码")
        val INCOME_WORDS = listOf("收到", "到账", "已领取", "退回", "退还给")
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

        val isIncome = INCOME_WORDS.any { full.contains(it) }
        val isExpense = EXPENSE_WORDS.any { full.contains(it) }
        if (!isIncome && !isExpense) return

        val amount = when (pkg) {
            WECHAT_PKG -> parseWechat(full)
            else -> parseAlipay(full)
        } ?: return

        val channel = if (pkg == WECHAT_PKG) "微信支付" else "支付宝"
        val type = if (isIncome && !isExpense) "income" else "expense"
        saveRecord(amount, channel, type, title, text)
    }

    private fun parseWechat(s: String): Double? {
        val patterns = listOf(
            Regex("付款金额\\s*[¥￥]\\s*(\\d+(?:\\.\\d{1,2})?)"),
            Regex("金额\\s*[¥￥]\\s*(\\d+(?:\\.\\d{1,2})?)"),
            Regex("已领取\\s*[¥￥]\\s*(\\d+(?:\\.\\d{1,2})?)"),
            Regex("[¥￥]\\s*(\\d+(?:\\.\\d{1,2})?)")
        )
        for (re in patterns) {
            val v = re.find(s)?.groupValues?.get(1)?.toDoubleOrNull()
            if (v != null) return v
        }
        return null
    }

    private fun parseAlipay(s: String): Double? {
        val patterns = listOf(
            Regex("(?:成功支付|支付金额|付款金额)\\s*[¥￥]?\\s*(\\d+(?:\\.\\d{1,2})?)"),
            Regex("(?:转账|退款)\\s*[¥￥]?\\s*(\\d+(?:\\.\\d{1,2})?)"),
            Regex("[¥￥]\\s*(\\d+(?:\\.\\d{1,2})?)")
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
