import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trolley/aspetto/formati.dart';
import 'package:trolley/dati/mappe.dart';
import 'package:trolley/dominio/apertura.dart';
import 'package:trolley/dominio/calendario.dart';
import 'package:trolley/schermate/dettaglio_tappa.dart';
import 'package:trolley/schermate/giornata.dart';

import '../aiuti.dart';

/// Gli orari delle tappe sulle schermate (CR-03, passo 2; tela, 185–186):
/// sulla giornata la tappa chiusa a quell'ora è gialla e lo dice; nel suo
/// dettaglio, sotto «Info», perché e dove spostarla quando è aperta.
void main() {
  late Ambiente ambiente;

  setUp(() => ambiente = Ambiente());
  tearDown(() => ambiente.chiudi());

  final oggi = soloData(DateTime.now());
  final domani = oggi.add(const Duration(days: 1));
  final dopodomani = oggi.add(const Duration(days: 2));

  /// Aperto tutti i giorni dalle 10 alle 17.
  SchedaPosto museo(String id) => SchedaPosto(
    id: id,
    indirizzo: 'R. de Dom Manuel II 44, Porto',
    orari: OrariDiApertura([
      for (var g = 0; g < 7; g++)
        Apertura(
          giorno: g,
          apre: const Duration(hours: 10),
          chiude: const Duration(hours: 17),
        ),
    ]),
  );

  Future<void> viaggio(WidgetTester tester) async {
    ambiente.mappe.orariDelPosto['P-museo'] = museo('P-museo');
    ambiente.mappe.schedaDelPosto = museo;
    ambiente.server
      ..viaggi.add(
        rigaViaggio(
          'v',
          stato: 'definito',
          inizio: scriviData(domani),
          fine: scriviData(dopodomani),
        ),
      )
      ..partecipazioni.add(rigaPartecipazione('v'))
      ..giorni.addAll([
        rigaGiorno('v', scriviData(domani), '09:00:00', '23:00:00', id: 'g1'),
        rigaGiorno(
          'v',
          scriviData(dopodomani),
          '09:00:00',
          '23:00:00',
          id: 'g2',
        ),
      ])
      ..tappe.add(
        rigaDiTappa(
          'museo',
          viaggio: 'v',
          giorno: 'g1',
          titolo: 'Museu Soares dos Reis',
          tipo: 'museo',
          ora: '18:00:00',
          durata: 60,
          placeId: 'P-museo',
          lat: 41.1478,
          lon: -8.6205,
        ),
      );
    await ambiente.accedi(tester: tester);
    await tester.runAsync(ambiente.archivio.aggiornaCopia);
  }

  Future<void> aspetta(WidgetTester tester) async {
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Finder testo(String t) => find.textContaining(t, findRichText: true);

  testWidgets('sulla giornata: gialla, «chiuso a quell\'ora» (tela, 185)', (
    tester,
  ) async {
    await viaggio(tester);
    expect(ambiente.mappe.orariChiesti, ['P-museo']);
    await ambiente.monta(
      tester,
      const SchermataGiornata(viaggioId: 'v', giornoId: 'g1'),
    );
    await aspetta(tester);
    await tester.scrollUntilVisible(
      find.textContaining('chiuso a quell\'ora'),
      200,
    );
    expect(
      find.textContaining('18:00–19:00 · chiuso a quell\'ora'),
      findsOneWidget,
    );
  });

  testWidgets('nel dettaglio, sotto «Info»: perché, e le proposte; '
      'spostata, si misura (tela, 186)', (tester) async {
    await viaggio(tester);
    await ambiente.monta(
      tester,
      const SchermataDettaglioTappa(viaggioId: 'v', tappaId: 'museo'),
    );
    await aspetta(tester);

    final giorno = giornoDellaSettimana(domani);
    expect(testo('Chiuso alle 18:00 di $giorno.'), findsOneWidget);
    expect(testo('Il $giorno è aperto 10:00–17:00.'), findsOneWidget);
    expect(
      find.text('Mettila ${giornoDellaSettimana(dopodomani)} alle 16:00'),
      findsOneWidget,
    );
    final proposta = find.text('Mettila alle 16:00 · è aperto e libero');
    await tester.ensureVisible(proposta);
    await tester.tap(proposta);
    await aspetta(tester);

    expect(ambiente.server.tappe.single['ora_inizio'], '16:00:00');
    expect(find.text('Spostata alle 16:00.'), findsOneWidget);
    // Gli eventi sono già partiti: si guardano sul telefono e sul server.
    final eventi = [
      for (final e in await ambiente.eventi(tester))
        if (e.nome == 'tappa_spostata_quando_aperta')
          jsonDecode(e.proprieta) as Map<String, dynamic>,
      for (final e in ambiente.server.eventiArrivati)
        if (e['nome'] == 'tappa_spostata_quando_aperta') e['proprieta'],
    ];
    expect(eventi, [
      {'viaggio_id': 'v', 'chiusura': 'all_inizio', 'quando': 'stesso_giorno'},
    ]);
    // Alle 16 è aperto: l'avviso non c'è più.
    expect(testo('Chiuso alle'), findsNothing);
  });

  testWidgets('senza rete il verdetto tenuto sul telefono, senza proposte', (
    tester,
  ) async {
    await viaggio(tester);
    ambiente.rete.disponibile = false;
    await ambiente.monta(
      tester,
      const SchermataDettaglioTappa(viaggioId: 'v', tappaId: 'museo'),
    );
    await aspetta(tester);

    expect(ambiente.mappe.schedeChieste, isEmpty);
    expect(
      testo('Chiuso alle 18:00 di ${giornoDellaSettimana(domani)}.'),
      findsOneWidget,
    );
    expect(testo('Con la rete, qui sotto, gli orari'), findsOneWidget);
    expect(find.textContaining('Mettila'), findsNothing);
  });
}
