import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lxbox/vpn/vpn_lifecycle_queue.dart';

void main() {
  group('VpnLifecycleQueue', () {
    test('runs lifecycle operations in request order', () async {
      final queue = VpnLifecycleQueue();
      final firstGate = Completer<void>();
      final events = <String>[];

      final first = queue.run(() async {
        events.add('start-enter');
        await firstGate.future;
        events.add('start-exit');
      });
      final second = queue.run(() async {
        events.add('stop');
      });

      await Future<void>.delayed(Duration.zero);
      expect(events, ['start-enter']);

      firstGate.complete();
      await Future.wait([first, second]);

      expect(events, ['start-enter', 'start-exit', 'stop']);
    });

    test('continues after an operation throws', () async {
      final queue = VpnLifecycleQueue();
      final events = <String>[];

      final failed = queue.run<void>(() async {
        events.add('failed');
        throw StateError('native start failed');
      });
      final next = queue.run(() async {
        events.add('next');
        return true;
      });

      await expectLater(failed, throwsA(isA<StateError>()));
      expect(await next, isTrue);
      expect(events, ['failed', 'next']);
    });
  });
}
