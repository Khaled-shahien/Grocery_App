// Renders the placeholder brand images used by flutter_launcher_icons and
// flutter_native_splash. Replace them with designer artwork when available
// (docs/HUMAN_ACTIONS.md) and re-run the generators.
//
//   flutter test tool/brand/generate_brand_assets_test.dart
//   dart run flutter_launcher_icons
//   dart run flutter_native_splash:create
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/flutter_test_config.dart' show materialIconsFontPath;

const _green = Color(0xFF12B76A);
const _size = 1024.0;

Future<void> _loadIconFont() async {
  final root = Platform.environment['FLUTTER_ROOT']!;
  final bytes = File(materialIconsFontPath(root)).readAsBytesSync();
  final loader = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

Future<void> _render(WidgetTester tester, Widget child, String path) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(
          key: key,
          child: SizedBox.square(dimension: _size, child: child),
        ),
      ),
    ),
  );
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  });
  File(path).writeAsBytesSync(bytes!);
}

Widget _glyph(double size) =>
    Icon(Icons.shopping_basket_rounded, size: size, color: Colors.white);

void main() {
  testWidgets('generate brand assets', (tester) async {
    await _loadIconFont();
    tester.view.physicalSize = const Size(_size, _size);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // Full icon (iOS, legacy Android): glyph on brand green.
    await _render(
      tester,
      ColoredBox(
        color: _green,
        child: Center(child: _glyph(560)),
      ),
      'assets/branding/app_icon.png',
    );
    // Adaptive-icon foreground: glyph inside the 66% safe zone, transparent.
    await _render(
      tester,
      Center(child: _glyph(440)),
      'assets/branding/app_icon_foreground.png',
    );
    // Splash mark: green circle with the glyph.
    await _render(
      tester,
      Center(
        child: Container(
          width: 640,
          height: 640,
          decoration: const BoxDecoration(
            color: _green,
            shape: BoxShape.circle,
          ),
          child: Center(child: _glyph(380)),
        ),
      ),
      'assets/branding/splash.png',
    );
  });
}
