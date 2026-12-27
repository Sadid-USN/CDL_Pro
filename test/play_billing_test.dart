import 'dart:async';

import 'package:cdl_pro/presentation/blocs/purchase/purchase.dart';
import 'package:cdl_pro/presentation/blocs/purchase/play_billing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

const id = 'one_month_subscription';
GooglePlayPurchaseDetails item({
  PurchaseStateWrapper status = PurchaseStateWrapper.purchased,
  String package = 'com.darulasar.cdl_pro',
  String token = 'test',
  bool acknowledged = false,
}) =>
    GooglePlayPurchaseDetails.fromPurchase(
      PurchaseWrapper(
        orderId: 'fixture',
        packageName: package,
        purchaseTime: 1,
        purchaseToken: token,
        signature: 'fixture',
        products: const [id],
        isAutoRenewing: false,
        originalJson: '{}',
        isAcknowledged: acknowledged,
        purchaseState: status,
      ),
    ).single;

class _Shop extends Fake implements InAppPurchase {
  final updates = StreamController<List<PurchaseDetails>>.broadcast();
  @override
  Stream<List<PurchaseDetails>> get purchaseStream => updates.stream;
  int acknowledgements = 0;
  bool launched = false;
  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async =>
      ProductDetailsResponse(
        productDetails: [
          ProductDetails(
            id: id,
            title: 'Test',
            description: 'Test',
            price: '1',
            rawPrice: 1,
            currencyCode: 'USD',
          ),
        ],
        notFoundIDs: [],
      );
  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async =>
      launched = true;
  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    acknowledgements++;
  }
}

void main() {
  test(
    'shows the monthly recurring price and skips trials and wrong periods',
    () {
      SubscriptionOfferDetailsWrapper offer(String period, {String? offerId}) =>
          SubscriptionOfferDetailsWrapper(
            basePlanId: 'plan',
            offerId: offerId,
            offerTags: const [],
            offerIdToken: 'fixture',
            pricingPhases: [
              PricingPhaseWrapper(
                billingCycleCount: 0,
                billingPeriod: period,
                formattedPrice: offerId == null ? '12,99 €' : 'Free',
                priceAmountMicros: 12990000,
                priceCurrencyCode: 'EUR',
                recurrenceMode: RecurrenceMode.infiniteRecurring,
              ),
            ],
          );
      final products = GooglePlayProductDetails.fromProductDetails(
        ProductDetailsWrapper(
          description: 'Test',
          name: 'Test',
          productId: id,
          productType: ProductType.subs,
          title: 'Test',
          subscriptionOfferDetails: [
            offer('P1M', offerId: 'trial'),
            offer('P1W'),
            offer('P1M'),
          ],
        ),
      );
      final result = ProductDetailsResponse(
        productDetails: products,
        notFoundIDs: [],
      );
      expect(subscriptionPlan(result, id), same(products.last));
      expect(subscriptionPlan(result, id)?.price, '12,99 €');
    },
  );

  late List<GooglePlayPurchaseDetails> owned;
  late _Shop shop;
  late PurchaseBloc bloc;
  setUp(() {
    owned = [];
    shop = _Shop();
    bloc = PurchaseBloc(
      store: shop,
      verifier: PlayBilling(
        () async => QueryPurchaseDetailsResponse(pastPurchases: owned),
      ),
    );
  });
  tearDown(() async {
    await bloc.close();
    await shop.updates.close();
  });
  test(
    'restores paid-through cancellation without server and revokes missing purchase',
    () async {
      owned = [item(acknowledged: true)];
      final restored = bloc.stream.firstWhere((s) => s.isPremium);
      bloc.add(RestorePurchase());
      await restored;
      owned = [];
      final revoked = bloc.stream.firstWhere((s) => !s.isPremium);
      bloc.add(CheckPastPurchases());
      await revoked;
      expect(shop.acknowledgements, 0);
    },
  );
  test(
    'Play checkout grants only after ownership query and acknowledges once',
    () async {
      final unlocked = bloc.stream.firstWhere((s) => s.isPremium);
      bloc.add(BuySubscriptionProduct(id));
      await Future<void>.delayed(Duration.zero);
      expect(shop.launched, true);
      owned = [item()];
      shop.updates.add(owned);
      await unlocked;
      await Future<void>.delayed(Duration.zero);
      expect(shop.acknowledgements, 1);
    },
  );
  test(
    'pending, wrong package and missing tokens cannot grant or be acknowledged',
    () async {
      for (final record in [
        item(status: PurchaseStateWrapper.pending),
        item(package: 'other'),
        item(token: ''),
      ]) {
        owned = [record];
        final done = bloc.stream.firstWhere((s) => s is! PremiumLoading);
        bloc.add(RestorePurchase());
        expect((await done).isPremium, false);
      }
      expect(shop.acknowledgements, 0);
    },
  );
  test('a purchase callback alone cannot unlock access', () async {
    final denied = bloc.stream.first;
    bloc.add(HandlePurchaseUpdate([item()]));
    expect((await denied).isPremium, false);
    expect(shop.acknowledgements, 0);
  });
}
