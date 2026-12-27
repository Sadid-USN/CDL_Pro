import 'dart:async';
import 'dart:io';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:in_app_purchase_storekit/store_kit_wrappers.dart';
import 'purchase_event.dart';
import 'purchase_state.dart';

class PurchaseBloc extends Bloc<PurchaseEvent, PurchaseState> {
  final InAppPurchase _iap;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  bool _closing = false;

  PurchaseBloc({InAppPurchase? store})
    : _iap = store ?? InAppPurchase.instance,
      super(PurchaseInitial()) {
    on<_PurchaseStreamFailed>(
      (event, emit) => emit(PurchaseFailure('Purchase stream failed')),
    );
    on<InitializePurchase>(_onInit);
    on<RestorePurchase>(_onRestore);
    on<BuyNonConsumableProduct>(_onBuyNonConsumable);
    on<BuySubscriptionProduct>(_onBuySubscription);

    on<HandlePurchaseUpdate>(_onHandlePurchaseUpdate);
    on<CheckPastPurchases>(_onCheckPastPurchases);
    on<CancelLoading>(_onCancelLoading);
  }

  final Set<String> productIds = const {
    'annual_subscription',
    'one_month_subscription',
    'one_week_subscription',
    'six_months_subscription',
    'three_months_subscription',
  };

  Future<void> _onBuySubscription(
    BuySubscriptionProduct event,
    Emitter<PurchaseState> emit,
  ) async {
    try {
      emit(PremiumLoading());

      final response = await _iap.queryProductDetails({event.productId});
      if (response.notFoundIDs.isNotEmpty) {
        emit(PurchaseFailure('Subscription not found'));
        return;
      }

      final productDetails = response.productDetails.first;
      final purchaseParam = PurchaseParam(productDetails: productDetails);

      // Для подписок используется buyNonConsumable
      await _iap.buyNonConsumable(purchaseParam: purchaseParam);

      Future.delayed(const Duration(seconds: 1), () {
        if (!_closing && state is PremiumLoading) {
          add(CancelLoading());
        }
      });
    } catch (e) {
      reportFailure('Subscription purchase failed', e);
      emit(PurchaseFailure('Subscription purchase failed'));
    }
  }

  void _onCancelLoading(CancelLoading event, Emitter<PurchaseState> emit) {
    emit(PurchaseInitial());
  }

  // Local input checks only. Expiration and revocation require the store backend.
  bool _hasStoreEvidence(PurchaseDetails purchase) {
    final data = purchase.verificationData;
    return productIds.contains(purchase.productID) &&
        (purchase.status == PurchaseStatus.purchased ||
            purchase.status == PurchaseStatus.restored) &&
        (data.source == 'app_store' || data.source == 'google_play') &&
        data.localVerificationData.trim().isNotEmpty &&
        data.serverVerificationData.trim().isNotEmpty;
  }

  Future<bool> _restoreFromStoreKit() async {
    final result = Completer<bool>();
    final subscription = _iap.purchaseStream.listen(
      (purchases) {
        if (result.isCompleted) return;
        if (purchases.any(_hasStoreEvidence)) result.complete(true);
      },
      onError: (Object error) {
        if (!result.isCompleted) result.complete(false);
      },
    );
    try {
      await _iap.restorePurchases();
      return await result.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () => false,
      );
    } finally {
      await subscription.cancel();
    }
  }

  Future<void> _onCheckPastPurchases(
    CheckPastPurchases event,
    Emitter<PurchaseState> emit,
  ) async {
    final available = await _iap.isAvailable();
    if (!available) return;

    emit(PremiumLoading());

    try {
      if (Platform.isAndroid) {
        final androidAddition =
            _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
        final purchasesResponse = await androidAddition.queryPastPurchases();

        for (final purchase in purchasesResponse.pastPurchases) {
          if (_hasStoreEvidence(purchase)) {
            emit(PurchaseSuccess());
            return;
          }
        }
      } else if (Platform.isIOS) {
        if (await _restoreFromStoreKit()) {
          emit(PurchaseSuccess());
          return;
        }
      }
    } catch (e) {
      reportFailure('Check past purchases', e);
    }

    emit(PurchaseInitial());
  }

  Future<void> _onInit(
    InitializePurchase event,
    Emitter<PurchaseState> emit,
  ) async {
    final available = await _iap.isAvailable();
    if (!available) {
      emit(PurchaseFailure('In-app purchases not available'));
      return;
    }

    if (_closing) return;
    _subscription ??= _iap.purchaseStream.listen(
      (purchases) {
        if (!_closing) add(HandlePurchaseUpdate(purchases));
      },
      onError: (error) {
        reportFailure('Purchase stream', error);
        if (!_closing) add(_PurchaseStreamFailed());
      },
    );

    if (Platform.isIOS) {
      try {
        final storeKitAddition =
            _iap.getPlatformAddition<InAppPurchaseStoreKitPlatformAddition>();
        await storeKitAddition.setDelegate(_ExamplePaymentQueueDelegate());

        emit(PremiumLoading());

        if (await _restoreFromStoreKit()) {
          emit(PurchaseSuccess());
        } else {
          emit(PurchaseInitial());
        }
      } catch (e) {
        reportFailure('Initialize StoreKit', e);
        emit(PurchaseInitial());
      }
    }
  }

  Future<void> _onRestore(
    RestorePurchase event,
    Emitter<PurchaseState> emit,
  ) async {
    try {
      emit(PremiumLoading());
      await _iap.restorePurchases();
    } catch (e) {
      reportFailure('Restore failed', e);
      emit(PurchaseFailure('Restore failed'));
    }
  }

  Future<void> _onBuyNonConsumable(
    BuyNonConsumableProduct event,
    Emitter<PurchaseState> emit,
  ) async {
    try {
      emit(PremiumLoading());

      final response = await _iap.queryProductDetails({event.productId});
      if (response.notFoundIDs.isNotEmpty) {
        emit(PurchaseFailure('Product not found'));
        return;
      }

      final productDetails = response.productDetails.first;
      final purchaseParam = PurchaseParam(productDetails: productDetails);

      await _iap.buyNonConsumable(purchaseParam: purchaseParam);

      Future.delayed(const Duration(seconds: 1), () {
        if (!_closing && state is PremiumLoading) {
          add(CancelLoading());
        }
      });
    } catch (e) {
      reportFailure('Purchase failed', e);
      emit(PurchaseFailure('Purchase failed'));
    }
  }

  Future<void> _onHandlePurchaseUpdate(
    HandlePurchaseUpdate event,
    Emitter<PurchaseState> emit,
  ) async {
    for (final purchase in event.purchases) {
      if (!productIds.contains(purchase.productID)) continue;

      switch (purchase.status) {
        case PurchaseStatus.pending:
          emit(PremiumLoading());
          break;

        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (_hasStoreEvidence(purchase)) {
            emit(PurchaseSuccess());
          } else {
            emit(PurchaseFailure('Invalid purchase'));
            continue;
          }
          break;

        case PurchaseStatus.error:
        case PurchaseStatus.canceled:
          emit(PurchaseFailure('Purchase ${purchase.status.name}'));
          break;
      }

      if (purchase.pendingCompletePurchase) {
        await _iap.completePurchase(purchase);
      }
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    await _subscription?.cancel();
    await super.close();
  }
}

class _PurchaseStreamFailed extends PurchaseEvent {}

/// Делегат для iOS (StoreKit)
class _ExamplePaymentQueueDelegate implements SKPaymentQueueDelegateWrapper {
  @override
  bool shouldContinueTransaction(
    SKPaymentTransactionWrapper transaction,
    SKStorefrontWrapper storefront,
  ) {
    return true; // Разрешаем все транзакции
  }

  @override
  bool shouldShowPriceConsent() {
    return false;
  }
}
