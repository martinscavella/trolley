import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trolley/aspetto/pagina.dart';

/// La tastiera e i fogli: aprendo un foglio o un selettore da un campo
/// scritto, la tastiera si chiude e non torna quando si chiude (il foglio
/// della tappa: copriva la ruota dell'ora, e spariva e ricompariva).
void main() {
  testWidgets('aperto un foglio da un campo con il fuoco, chiuso il foglio '
      'il campo non riprende il fuoco', (tester) async {
    final campo = FocusNode();
    addTearDown(campo.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                TextField(focusNode: campo, autofocus: true),
                TextButton(
                  onPressed: () => apriFoglio<void>(
                    context,
                    const SizedBox(height: 200, child: Text('Il foglio')),
                  ),
                  child: const Text('Apri'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(campo.hasFocus, isTrue);

    await tester.tap(find.text('Apri'));
    await tester.pumpAndSettle();
    expect(campo.hasFocus, isFalse);
    expect(find.text('Il foglio'), findsOneWidget);

    Navigator.of(tester.element(find.text('Il foglio'))).pop();
    await tester.pumpAndSettle();
    expect(campo.hasFocus, isFalse);
  });
}
