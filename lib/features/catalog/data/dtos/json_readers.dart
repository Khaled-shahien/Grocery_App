/// Defensive readers for loosely-typed JSON from the demo API.
///
/// They return null instead of throwing, so one malformed field drops a
/// single item rather than failing a whole screen.
abstract final class JsonReaders {
  static String? string(Object? value) {
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    if (value is num) return value.toString();
    return null;
  }

  static num? number(Object? value) {
    if (value is num) return value.isFinite ? value : null;
    if (value is String) return num.tryParse(value.trim());
    return null;
  }

  static bool? boolean(Object? value) => switch (value) {
    final bool b => b,
    'true' => true,
    'false' => false,
    _ => null,
  };

  static String? httpsUrl(Object? value) {
    final url = string(value);
    if (url == null) return null;
    final uri = Uri.tryParse(url);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
        ? url
        : null;
  }
}
