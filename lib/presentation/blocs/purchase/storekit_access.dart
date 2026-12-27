import 'package:flutter/services.dart';

/// StoreKit is the authority. Incoming purchase events only trigger a refresh.
class StoreKitAccess {
  const StoreKitAccess();
  static const _channel = MethodChannel('cdl_pro/storekit');

  Future<Map<String, int>> current(
    Set<String> products, {
    required bool manual,
  }) async {
    final entries = await _channel
        .invokeMapMethod<String, int>(
          manual ? 'restore' : 'current',
          products.toList(),
        )
        .timeout(const Duration(seconds: 60));
    if (entries == null) throw StateError('Missing StoreKit response');
    return Map.of(entries)..removeWhere((id, ms) => id.isEmpty || ms <= 0);
  }

  Future<void> finish(Iterable<String> ids) => _channel
      .invokeMethod<void>('finish', ids.toList())
      .timeout(const Duration(seconds: 15));
}
