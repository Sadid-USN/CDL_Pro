import 'dart:async';

import 'package:cdl_pro/presentation/blocs/purchase/purchase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

class _Shop extends Fake implements InAppPurchase {
  final updates = StreamController<List<PurchaseDetails>>.broadcast();
  bool available = true;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Stream<List<PurchaseDetails>> get purchaseStream => updates.stream;
}

void main() {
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
