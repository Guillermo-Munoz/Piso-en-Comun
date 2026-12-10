import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:piso_en_comun/core/formatting/dates.dart';
import 'package:piso_en_comun/features/auth/domain/auth_status.dart';
import 'package:piso_en_comun/features/auth/presentation/auth_providers.dart';
import 'package:piso_en_comun/features/documents/presentation/documents_providers.dart';
import 'package:piso_en_comun/features/expenses/domain/expense.dart';
import 'package:piso_en_comun/features/expenses/domain/split.dart';
import 'package:piso_en_comun/features/expenses/presentation/closing_report.dart';
import 'package:piso_en_comun/features/expenses/presentation/closing_screen.dart';
import 'package:piso_en_comun/features/expenses/presentation/expenses_providers.dart';
import 'package:piso_en_comun/features/flats/domain/flat.dart';
import 'package:piso_en_comun/features/flats/presentation/flats_providers.dart';
import 'package:piso_en_comun/features/subscription/domain/subscription.dart';
import 'package:piso_en_comun/features/subscription/presentation/subscription_providers.dart';

import '../../auth/fake_auth_repository.dart';
import '../../flats/fake_flats_repository.dart';
import '../../subscription/fake_subscription_repository.dart';
import '../fake_expenses_repository.dart';

/// formatCents puts a non-breaking space before the euro sign.
const _eur = ' €';

const _paula = SignedIn(AppUser(id: 'paula', email: 'paula@test.local'));

final _members = [
  for (final (id, name, role) in [
    ('paula', 'Paula', FlatRole.owner),
    ('ana', 'Ana', FlatRole.editor),
    ('marcos', 'Marcos', FlatRole.reader),
  ])
    FlatMember(
      userId: id,
      displayName: name,
      role: role,
      joinedAt: DateTime(2026, 9, 1),
    ),
];

Expense _paidByPaula(String id, int amount, List<String> people) => Expense(
  id: id,
  flatId: 'flat-1',
  createdBy: 'paula',
  paidBy: 'paula',
  title: id,
  amountCents: amount,
  date: DateTime(2026, 10, 2),
  category: ExpenseCategory.bills,
  splitMode: SplitMode.equal,
  shares: splitEqually(totalCents: amount, participantIds: people),
);

/// The reference example of the brief: 90 € among three and 24 € between
/// Paula and Ana, both paid by Paula.
final _reference = [
  _paidByPaula('Factura', 9000, ['paula', 'ana', 'marcos']),
  _paidByPaula('Compra', 2400, ['paula', 'ana']),
];

Future<void> _pump(
  WidgetTester tester, {
  required bool archived,
  List<Expense>? expenses,
  FakeSubscriptionRepository? subscriptions,
  RecordingUrlOpener? opener,
  ClosingPdfSharer? sharer,
}) async {
  // Tall enough for the whole summary, so the lazy list builds every row.
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(_paula)),
        flatsRepositoryProvider.overrideWithValue(
          FakeFlatsRepository(
            myFlat: MyFlat(
              flat: testFlat(archived: archived),
              role: FlatRole.reader,
            ),
            members: _members,
          ),
        ),
        expensesRepositoryProvider.overrideWithValue(
          FakeExpensesRepository(expenses ?? _reference),
        ),
        // The closing is an extra: by default the user is in the trial.
        subscriptionRepositoryProvider.overrideWithValue(
          subscriptions ?? FakeSubscriptionRepository(trialing),
        ),
        urlOpenerProvider.overrideWithValue(opener ?? RecordingUrlOpener()),
        closingPdfSharerProvider.overrideWithValue(
          sharer ?? RecordingPdfSharer(),
        ),
      ],
      child: const MaterialApp(home: ClosingScreen(flatId: 'flat-1')),
    ),
  );
  await tester.pumpAndSettle();
}

/// Records the PDFs the app asks to share, or fails with [error].
class RecordingPdfSharer implements ClosingPdfSharer {
  RecordingPdfSharer({this.error});

  final Object? error;
  final shared = <(String fileName, List<int> bytes)>[];

  @override
  Future<void> share(List<int> bytes, String fileName) async {
    if (error case final error?) throw error;
    shared.add((fileName, bytes));
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('es_ES'));

  testWidgets('an archived flat shows its final summary and the transfers', (
    tester,
  ) async {
    await _pump(tester, archived: true);

    expect(find.text('Cierre del periodo'), findsOneWidget);
    expect(
      find.text('Cerrado el ${formatDate(DateTime(2027, 7, 1))}'),
      findsOneWidget,
    );
    expect(find.text('114,00$_eur'), findsOneWidget);
    expect(find.text('2 gastos registrados'), findsOneWidget);
    expect(find.text('Debe recibir +72,00$_eur'), findsOneWidget);
    expect(find.text('Debe aportar −42,00$_eur'), findsOneWidget);
    expect(find.text('Debe aportar −30,00$_eur'), findsOneWidget);
    expect(find.text('Ana paga 42,00$_eur a Paula'), findsOneWidget);
    expect(find.text('Marcos paga 30,00$_eur a Paula'), findsOneWidget);
    expect(
      find.text('Los saldos suman 0,00$_eur: el balance cuadra al céntimo.'),
      findsOneWidget,
    );
  });

  testWidgets('on a narrow phone each name stays on one line', (tester) async {
    await _pump(tester, archived: true);
    // A 360 dp phone with large text, like the demo device.
    tester.view.physicalSize = const Size(360, 2400);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();

    final lineHeight = tester.getSize(find.text('Saldos finales')).height;
    for (final name in ['Ana', 'Marcos']) {
      expect(
        tester.getSize(find.text(name)).height,
        lessThan(lineHeight * 1.5),
        reason: '$name wrapped onto several lines',
      );
    }
    expect(find.text('Debe aportar −42,00$_eur'), findsOneWidget);
  });

  group('share as PDF', () {
    testWidgets('the closing is shared as a PDF named after the flat', (
      tester,
    ) async {
      final sharer = RecordingPdfSharer();
      await _pump(tester, archived: true, sharer: sharer);

      await tester.runAsync(() async {
        await tester.tap(find.text('Compartir en PDF'));
        // Building the PDF reads the fonts: real async work.
        for (var i = 0; i < 50 && sharer.shared.isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      });
      await tester.pumpAndSettle();

      expect(sharer.shared, hasLength(1));
      final (fileName, bytes) = sharer.shared.single;
      expect(fileName, 'cierre-piso-lavapies.pdf');
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });

    testWidgets('a failed share tells the user', (tester) async {
      await _pump(
        tester,
        archived: true,
        sharer: RecordingPdfSharer(error: StateError('no app to share')),
      );

      await tester.runAsync(() async {
        await tester.tap(find.text('Compartir en PDF'));
        await Future<void>.delayed(const Duration(seconds: 2));
      });
      await tester.pumpAndSettle();

      expect(
        find.text('No se ha podido compartir el PDF. Vuelve a intentarlo.'),
        findsOneWidget,
      );
    });

    testWidgets('a locked closing offers no PDF', (tester) async {
      await _pump(
        tester,
        archived: true,
        subscriptions: FakeSubscriptionRepository(),
      );

      expect(find.text('Compartir en PDF'), findsNothing);
    });
  });

  testWidgets('a flat with everyone settled needs no transfers', (
    tester,
  ) async {
    await _pump(tester, archived: true, expenses: const []);

    expect(find.text('0,00$_eur'), findsOneWidget);
    expect(find.text('0 gastos registrados'), findsOneWidget);
    expect(find.text('Nadie debe nada: el piso está en paz.'), findsOneWidget);
    expect(find.textContaining(' paga '), findsNothing);
  });

  testWidgets('an active flat has no closing yet', (tester) async {
    await _pump(tester, archived: false);

    expect(
      find.text('El cierre estará disponible cuando se archive el piso.'),
      findsOneWidget,
    );
    expect(find.textContaining(' paga '), findsNothing);
  });

  group('extras gate', () {
    testWidgets('an account that never subscribed is offered the trial', (
      tester,
    ) async {
      final subscriptions = FakeSubscriptionRepository();
      final opener = RecordingUrlOpener();
      await _pump(
        tester,
        archived: true,
        subscriptions: subscriptions,
        opener: opener,
      );

      expect(find.text('Prueba los extras gratis'), findsOneWidget);
      expect(find.text('114,00$_eur'), findsNothing);

      await tester.tap(find.text('Empezar la prueba gratis'));
      await tester.pumpAndSettle();

      expect(subscriptions.checkoutCalls, 1);
      expect(opener.opened, [FakeSubscriptionRepository.checkout]);
    });

    testWidgets('a trial that ended without paying offers to subscribe', (
      tester,
    ) async {
      await _pump(
        tester,
        archived: true,
        subscriptions: FakeSubscriptionRepository(
          Subscription(
            hasAccess: false,
            status: SubscriptionStatus.canceled,
            trialEnd: DateTime(2026, 12, 26),
            currentPeriodEnd: DateTime(2026, 12, 26),
          ),
        ),
      );

      expect(find.text('Tu prueba ha terminado'), findsOneWidget);
      expect(find.text('Suscribirme por 1 € al mes'), findsOneWidget);
      expect(find.textContaining(' paga '), findsNothing);
    });

    testWidgets('a failed payment opens the portal to update the card', (
      tester,
    ) async {
      final subscriptions = FakeSubscriptionRepository(
        const Subscription(
          hasAccess: false,
          status: SubscriptionStatus.pastDue,
        ),
      );
      final opener = RecordingUrlOpener();
      await _pump(
        tester,
        archived: true,
        subscriptions: subscriptions,
        opener: opener,
      );

      await tester.tap(find.text('Actualizar la tarjeta'));
      await tester.pumpAndSettle();

      expect(subscriptions.portalCalls, 1);
      expect(subscriptions.checkoutCalls, 0);
      expect(opener.opened, [FakeSubscriptionRepository.portal]);
    });

    testWidgets('an active flat explains the closing without any paywall', (
      tester,
    ) async {
      await _pump(
        tester,
        archived: false,
        subscriptions: FakeSubscriptionRepository(),
      );

      expect(
        find.text('El cierre estará disponible cuando se archive el piso.'),
        findsOneWidget,
      );
      expect(find.text('Prueba los extras gratis'), findsNothing);
    });

    testWidgets(
      'an existing subscription is reported instead of a new checkout',
      (tester) async {
        final subscriptions = FakeSubscriptionRepository()
          ..checkoutError = const AlreadySubscribed();
        final opener = RecordingUrlOpener();
        await _pump(
          tester,
          archived: true,
          subscriptions: subscriptions,
          opener: opener,
        );

        await tester.tap(find.text('Empezar la prueba gratis'));
        await tester.pumpAndSettle();

        expect(find.text('Ya tienes una suscripción.'), findsOneWidget);
        expect(opener.opened, isEmpty);
      },
    );
  });
}
