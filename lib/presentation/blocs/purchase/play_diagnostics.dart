import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart'
    show BillingResponse;
import 'package:talker_flutter/talker_flutter.dart';

/// Only known product IDs and counts. Never include purchase or offer tokens.
Future<void> diagnosePlayCatalog(InAppPurchase store, Set<String> ids) async {
  if (!kDebugMode || !GetIt.I.isRegistered<Talker>()) return;
  final log = GetIt.I<Talker>();
  try {
    final response = await store
        .queryProductDetails(ids)
        .timeout(const Duration(seconds: 15));
    if (response.error != null) {
      log.warning('Google Play Billing: product query failed');
      return;
    }
    for (final id in ids) {
      final matches = response.productDetails
          .whereType<GooglePlayProductDetails>()
          .where((p) => p.id == id);
      final offers =
          matches.where((p) => p.offerToken?.isNotEmpty == true).length;
      log.info(
        'Google Play Billing: $id, products=${matches.length}, eligible offers=$offers',
      );
    }
  } catch (error) {
    reportFailure('Google Play Billing catalog', error);
  }
}

void logPlayFailure(IAPError? error) {
  if (!kDebugMode || !GetIt.I.isRegistered<Talker>()) return;
  // The plugin puts BillingResponse.toString() in message. Only log enum names.
  final code =
      BillingResponse.values
          .where((value) => value.toString() == error?.message)
          .firstOrNull;
  GetIt.I<Talker>().warning(
    'Google Play Billing: ${code?.name ?? "unknown response"}',
  );
}
