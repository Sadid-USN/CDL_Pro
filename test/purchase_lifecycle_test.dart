import 'dart:async';

import 'package:cdl_pro/presentation/blocs/purchase/purchase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

class _Shop extends Fake implements InAppPurchase {
  final updates = StreamController<List<PurchaseDetails>>.broadcast();
  bool available = true;
  int queries = 0;
  Set<String>? requested;
  bool checkoutAttempted = false;
  bool launch = false;
  ProductDetailsResponse? catalog;
  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    checkoutAttempted = true;
    return launch;
  }

  List<PurchaseDetails> history = [];
  final finished = <String?>[];
  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async {
    requested = ids;
    queries++;
    return catalog ?? (throw StateError('not configured'));
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    finished.add(purchase.purchaseID);
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    updates.add(history);
  }

  @override
  Future<bool> isAvailable() async => available;
  @override
  Stream<List<PurchaseDetails>> get purchaseStream => updates.stream;
}

void main() {
  _verificationTests();
  test('Google Play offers three terms and honors retired purchases', () async {
    final shop =
        _Shop()
          ..catalog = ProductDetailsResponse(
            productDetails: [],
            notFoundIDs: [],
          );
    final bloc = PurchaseBloc(store: shop, verifier: _Verifier());
    addTearDown(shop.updates.close);
    addTearDown(bloc.close);
    await bloc.loadPrices();
    expect(shop.requested, {
      'one_month_subscription',
      'six_months_subscription',
      'annual_subscription',
    });
    for (final id in ['one_week_subscription', 'three_months_subscription']) {
      expect(bloc.productIds, contains(id));
      final failure = bloc.stream.firstWhere((s) => s is PurchaseFailure);
      bloc.add(BuySubscriptionProduct(id));
      await failure.timeout(const Duration(seconds: 2));
    }
    expect(shop.queries, 1);
    expect(shop.checkoutAttempted, isFalse);
    final restored = bloc.stream.firstWhere((s) => s.isPremium);
    bloc.add(HandlePurchaseUpdate([_purchase('valid', 'google_play')]));
    await restored.timeout(const Duration(seconds: 2));
  });
  for (final status in [PurchaseStatus.error, PurchaseStatus.canceled]) {
    test('Play callback with no product ID ends checkout: $status', () async {
      const id = 'one_month_subscription';
      final shop =
          _Shop()
            ..launch = true
            ..catalog = ProductDetailsResponse(
              productDetails: [
                ProductDetails(
                  id: id,
                  title: 'Monthly',
                  description: 'Monthly',
                  price: '5',
                  rawPrice: 5,
                  currencyCode: 'USD',
                ),
              ],
              notFoundIDs: [],
            );
      final server = _Verifier();
      final bloc = PurchaseBloc(store: shop, verifier: server);
      final done = bloc.stream.firstWhere((s) => s is! PremiumLoading);
      bloc.add(BuySubscriptionProduct(id));
      await Future<void>.delayed(Duration.zero);
      expect(shop.checkoutAttempted, true);
      shop.updates.add([
        PurchaseDetails(
            productID: '',
            transactionDate: null,
            status: status,
            verificationData: PurchaseVerificationData(
              localVerificationData: '',
              serverVerificationData: '',
              source: 'google_play',
            ),
          )
          ..error = IAPError(
            source: 'google_play',
            code: 'purchase_error',
            message: 'BillingResponse.billingUnavailable',
          ),
      ]);
      final state = await done.timeout(const Duration(seconds: 2));
      expect(
        state,
        status == PurchaseStatus.error
            ? isA<PurchaseFailure>()
            : isA<PurchaseInitial>(),
      );
      expect(server.checks, 0);
      expect(shop.finished, isEmpty);
      await bloc.close();
      await shop.updates.close();
    });
  }
  for (final missing in [true, false]) {
    test(
      missing
          ? 'missing product never starts billing'
          : 'Play refuses to launch checkout and releases the spinner',
      () async {
        const id = 'one_month_subscription';
        final shop =
            _Shop()
              ..catalog = ProductDetailsResponse(
                productDetails: [
                  if (!missing)
                    ProductDetails(
                      id: id,
                      title: 'Monthly',
                      description: 'Monthly',
                      price: '5',
                      rawPrice: 5,
                      currencyCode: 'USD',
                    ),
                ],
                notFoundIDs: [if (missing) id],
              );
        final bloc = PurchaseBloc(store: shop, verifier: _Verifier());
        final failure = bloc.stream.firstWhere((s) => s is PurchaseFailure);
        bloc.add(BuySubscriptionProduct(id));
        expect(
          (await failure as PurchaseFailure).message,
          missing ? 'Product unavailable' : 'Store declined checkout',
        );
        expect(shop.checkoutAttempted, !missing);
        expect(shop.finished, isEmpty);
        await bloc.close();
        await shop.updates.close();
      },
    );
  }
  test(
    'empty restore releases the paywall without unlocking premium',
    () async {
      final shop = _Shop();
      final bloc = PurchaseBloc(store: shop);
      final states = expectLater(
        bloc.stream,
        emitsInOrder([isA<PremiumLoading>(), isA<EmptyRestore>()]),
      );
      bloc.add(RestorePurchase());
      await states;
      await bloc.close();
      await shop.updates.close();
    },
  );

  test('a local payload alone does not unlock a subscription', () async {
    final bloc = PurchaseBloc(store: _Shop());
    final changed = bloc.stream.first;
    bloc.add(
      HandlePurchaseUpdate([
        PurchaseDetails(
          productID: bloc.productIds.first,
          verificationData: PurchaseVerificationData(
            localVerificationData: 'fixture',
            serverVerificationData: '',
            source: 'google_play',
          ),
          transactionDate: null,
          status: PurchaseStatus.restored,
        ),
      ]),
    );
    expect((await changed).isPremium, isFalse);
    await bloc.close();
  });

  test('closing before store initialization is safe', () async {
    await PurchaseBloc(store: _Shop()).close();
  });

  test(
    'unavailable store does not leave an uninitialized subscription',
    () async {
      final shop = _Shop()..available = false;
      final bloc = PurchaseBloc(store: shop);
      final failed = bloc.stream.first;
      bloc.add(InitializePurchase());
      expect(await failed, isA<PurchaseFailure>());
      await bloc.close();
      await shop.updates.close();
    },
  );

  test('stream errors after initialization are handled by the bloc', () async {
    final shop = _Shop();
    final bloc = PurchaseBloc(store: shop);
    bloc.add(InitializePurchase());
    await Future<void>.delayed(Duration.zero);
    expect(shop.updates.hasListener, isTrue);
    shop.updates.addError(StateError('fixture'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state, isA<PurchaseFailure>());
    await bloc.close();
    expect(shop.updates.hasListener, isFalse);
    await shop.updates.close();
  });
}

class _Verifier implements PremiumVerifier {
  bool online = true;
  Duration valid = const Duration(minutes: 2);
  int checks = 0;
  @override
  Future<bool> ready() async => online;

  @override
  Future<Duration> verify(PurchaseDetails purchase) async {
    checks++;
    if (!online) throw StateError('unavailable');
    return purchase.purchaseID == 'expired' ? Duration.zero : valid;
  }
}

PurchaseDetails _purchase(String id, String source) => PurchaseDetails(
  purchaseID: id,
  productID: 'one_week_subscription',
  verificationData: PurchaseVerificationData(
    localVerificationData: 'fixture',
    serverVerificationData: id,
    source: source,
  ),
  transactionDate: null,
  status: PurchaseStatus.restored,
)..pendingCompletePurchase = true;

void _verificationTests() {
  test(
    'duplicate purchase events are checked but only completed once',
    () async {
      final purchase = _purchase('valid', 'app_store');
      final shop = _Shop();
      final server = _Verifier();
      final bloc = PurchaseBloc(store: shop, verifier: server);
      final done = bloc.stream.firstWhere((s) => s is EmptyRestore);
      bloc.add(HandlePurchaseUpdate([purchase, purchase]));
      bloc.add(HandlePurchaseUpdate([purchase]));
      bloc.add(RestorePurchase());
      await done;
      expect(server.checks, 2);
      expect(shop.finished, ['valid']);
      await bloc.close();
      await shop.updates.close();
    },
  );

  for (final source in ['app_store', 'google_play']) {
    test(
      '$source restore checks every transaction and handles revocation',
      () async {
        final shop =
            _Shop()
              ..history = [
                _purchase('valid', source),
                _purchase('expired', source),
              ];
        final server = _Verifier();
        final bloc = PurchaseBloc(store: shop, verifier: server);
        final unlocked = bloc.stream.firstWhere((s) => s.isPremium);
        bloc.add(RestorePurchase());
        await unlocked;
        final revoked = bloc.stream.firstWhere((s) => s is PurchaseInitial);
        server.valid = Duration.zero;
        bloc.add(CheckPastPurchases());
        await revoked;
        expect(shop.finished, ['valid']);
        expect(server.checks, 4);
        await bloc.close();
        await shop.updates.close();
      },
    );
  }

  test('offline verification cannot grant or finish a transaction', () async {
    final shop = _Shop();
    final bloc = PurchaseBloc(
      store: shop,
      verifier: _Verifier()..online = false,
    );
    final failure = bloc.stream.firstWhere((s) => s is PurchaseFailure);
    bloc.add(HandlePurchaseUpdate([_purchase('valid', 'app_store')]));
    await failure;
    expect(shop.finished, isEmpty);
    expect(bloc.state.isPremium, isFalse);
    await bloc.close();
    await shop.updates.close();
  });

  test('an unconfigured checkout never queries or charges the store', () async {
    final shop = _Shop();
    final bloc = PurchaseBloc(
      store: shop,
      verifier: _Verifier()..online = false,
    );
    final failure = bloc.stream.firstWhere((s) => s is PurchaseFailure);
    bloc.add(BuySubscriptionProduct('annual_subscription'));
    await failure;
    expect(shop.queries, 0);
    await bloc.close();
    await shop.updates.close();
  });

  test('expiration locks access even if refresh is offline', () async {
    final shop = _Shop()..history = [_purchase('valid', 'google_play')];
    final server = _Verifier()..valid = const Duration(milliseconds: 120);
    final bloc = PurchaseBloc(store: shop, verifier: server);
    final unlocked = bloc.stream.firstWhere((s) => s.isPremium);
    bloc.add(RestorePurchase());
    await unlocked;
    expect(bloc.state.isPremium, isTrue);
    server.online = false;
    await bloc.stream
        .firstWhere((s) => !s.isPremium)
        .timeout(const Duration(seconds: 3));
    expect(bloc.state.isPremium, isFalse);
    await bloc.close();
    await shop.updates.close();
  });
}
