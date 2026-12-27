import 'dart:async';

import 'package:cdl_pro/presentation/blocs/purchase/purchase.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

const _id = 'one_week_subscription';

class _Shop extends Fake implements InAppPurchase {
  final updates = StreamController<List<PurchaseDetails>>.broadcast();
  int purchases = 0;
  @override
  Stream<List<PurchaseDetails>> get purchaseStream => updates.stream;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<ProductDetailsResponse> queryProductDetails(
    Set<String> identifiers,
  ) async => ProductDetailsResponse(
    productDetails: [
      ProductDetails(
        id: _id,
        title: 'Weekly',
        description: 'Weekly',
        price: '5',
        rawPrice: 5,
        currencyCode: 'USD',
      ),
    ],
    notFoundIDs: [],
  );
  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    purchases++;
    expect(purchaseParam.productDetails.id, _id);
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('cdl_pro/storekit');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late _Shop shop;
  late PurchaseBloc bloc;
  late Map<String, int> active;
  late List<String> calls;
  setUp(() {
    active = {};
    calls = [];
    shop = _Shop();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'finish') {
        expect(call.arguments, ['42']);
        return null;
      }
      expect(call.arguments, contains(_id));
      return active;
    });
    bloc = PurchaseBloc(store: shop, storeKit: const StoreKitAccess());
  });
  tearDown(() async {
    await bloc.close();
    await shop.updates.close();
    messenger.setMockMethodCallHandler(channel, null);
  });

  void update(PurchaseStatus status) {
    shop.updates.add([
      PurchaseDetails(
        productID: _id,
        purchaseID: '42',
        verificationData: PurchaseVerificationData(
          localVerificationData: '',
          serverVerificationData: 'fixture',
          source: 'app_store',
        ),
        transactionDate: null,
        status: status,
      ),
    ]);
  }

  test(
    'existing subscriber resumes silently and loses access after revocation',
    () async {
      active = {'42': 60000};
      final on = bloc.stream.firstWhere((s) => s.isPremium);
      bloc.add(CheckPastPurchases());
      await on;
      active = {};
      final off = bloc.stream.firstWhere((s) => !s.isPremium);
      bloc.add(CheckPastPurchases());
      await off;
      expect(calls, ['current', 'finish', 'current']);
    },
  );
  test('only explicit restore synchronizes with App Store', () async {
    final empty = bloc.stream.firstWhere((s) => s is EmptyRestore);
    bloc.add(RestorePurchase());
    await empty;
    expect(calls, ['restore']);
  });
  test(
    'checkout reaches StoreKit without a server and grants only verified access',
    () async {
      final on = bloc.stream.firstWhere((s) => s.isPremium);
      bloc.add(BuySubscriptionProduct(_id));
      await Future<void>.delayed(Duration.zero);
      expect(shop.purchases, 1);
      expect(bloc.state.isPremium, isFalse);
      active = {'42': 60000};
      update(PurchaseStatus.purchased);
      await on;
      await Future<void>.delayed(Duration.zero);
      expect(calls, ['current', 'finish']);
    },
  );
  test('unverified event cannot open Premium or finish a purchase', () async {
    final failed = bloc.stream.firstWhere((s) => s is PurchaseFailure);
    bloc.add(InitializePurchase());
    await Future<void>.delayed(Duration.zero);
    update(PurchaseStatus.purchased);
    await failed;
    expect(calls, ['current']);
  });
  test('cancelling checkout dismisses the spinner without an error', () async {
    final idle = bloc.stream.firstWhere((s) => s is PurchaseInitial);
    bloc.add(BuySubscriptionProduct(_id));
    await Future<void>.delayed(Duration.zero);
    update(PurchaseStatus.canceled);
    await idle;
    expect(calls, isEmpty);
  });
}
