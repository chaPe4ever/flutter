import 'package:core/core.dart';

extension CoreErrorStream<T> on Stream<T> {
  Stream<T> withCoreErrors() => handleError((Object error, StackTrace st) {
    final coreError = error.toCoreException();
    Log.error(
      'Error: $error, innerError: ${coreError.innerError}, '
      'inner msg: ${coreError.innerMessage}',
      st: st,
    );
    Error.throwWithStackTrace(coreError, st);
  });
}
