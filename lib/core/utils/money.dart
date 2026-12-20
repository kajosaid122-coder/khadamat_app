import '../config/app_config.dart';

class Money {
  Money._();

  static String egp(num v) {
    final isWhole = v == v.roundToDouble();
    return '${isWhole ? v.toStringAsFixed(0) : v.toStringAsFixed(2)} ج';
  }

  static double estimateFee(num price) {
    final fee = (price * AppConfig.commissionRate * 100).round() / 100;
    return fee < 1 ? 1 : fee;
  }

  static String ratePercent() =>
      '${(AppConfig.commissionRate * 100).toStringAsFixed(0)}%';
}
