import 'package:cdl_pro/core/extensions/my_product_extension.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import 'premium_verifier.dart';

/// Local Google Play ownership check. The five minutes are a refresh interval,
/// not the billing period. Play reports canceled plans until paid access ends.
class PlayBilling implements PremiumVerifier {
  PlayBilling(this._query);

  factory PlayBilling.forStore(InAppPurchase store) => PlayBilling(
    () =>
        store
            .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>()
            .queryPastPurchases(),
  );

  final Future<QueryPurchaseDetailsResponse> Function() _query;
  static const refreshInterval = Duration(minutes: 5);

  @override
  Future<bool> ready() async => true;

  Future<List<GooglePlayPurchaseDetails>> current() async {
    final response = await _query().timeout(const Duration(seconds: 20));
    if (response.error != null) throw StateError('Play ownership query failed');
    return response.pastPurchases.where(_owned).toList(growable: false);
  }

  static bool _owned(GooglePlayPurchaseDetails purchase) {
    final record = purchase.billingClientPurchase;
    return record.packageName == 'com.darulasar.cdl_pro' &&
        record.purchaseState == PurchaseStateWrapper.purchased &&
        record.products.contains(purchase.productID) &&
        record.purchaseToken.trim().isNotEmpty &&
        record.signature.isNotEmpty &&
        purchase.verificationData.source == 'google_play' &&
        purchase.verificationData.serverVerificationData ==
            record.purchaseToken;
  }

  @override
  Future<Duration> verify(PurchaseDetails purchase) async {
    if (purchase is! GooglePlayPurchaseDetails || !_owned(purchase)) {
      return Duration.zero;
    }
    final owned = await current();
    return owned.any(
          (p) =>
              p.productID == purchase.productID &&
              p.billingClientPurchase.purchaseToken ==
                  purchase.billingClientPurchase.purchaseToken,
        )
        ? refreshInterval
        : Duration.zero;
  }
}

/// The paywall advertises recurring base plans, not introductory prices.
/// Never pick an arbitrary offer from the order returned by Google Play.
ProductDetails? subscriptionPlan(ProductDetailsResponse result, String id) {
  if (result.error != null || result.notFoundIDs.contains(id)) return null;
  final plan = MyProduct.values.where((p) => p.productId == id).firstOrNull;
  if (plan == null) return null;
  final matches =
      result.productDetails.where((p) {
        if (p.id != id || p.price.isEmpty) return false;
        if (p is! GooglePlayProductDetails) return true;
        final index = p.subscriptionIndex;
        if (index == null || (p.offerToken ?? '').isEmpty) return false;
        final offer = p.productDetails.subscriptionOfferDetails![index];
        if (offer.offerId != null || offer.pricingPhases.length != 1) {
          return false;
        }
        final phase = offer.pricingPhases.single;
        return phase.recurrenceMode == RecurrenceMode.infiniteRecurring &&
            phase.billingPeriod == plan.billingPeriod;
      }).toList();
  return matches.length == 1 ? matches.single : null;
}
