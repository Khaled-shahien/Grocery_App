import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_app/core/widgets/app_network_image.dart';

/// Global test setup: loads the app fonts (Poppins, Tajawal for Arabic and
/// Material Icons) so goldens show real glyphs, stubs network images, and
/// installs a golden comparator that tolerates tiny cross-platform
/// anti-aliasing differences (docs/DECISIONS.md D-18).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await _loadFonts();
  // Deterministic stand-in for network images (no disk-cache plugins here).
  AppNetworkImage.debugImageBuilder = (_) =>
      const ColoredBox(color: Color(0xFFB7D9C4), child: SizedBox.expand());
  if (goldenFileComparator is LocalFileComparator) {
    goldenFileComparator = _TolerantComparator(
      (goldenFileComparator as LocalFileComparator).basedir.resolve('x.dart'),
    );
  }
  await testMain();
}

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  await load('Poppins', [
    for (final file in [
      'Poppins-Regular.ttf',
      'poppins.medium.ttf',
      'Poppins-SemiBold.ttf',
      'Poppins-Bold.ttf',
    ])
      'assets/fonts/$file',
  ]);
  await load('Tajawal', [
    for (final weight in ['Regular', 'Medium', 'Bold'])
      'assets/fonts/Tajawal-$weight.ttf',
  ]);
  // Material icons ship with the SDK; without them icons render as boxes.
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null) {
    await load('MaterialIcons', [materialIconsFontPath(flutterRoot)]);
  }
}

/// Path of the Material Icons font in the SDK cache.
///
/// Current SDKs ship `MaterialIcons-Regular.otf`; older ones shipped
/// `materialicons-regular.otf`. The exact case matters on Linux CI runners,
/// so probe both instead of relying on a case-insensitive file system.
String materialIconsFontPath(String flutterRoot) {
  final dir = '$flutterRoot/bin/cache/artifacts/material_fonts';
  const names = ['MaterialIcons-Regular.otf', 'materialicons-regular.otf'];
  for (final name in names) {
    final path = '$dir/$name';
    if (File(path).existsSync()) return path;
  }
  throw StateError(
    'Material Icons font not found in $dir. Run `flutter precache`.',
  );
}

class _TolerantComparator extends LocalFileComparator {
  _TolerantComparator(super.testFile);

  /// Max fraction of differing pixels accepted.
  static const _tolerance = 0.015;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= _tolerance) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}
