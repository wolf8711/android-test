import 'dart:async';

/// FIFO gate for VPN lifecycle commands.
///
/// Android VPN service start/stop operations are asynchronous. Keeping Dart
/// requests in one lane prevents a rapid Start/Stop/Restart sequence from
/// issuing overlapping native commands. A failed operation does not poison
/// the queue; its caller still receives the original error.
class VpnLifecycleQueue {
  Future<void> _tail = Future<void>.value();

  Future<T> run<T>(Future<T> Function() operation) {
    final result = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        result.complete(await operation());
      } catch (error, stackTrace) {
        result.completeError(error, stackTrace);
      }
    }, onError: (Object _) async {
      // Defensive recovery if a previous queue continuation itself failed.
      try {
        result.complete(await operation());
      } catch (error, stackTrace) {
        result.completeError(error, stackTrace);
      }
    });
    return result.future;
  }
}
