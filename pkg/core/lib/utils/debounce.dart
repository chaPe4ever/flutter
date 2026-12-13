import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Debouncing is a programming pattern or a technique to restrict the
/// calling of a time-consuming function frequently, by delaying the execution
/// of the function until a specified time to avoid unnecessary CPU cycles,
/// and API calls and improve performance.
class Debounce {
  new({this.duration = const Duration(milliseconds: 230)});

  static final Set<Debounce> _pending = {};

  static void cancelAll() {
    for (final debounce in _pending.toList()) {
      debounce.cancel();
    }
  }

  final Duration duration;

  Timer? _timer;

  /// Dart callable method
  void call<R extends Object?>(
    FutureOr<R> Function() callback, {
    Duration? duration,
  }) {
    cancel();
    _pending.add(this);
    _timer = Timer(duration ?? this.duration, () {
      _pending.remove(this);
      _timer = null;
      callback();
    });
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
    _pending.remove(this);
  }
}

typedef VoidCallbackDebounce = VoidCallback;

/// Creates a debounced callback that will be called only once after the
/// Create an instance of [Debounce] and pass it to the [debounce] parameter
/// if you want to customize the duration of the debounce and you required one
/// debounced instance for multiple calls.
VoidCallbackDebounce? createDebouncedCallback(
  VoidCallback? onTap, {
  Debounce? debounce,
}) {
  if (onTap == null) return null;
  final effectiveDebounce =
      debounce ?? Debounce(duration: const Duration(milliseconds: 180));
  return () => effectiveDebounce(onTap);
}
