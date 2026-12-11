import 'package:adaptive_platform_ui/adaptive_platform_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trolley/schermate/impostazioni.dart';

import '../aiuti.dart';

/// «Sullo schermo bloccato» nel profilo (tela, 203–210): la giornata in
/// tasca si spegne e si riaccende; dove il telefono non la sa mostrare
/// (Android) la riga non c'è.
void main() {
  late Ambiente ambiente;

  setUp(() => ambiente = Ambiente());
  tearDown(() => ambiente.chiudi());

  Future<void> profilo(WidgetTester tester) async {
    await ambiente.accedi(tester: tester);
    await ambiente.monta(tester, const SchermataImpostazioni());
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Finder interruttore() => find.descendant(
    of: find.ancestor(
      of: find.text('Sullo schermo bloccato'),
      matching: find.byType(Row),
    ),
    matching: find.byType(AdaptiveSwitch),
  );

  testWidgets('si spegne dal profilo, e la live activity si chiude', (
    tester,
  ) async {
    await profilo(tester);
    await tester.scrollUntilVisible(find.text('Sullo schermo bloccato'), 200);
    expect(tester.widget<AdaptiveSwitch>(interruttore()).value, isTrue);

    tester.widget<AdaptiveSwitch>(interruttore()).onChanged!(false);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<AdaptiveSwitch>(interruttore()).value, isFalse);
    expect(await tester.runAsync(ambiente.fuori.accesa), isFalse);
  });

  testWidgets('senza live activity sul telefono la riga non c\'è', (
    tester,
  ) async {
    ambiente.tasca.puo = false;
    await profilo(tester);
    expect(find.text('Sullo schermo bloccato'), findsNothing);
  });
}
