import 'dart:async';

import 'package:cdl_pro/core/extensions/my_product_extension.dart';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'play_billing.dart';
import 'play_diagnostics.dart';
import 'premium_verifier.dart';
import 'purchase_event.dart';
import 'purchase_state.dart';
import 'storekit_access.dart';

class PurchaseBloc extends Bloc<PurchaseEvent, PurchaseState> {
  PurchaseBloc({
    InAppPurchase? store,
    PremiumVerifier? verifier,
    StoreKitAccess? storeKit,
  }) : _iap = store ?? InAppPurchase.instance,
       _storeKit =
           storeKit ??
           (!kIsWeb &&
                   defaultTargetPlatform == TargetPlatform.iOS &&
                   verifier == null
               ? const StoreKitAccess()
               : null),
       _verifier =
           verifier ??
           (!kIsWeb &&
                   defaultTargetPlatform == TargetPlatform.android &&
                   const String.fromEnvironment('PREMIUM_ENV').isEmpty &&
                   store == null
               ? PlayBilling.forStore(InAppPurchase.instance)
               : CloudPremiumVerifier()),
       super(const PurchaseInitial()) {
    // Store updates and restore must not race each other. Expiry must never
    // wait behind a slow network call.
    on<PurchaseEvent>(
      _handle,
      transformer:
          (events, mapper) =>
              events.where((e) => e is! _Expired).asyncExpand(mapper),
    );
    on<_Expired>((event, emit) {
      if (event.generation == _generation) emit(const PurchaseInitial());
    });
    if (store == null) {
      _lifecycle = AppLifecycleListener(onResume: _refresh);
    }
  }

  final InAppPurchase _iap;
  final PremiumVerifier _verifier;
  final StoreKitAccess? _storeKit;
  late final List<MyProduct> offeredPlans =
      _storeKit == null && defaultTargetPlatform == TargetPlatform.android
          ? MyProductExtension.playPlans
          : MyProduct.values;
  late final _offeredIds = Set<String>.unmodifiable(
    offeredPlans.map((product) => product.productId),
  );

  // Retired plans must still be recognized for restore and paid-through access.
  final productIds = Set<String>.unmodifiable(
    MyProduct.values.map((p) => p.productId),
  );
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  AppLifecycleListener? _lifecycle;
  Completer<List<PurchaseDetails>>? _restoring;
  Timer? _refreshTimer, _expiryTimer, _checkoutTimer;
  final _completed = <(String, String)>{};
  int _generation = 0;
  bool _closing = false;

  void _refresh() {
    if (!_closing) add(CheckPastPurchases());
  }

  void _listen() {
    _subscription ??= _iap.purchaseStream.listen(
      (items) {
        if (_closing) return;
        final pending = _restoring;
        if (pending != null &&
            !pending.isCompleted &&
            (items.isEmpty ||
                items.every((p) => p.status == PurchaseStatus.restored))) {
          pending.complete(items);
        } else if (items.isNotEmpty) {
          add(HandlePurchaseUpdate(items));
        }
      },
      onError: (Object error) {
        reportFailure('Purchase stream', error);
        if (!_closing) add(_PurchaseStreamFailed());
      },
    );
  }

  Future<void> _handle(PurchaseEvent event, Emitter<PurchaseState> emit) async {
    if (_closing) return;
    try {
      if (event is InitializePurchase) {
        _listen();
        if (!await _iap.isAvailable()) {
          reportFailure('Billing store unavailable', StateError('Unavailable'));
          emit(const PurchaseFailure('Store unavailable'));
          return;
        }
        if (kDebugMode &&
            !kIsWeb &&
            defaultTargetPlatform == TargetPlatform.android &&
            _storeKit == null) {
          unawaited(diagnosePlayCatalog(_iap, _offeredIds));
        }
      } else if (event is RestorePurchase || event is CheckPastPurchases) {
        if (_checkoutTimer != null) return;
        if (!state.isPremium && event is RestorePurchase) {
          emit(const PremiumLoading());
        }
        _listen();
        if (_storeKit != null) {
          await _refreshApple(emit, manual: event is RestorePurchase);
          return;
        }
        final items = await _restore();
        if (!_closing) {
          await _verify(
            items,
            emit,
            snapshot: true,
            manual: event is RestorePurchase,
          );
        }
      } else if (event is HandlePurchaseUpdate) {
        if (_storeKit != null) {
          await _appleUpdate(event.purchases, emit);
        } else {
          await _verify(event.purchases, emit, snapshot: false);
        }
      } else if (event is BuySubscriptionProduct) {
        await _buy(event.productId, emit, displayedPrice: event.displayedPrice);
      } else if (event is BuyNonConsumableProduct) {
        await _buy(event.productId, emit);
      } else if (event is _PurchaseStreamFailed) {
        throw StateError('Purchase stream failed');
      }
    } catch (error) {
      reportFailure('Premium verification', error);
      _endCheckout();
      if (!state.isPremium) emit(const PurchaseFailure('Premium unavailable'));
    }
  }

  Future<void> _appleUpdate(
    List<PurchaseDetails> updates,
    Emitter<PurchaseState> emit,
  ) async {
    final statuses =
        updates
            .where(
              (p) =>
                  productIds.contains(p.productID) &&
                  p.verificationData.source == 'app_store',
            )
            .map((p) => p.status)
            .toSet();
    if (statuses.isEmpty) return;
    _endCheckout();
    if (statuses.contains(PurchaseStatus.purchased) ||
        statuses.contains(PurchaseStatus.restored)) {
      await _refreshApple(emit, afterPurchase: true);
    } else if (!state.isPremium) {
      if (statuses.contains(PurchaseStatus.error)) {
        emit(const PurchaseFailure('StoreKit checkout failed'));
      } else {
        // Ask to Buy may take hours. The stream stays open for approval.
        emit(const PurchaseInitial());
      }
    }
  }

  Future<void> _refreshApple(
    Emitter<PurchaseState> emit, {
    bool manual = false,
    bool afterPurchase = false,
  }) async {
    final storeKit = _storeKit!;
    final active = await storeKit.current(productIds, manual: manual);
    if (_closing) return;
    if (active.isEmpty) {
      _clearAccess();
      if (afterPurchase) {
        emit(const PurchaseFailure('No verified subscription'));
      } else {
        emit(manual ? const EmptyRestore() : const PurchaseInitial());
      }
      return;
    }
    final longest = active.values.reduce((a, b) => a > b ? a : b);
    _grant(Duration(milliseconds: longest.clamp(1, 300000)));
    emit(const PurchaseSuccess());
    try {
      await storeKit.finish(active.keys);
    } catch (error) {
      reportFailure('Finish StoreKit transactions', error);
    }
  }

  // Query ownership directly on Android to preserve the native pending flag.
  // Other adapters deliver restored items asynchronously on the store stream.
  Future<List<PurchaseDetails>> _restore() async {
    if (_verifier case final PlayBilling play) return play.current();
    final result = _restoring = Completer<List<PurchaseDetails>>();
    try {
      await _iap.restorePurchases().timeout(const Duration(seconds: 20));
      return await result.future.timeout(const Duration(seconds: 5));
    } finally {
      _restoring = null;
    }
  }

  Future<Map<String, String>> loadPrices() async {
    try {
      final response = await _iap
          .queryProductDetails(_offeredIds)
          .timeout(const Duration(seconds: 20));
      return {
        for (final id in _offeredIds)
          if (subscriptionPlan(response, id) case final product?)
            id: product.price,
      };
    } catch (error) {
      reportFailure('Load subscription prices', error);
      return const {};
    }
  }

  Future<void> _buy(
    String id,
    Emitter<PurchaseState> emit, {
    String? displayedPrice,
  }) async {
    if (state.isPremium || _checkoutTimer != null) return;
    emit(const PremiumLoading());
    if (!_offeredIds.contains(id)) {
      emit(const PurchaseFailure('Unknown subscription'));
      return;
    }
    if (_storeKit == null && !await _verifier.ready()) {
      reportFailure(
        'Premium server unavailable before checkout',
        StateError('Unavailable'),
      );
      emit(const PurchaseFailure('Verification unavailable'));
      return;
    }
    _listen();
    final response = await _iap
        .queryProductDetails({id})
        .timeout(const Duration(seconds: 20));
    if (_closing) return;
    final product = subscriptionPlan(response, id);
    if (product == null ||
        (displayedPrice != null && displayedPrice != product.price)) {
      reportFailure('Store product unavailable', StateError('Missing product'));
      emit(const PurchaseFailure('Product unavailable'));
      return;
    }
    final started = await _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
    if (!started) {
      reportFailure(
        'Store declined checkout',
        StateError('Checkout not launched'),
      );
      emit(const PurchaseFailure('Store declined checkout'));
      return;
    }
    if (!_closing) {
      _checkoutTimer = Timer(const Duration(minutes: 2), () {
        _endCheckout();
        _refresh();
      });
    }
  }

  void _endCheckout() {
    _checkoutTimer?.cancel();
    _checkoutTimer = null;
  }

  Future<void> _verify(
    List<PurchaseDetails> purchases,
    Emitter<PurchaseState> emit, {
    required bool snapshot,
    bool manual = false,
  }) async {
    Duration best = Duration.zero;
    final elapsed = Stopwatch()..start();
    bool failed = false, pending = false, checked = false, canceled = false;
    final finish = <PurchaseDetails>[];
    final seen = <String>{};
    for (final purchase in purchases) {
      // Play sends a placeholder with an empty ID when no purchase was made.
      // Such a callback can end checkout, but can never grant access.
      final known = productIds.contains(purchase.productID);
      if (purchase.verificationData.source == 'google_play' &&
          (known || purchase.productID.isEmpty) &&
          (purchase.status == PurchaseStatus.error ||
              purchase.status == PurchaseStatus.canceled)) {
        _endCheckout();
        if (purchase.status == PurchaseStatus.error) {
          logPlayFailure(purchase.error);
          failed = true;
        } else {
          canceled = true;
        }
        continue;
      }
      if (!known) continue;
      if (purchase.status == PurchaseStatus.pending) {
        _endCheckout();
        pending = true;
        continue;
      }
      _endCheckout();
      if (purchase.status != PurchaseStatus.purchased &&
          purchase.status != PurchaseStatus.restored) {
        failed = true;
        continue;
      }
      final data = purchase.verificationData;
      final proof = data.serverVerificationData;
      if (!{'app_store', 'google_play'}.contains(data.source) ||
          proof.trim().isEmpty) {
        failed = true;
        continue;
      }
      if (!seen.add(proof)) continue;
      try {
        final duration =
            snapshot && _verifier is PlayBilling
                ? PlayBilling.refreshInterval
                : await _verifier.verify(purchase);
        if (_closing) return;
        checked = true;
        if (duration > Duration.zero) {
          final until = elapsed.elapsed + duration;
          if (until > best) best = until;
          if (purchase.pendingCompletePurchase) finish.add(purchase);
        }
      } catch (error) {
        failed = true;
        reportFailure('Verify store purchase', error);
      }
    }

    final remaining = best - elapsed.elapsed;
    if (remaining > Duration.zero) {
      _grant(remaining);
      emit(const PurchaseSuccess());
      for (final item in finish) {
        final id = item.purchaseID;
        final key = (item.verificationData.source, id ?? '');
        // A fresh Play query is authoritative if an acknowledgement did not stick.
        if (snapshot && _verifier is PlayBilling) _completed.remove(key);
        if (id != null && _completed.contains(key)) continue;
        try {
          await _iap
              .completePurchase(item)
              .timeout(const Duration(seconds: 15));
          if (id != null) _completed.add(key);
        } catch (error) {
          reportFailure('Complete purchase', error);
        }
      }
    } else if (failed && !checked) {
      if (!state.isPremium) emit(const PurchaseFailure('Purchase unavailable'));
    } else if (pending && !checked) {
      if (!state.isPremium) emit(const PurchaseInitial());
    } else if (canceled && !checked) {
      if (!state.isPremium) emit(const PurchaseInitial());
    } else if (snapshot || checked) {
      _clearAccess();
      emit(manual ? const EmptyRestore() : const PurchaseInitial());
    }
  }

  void _clearAccess() {
    _generation++;
    _refreshTimer?.cancel();
    _expiryTimer?.cancel();
  }

  void _grant(Duration remaining) {
    _clearAccess();
    final generation = _generation;
    _expiryTimer = Timer(remaining, () {
      if (!_closing) {
        add(_Expired(generation));
        _refresh();
      }
    });
    if (remaining > const Duration(seconds: 30)) {
      _refreshTimer = Timer(remaining - const Duration(seconds: 15), _refresh);
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    _clearAccess();
    _endCheckout();
    _lifecycle?.dispose();
    final result = _restoring;
    if (result != null && !result.isCompleted) result.complete([]);
    await _subscription?.cancel();
    if (_verifier case final CloudPremiumVerifier client) client.close();
    await super.close();
  }
}

class _Expired extends PurchaseEvent {
  _Expired(this.generation);
  final int generation;
}

class _PurchaseStreamFailed extends PurchaseEvent {}
