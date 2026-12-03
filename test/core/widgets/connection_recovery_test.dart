import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piso_en_comun/core/widgets/connection_recovery.dart';

const _recovered = 'Conexión recuperada: datos actualizados.';

/// A data source that fails its next [failures] fetches.
class _Source {
  int calls = 0;
  int failures = 0;

  Future<String> fetch() async {
    calls++;
    if (failures > 0) {
      failures--;
      throw StateError('offline');
    }
    return 'datos $calls';
  }
}

final _sourceProvider = Provider<_Source>((_) => throw UnimplementedError());

final _dataProvider = FutureProvider.autoDispose<String>(
  (ref) => ref.watch(_sourceProvider).fetch(),
);

class _Host extends ConsumerWidget {
  const _Host();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(_dataProvider);
    return ConnectionRecovery(
      provider: _dataProvider,
      onReload: () => ref.invalidate(_dataProvider),
      recoveredMessage: _recovered,
      child: Text(data.hasError ? 'error' : data.value ?? 'cargando'),
    );
  }
}

Future<ProviderContainer> _pump(WidgetTester tester, _Source source) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [_sourceProvider.overrideWithValue(source)],
      child: const MaterialApp(home: Scaffold(body: _Host())),
    ),
  );
  await tester.pump();
  return ProviderScope.containerOf(tester.element(find.byType(_Host)));
}

/// Advances [time] and lets the reload it triggers finish.
Future<void> _wait(WidgetTester tester, Duration time) async {
  await tester.pump(time);
  await tester.pump();
}

void main() {
  testWidgets('no retry runs while there is no error', (tester) async {
    final source = _Source();
    await _pump(tester, source);
    expect(find.text('datos 1'), findsOneWidget);

    await _wait(tester, const Duration(minutes: 5));

    expect(source.calls, 1);
  });

  testWidgets('retries after 3 s and backs off while the error persists', (
    tester,
  ) async {
    final source = _Source()..failures = 3;
    await _pump(tester, source);
    expect(find.text('error'), findsOneWidget);
    expect(source.calls, 1);

    // 3 s, then 6 s, then 12 s.
    for (final (seconds, calls) in [(3, 2), (6, 3), (12, 4)]) {
      await _wait(tester, Duration(milliseconds: seconds * 1000 - 100));
      expect(source.calls, calls - 1, reason: 'not before $seconds s');
      await _wait(tester, const Duration(milliseconds: 100));
      expect(source.calls, calls, reason: 'retried after $seconds s');
    }

    expect(find.text('datos 4'), findsOneWidget);
    expect(find.text(_recovered), findsOneWidget);

    // Recovered: no more retries.
    await _wait(tester, const Duration(minutes: 5));
    expect(source.calls, 4);
  });

  testWidgets('the delay is capped at 30 s', (tester) async {
    expect(connectionRetryDelays.map((d) => d.inSeconds), [3, 6, 12, 24, 30]);

    final source = _Source()..failures = 7;
    await _pump(tester, source);
    // 3 + 6 + 12 + 24 + 30 + 30 seconds bring six retries.
    await _wait(tester, const Duration(seconds: 3));
    await _wait(tester, const Duration(seconds: 6));
    await _wait(tester, const Duration(seconds: 12));
    await _wait(tester, const Duration(seconds: 24));
    await _wait(tester, const Duration(seconds: 30));
    expect(source.calls, 6);
    await _wait(tester, const Duration(seconds: 30));
    expect(source.calls, 7);
  });

  testWidgets('a failed reload with earlier data also recovers', (
    tester,
  ) async {
    final source = _Source();
    final container = await _pump(tester, source);

    source.failures = 1;
    container.invalidate(_dataProvider);
    await tester.pump();
    await tester.pump();
    expect(source.calls, 2);

    await _wait(tester, const Duration(seconds: 3));

    expect(source.calls, 3);
    expect(find.text('datos 3'), findsOneWidget);
    expect(find.text(_recovered), findsOneWidget);
  });

  testWidgets('a manual retry after an error also announces the recovery', (
    tester,
  ) async {
    final source = _Source()..failures = 1;
    final container = await _pump(tester, source);

    container.invalidate(_dataProvider);
    await tester.pump();
    await tester.pump();

    expect(find.text(_recovered), findsOneWidget);
    // The pending automatic retry was replaced by the manual one.
    await _wait(tester, const Duration(minutes: 1));
    expect(source.calls, 2);
  });

  testWidgets('the first load and an ordinary refresh show no snackbar', (
    tester,
  ) async {
    final source = _Source();
    final container = await _pump(tester, source);
    expect(find.byType(SnackBar), findsNothing);

    container.invalidate(_dataProvider);
    await tester.pump();
    await tester.pump();

    expect(source.calls, 2);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('returning to the app reloads the data', (tester) async {
    final source = _Source();
    await _pump(tester, source);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    await tester.pump();

    expect(source.calls, 2);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('leaving the screen cancels the pending retry', (tester) async {
    final source = _Source()..failures = 1;
    await _pump(tester, source);
    expect(source.calls, 1);

    await tester.pumpWidget(const SizedBox());
    await _wait(tester, const Duration(minutes: 1));

    expect(source.calls, 1);
  });
}
