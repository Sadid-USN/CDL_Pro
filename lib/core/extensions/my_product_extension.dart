import 'package:cdl_pro/core/utils/enums.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';

extension MyProductExtension on MyProduct {
  static const playPlans = [
    MyProduct.monthly,
    MyProduct.sixMonths,
    MyProduct.yearly,
  ];

  String get titleKey {
    switch (this) {
      case MyProduct.weekly:
        return LocaleKeys.oneWeekSubscription;
      case MyProduct.monthly:
        return LocaleKeys.oneMonthSubscription;
      case MyProduct.threeMonths:
        return LocaleKeys.threeMonthsSubscription;
      case MyProduct.sixMonths:
        return LocaleKeys.sixMonthsSubscription;
      case MyProduct.yearly:
        return LocaleKeys.annualSubscription;
    }
  }

  String get billingPeriod => switch (this) {
    MyProduct.weekly => 'P1W',
    MyProduct.monthly => 'P1M',
    MyProduct.threeMonths => 'P3M',
    MyProduct.sixMonths => 'P6M',
    MyProduct.yearly => 'P1Y',
  };

  String get productId {
    switch (this) {
      case MyProduct.weekly:
        return 'one_week_subscription';
      case MyProduct.monthly:
        return 'one_month_subscription';
      case MyProduct.threeMonths:
        return 'three_months_subscription';
      case MyProduct.sixMonths:
        return 'six_months_subscription';
      case MyProduct.yearly:
        return 'annual_subscription';
    }
  }
}
