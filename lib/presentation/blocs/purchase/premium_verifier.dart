import 'package:dio/dio.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

abstract interface class PremiumVerifier {
  Future<bool> ready();
  Future<Duration> verify(PurchaseDetails purchase);
}

class CloudPremiumVerifier implements PremiumVerifier {
  static const _environment = String.fromEnvironment('PREMIUM_ENV');
  static const _url =
      'https://us-central1-cdl-pro-cb12c.cloudfunctions.net/verifyPremium';

  final _client = Dio(
    BaseOptions(
      followRedirects: false,
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 5),
    ),
  );

  bool get _configured =>
      _environment == 'production' || _environment == 'sandbox';

  @override
  Future<bool> ready() async {
    if (!_configured) return false;
    final response = await _client.get<Map<String, dynamic>>(_url);
    return response.statusCode == 200 &&
        response.data?['environment'] == _environment;
  }

  @override
  Future<Duration> verify(PurchaseDetails purchase) async {
    if (!_configured) throw StateError('Premium unavailable');
    final data = purchase.verificationData;
    final clock = Stopwatch()..start();
    final response = await _client.post<Map<String, dynamic>>(
      _url,
      data: {
        'source': data.source,
        'productId': purchase.productID,
        'proof': data.serverVerificationData,
      },
    );
    final body = response.data;
    if (response.statusCode != 200 ||
        body == null ||
        body['environment'] != _environment) {
      throw StateError('Invalid verification response');
    }
    final seconds = body['validForSeconds'];
    if (body['active'] == false && seconds == 0) return Duration.zero;
    if (body['active'] != true ||
        seconds is! int ||
        seconds < 1 ||
        seconds > 300) {
      throw StateError('Invalid subscription duration');
    }
    return Duration(seconds: seconds) - clock.elapsed;
  }

  void close() => _client.close(force: true);
}
