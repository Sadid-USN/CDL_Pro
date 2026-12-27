import 'package:cdl_pro/core/utils/haptic_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Android touch setting is checked for every tap and only one short pulse is sent',
    () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var enabled = false;
      final pulses = <MethodCall>[];
      messenger.setMockMethodCallHandler(
        const MethodChannel('cdl_pro/haptics'),
        (call) async => enabled,
      );
      messenger.setMockMethodCallHandler(const MethodChannel('vibration'), (
        call,
      ) async {
        if (call.method == 'vibrate') {
          pulses.add(call);
          return null;
        }
        return true;
      });
      await HapticService.tap();
      expect(pulses, isEmpty);
      enabled = true;
      await HapticService.tap();
      expect(pulses.single.arguments['duration'], lessThan(20));
      enabled = false;
      await HapticService.tap();
      expect(pulses, hasLength(1));
    },
  );
}
