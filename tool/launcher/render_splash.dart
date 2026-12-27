// flutter test tool/launcher/render_splash.dart && dart run flutter_native_splash:create
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Render the launch scene at 4x with space for the Android mask',
    () async {
      final svg = File('assets/branding/home_truck.svg').readAsStringSync();
      final truck = await vg.loadPicture(SvgStringLoader(svg), null);
      const width = 768;
      for (final (name, side) in [
        ('splash', width),
        ('splash_android12', 1152),
      ]) {
        final recorder = ui.PictureRecorder();
        final scale = width / truck.size.width;
        ui.Canvas(recorder)
          ..translate(
            (side - width) / 2,
            (side - truck.size.height * scale) / 2,
          )
          ..scale(scale)
          ..drawPicture(truck.picture);
        final picture = recorder.endRecording();
        final image = await picture.toImage(side, side);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          'tool/launcher/$name.png',
        ).writeAsBytesSync(png!.buffer.asUint8List());
        image.dispose();
        picture.dispose();
      }
      truck.picture.dispose();
    },
  );
}
