import 'dart:async';

import 'package:cdl_pro/core/extensions/my_product_extension.dart';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'premium_verifier.dart';
import 'purchase_event.dart';
import 'purchase_state.dart';

class PurchaseBloc extends Bloc<PurchaseEvent, PurchaseState> {
  PurchaseBloc({InAppPurchase? store, PremiumVerifier? verifier})
    : _iap = store ?? InAppPurchase.instance,
      _verifier = verifier ?? CloudPremiumVerifier(),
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
        if (!await _iap.isAvailable()) throw StateError('Store unavailable');
      } else if (event is RestorePurchase || event is CheckPastPurchases) {
        if (_checkoutTimer != null) return;
        if (!state.isPremium && event is RestorePurchase) {
          emit(const PremiumLoading());
        }
        _listen();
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
        await _verify(event.purchases, emit, snapshot: false);
      } else if (event is BuySubscriptionProduct) {
        await _buy(event.productId, emit);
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

  // Both StoreKit 2 and Play return the current account's purchases on the
  // stream. Completion of restorePurchases alone does not deliver the list.
  Future<List<PurchaseDetails>> _restore() async {
    final result = _restoring = Completer<List<PurchaseDetails>>();
    try {
      await _iap.restorePurchases().timeout(const Duration(seconds: 20));
      return await result.future.timeout(const Duration(seconds: 5));
    } finally {
      _restoring = null;
    }
  }

  Future<void> _buy(String id, Emitter<PurchaseState> emit) async {
    if (state.isPremium || _checkoutTimer != null) return;
    emit(const PremiumLoading());
    if (!productIds.contains(id) || !await _verifier.ready()) {
      throw StateError('Verification unavailable');
    }
    _listen();
    final response = await _iap.queryProductDetails({id});
    if (_closing) return;
    final product = response.productDetails.firstWhere((p) => p.id == id);
    final started = await _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
    if (!started) throw StateError('Store declined checkout');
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
    bool failed = false, pending = false, checked = false;
    final finish = <PurchaseDetails>[];
    final seen = <String>{};
    for (final purchase in purchases) {
      if (!productIds.contains(purchase.productID)) continue;
      if (purchase.status == PurchaseStatus.pending) {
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
        final duration = await _verifier.verify(purchase);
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
      if (!state.isPremium) emit(const PremiumLoading());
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
