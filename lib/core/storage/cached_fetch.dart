import 'dart:async';

import 'package:grocery_app/core/error/result.dart';
import 'package:grocery_app/core/storage/json_store.dart';

/// Loads a value from the network and keeps it twice: in memory for [ttl],
/// and on the phone, so that the next visit starts with something to show
/// even without internet.
///
/// Concurrent callers share a single request (audit M-04). A failed request
/// is reported as a failure; showing the older value meanwhile is up to the
/// caller, which has it already.
class CachedFetch<T extends Object> {
  CachedFetch({
    required Future<Result<T>> Function() fetch,
    required JsonStore store,
    required String storageKey,
    required T Function(Map<String, dynamic> json) fromJson,
    required Map<String, Object?> Function(T value) toJson,
    this.ttl = const Duration(minutes: 10),
    DateTime Function()? clock,
  }) : _fetch = fetch,
       _store = store,
       _storageKey = storageKey,
       _fromJson = fromJson,
       _toJson = toJson,
       _clock = clock ?? DateTime.now;

  final Future<Result<T>> Function() _fetch;
  final JsonStore _store;
  final String _storageKey;
  final T Function(Map<String, dynamic> json) _fromJson;
  final Map<String, Object?> Function(T value) _toJson;
  final Duration ttl;
  final DateTime Function() _clock;

  T? _value;
  DateTime? _fetchedAt;
  Future<Result<T>>? _inFlight;

  /// The value of this visit, or else the one kept from the last visit.
  T? get saved => _value ??= _readSaved();

  T? _readSaved() {
    final json = _store.read(_storageKey);
    if (json is! Map<String, dynamic>) return null;
    try {
      return _fromJson(json);
    } on Object {
      // Written by a version with another format: the next load replaces it.
      return null;
    }
  }

  Future<Result<T>> get({bool forceRefresh = false}) {
    final value = _value;
    final fetchedAt = _fetchedAt;
    if (!forceRefresh &&
        value != null &&
        fetchedAt != null &&
        _clock().difference(fetchedAt) < ttl) {
      return Future.value(Success(value));
    }
    return _inFlight ??= _load().whenComplete(() => _inFlight = null);
  }

  Future<Result<T>> _load() async {
    final result = await _fetch();
    if (result case Success(:final value)) {
      _value = value;
      _fetchedAt = _clock();
      unawaited(_store.write(_storageKey, _toJson(value)));
    }
    return result;
  }
}
