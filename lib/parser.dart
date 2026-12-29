/// 分类规则：按商户关键词自动归类
const categoryRules = <String, List<String>>{
  "餐饮": ["美团", "饿了么", "肯德基", "麦当劳", "瑞幸", "星巴克", "海底捞", "食堂", "奶茶", "餐饮", "饭店", "小吃", "烧烤"],
  "交通": ["滴滴", "打车", "地铁", "公交", "高铁", "火车", "12306", "哈啰", "曹操出行", "T3出行", "加油", "停车"],
  "购物": ["淘宝", "天猫", "京东", "拼多多", "抖音", "快手", "小红书", "超市", "便利", "商场", "驿站", "快递"],
  "生活缴费": ["电费", "水费", "燃气", "话费", "移动", "联通", "电信", "宽带", "物业"],
  "娱乐": ["爱奇艺", "腾讯", "优酷", "哔哩", "B站", "游戏", "QQ音乐", "网易云", "电影票"],
  "医疗": ["医院", "药店", "门诊", "卫生服务"],
};

String classify(String merchant) {
  for (final e in categoryRules.entries) {
    if (e.value.any((k) => merchant.contains(k))) return e.key;
  }
  return "其他";
}

/// 支付渠道 -> 账户：找到名字里包含渠道关键字的账户
int? matchAccountId(List<Map<String, Object?>> accounts, String channel) {
  final key = channel.contains("微信") ? "微信" : "支付宝";
  for (final a in accounts) {
    if ((a["name"] as String).contains(key)) return a["id"] as int;
  }
  return null;
}

String fmtMoney(int cents) {
  final sign = cents < 0 ? "-" : "";
  final v = cents.abs();
  return "$sign${(v / 100).toStringAsFixed(2)}";
}
