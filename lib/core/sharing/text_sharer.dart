import 'dart:ui';

import 'package:share_plus/share_plus.dart';

/// Hands a text to another app through the share sheet of the phone.
abstract interface class TextSharer {
  /// [origin] is where the sheet points at on tablets.
  Future<void> share(String text, {Rect? origin});
}

class PlatformTextSharer implements TextSharer {
  const PlatformTextSharer();

  @override
  Future<void> share(String text, {Rect? origin}) async {
    await SharePlus.instance.share(
      ShareParams(text: text, sharePositionOrigin: origin),
    );
  }
}
