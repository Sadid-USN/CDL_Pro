// Run flutter test tool/launcher/render.dart, then dart run flutter_launcher_icons.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Render launcher artwork', () async {
    const folder = 'tool/launcher';
    final truck = File('assets/branding/home_truck.svg').readAsStringSync();
    final body = truck.substring(
      truck.indexOf('>') + 1,
      truck.lastIndexOf('</svg>'),
    );
    const background = '''
    <defs>
      <linearGradient id="sky" x1=".15" y1="0" x2=".8" y2="1">
        <stop stop-color="#FFF0DC"/><stop offset=".46" stop-color="#FAE6DE"/>
        <stop offset="1" stop-color="#C9C9F0"/>
      </linearGradient>
    </defs>
    <rect width="320" height="320" fill="url(#sky)"/>''';
    String artwork(String layer, {bool opaque = false}) => '''
<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <g transform="scale(3.2)">
  ${opaque ? background : ''}
  <g transform="translate(7 38) scale(.96)">$layer</g>
  </g>
</svg>''';
    final svg = artwork(body, opaque: true);
    File('$folder/cdl_pro.svg').writeAsStringSync(svg);
    final silhouette = body.replaceFirst(
      RegExp('<ellipse [^>]*fill="url\\(#ground\\)"[^>]*/>'),
      '',
    );
    for (final variant
        in {
          'cdl_pro': svg,
          'foreground': artwork(body),
          'monochrome': artwork(silhouette),
        }.entries) {
      final loaded = await vg.loadPicture(SvgStringLoader(variant.value), null);
      final image = await loaded.picture.toImage(1024, 1024);
      if (variant.key == 'cdl_pro') {
        final pixels = await image.toByteData();
        for (final offset in [0, 1023, 1023 * 1024, 1024 * 1024 - 1]) {
          expect(pixels!.getUint8(offset * 4 + 3), 255);
        }
      }
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File(
        '$folder/${variant.key}.png',
      ).writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
      loaded.picture.dispose();
    }
  });
}
