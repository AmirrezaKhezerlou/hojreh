class ForecastResult {
  final bool hasEnoughData;
  final double averageDailySales;
  final int? estimatedDaysUntilStockout;
  final String message;

  const ForecastResult({
    required this.hasEnoughData,
    required this.averageDailySales,
    required this.estimatedDaysUntilStockout,
    required this.message,
  });
}

class ForecastService {
  /// Calculate moving average daily sales and estimated days until stockout.
  /// If fewer than [minDataDays] days have sales, returns [hasEnoughData] = false.
  static ForecastResult forecastStockout({
    required List<int> dailyQuantities,
    required int currentStock,
    int windowDays = 7,
    int minDataDays = 3,
  }) {
    final activeDays = dailyQuantities.where((q) => q > 0).length;
    if (dailyQuantities.length < minDataDays || activeDays < minDataDays) {
      return const ForecastResult(
        hasEnoughData: false,
        averageDailySales: 0,
        estimatedDaysUntilStockout: null,
        message: 'داده فروش برای تخمین کافی نیست (حداقل ۳ روز فروش نیاز است).',
      );
    }

    final effectiveWindow = dailyQuantities.length < windowDays
        ? dailyQuantities.length
        : windowDays;
    final slice = dailyQuantities.sublist(
      dailyQuantities.length - effectiveWindow,
    );
    final totalSold = slice.fold<int>(0, (sum, q) => sum + q);
    final avg = totalSold / effectiveWindow;

    if (avg <= 0) {
      return const ForecastResult(
        hasEnoughData: false,
        averageDailySales: 0,
        estimatedDaysUntilStockout: null,
        message: 'در بازه انتخاب‌شده فروشی ثبت نشده است.',
      );
    }

    final daysLeft = currentStock <= 0 ? 0 : (currentStock / avg).floor();
    return ForecastResult(
      hasEnoughData: true,
      averageDailySales: avg,
      estimatedDaysUntilStockout: daysLeft,
      message: currentStock <= 0
          ? 'موجودی کالا تمام شده است.'
          : 'تخمین اتمام موجودی: حدود $daysLeft روز',
    );
  }
}
