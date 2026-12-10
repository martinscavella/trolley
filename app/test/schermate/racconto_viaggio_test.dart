import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trolley/dati/foto.dart';
import 'package:trolley/dominio/calendario.dart';
import 'package:trolley/schermate/racconto_viaggio.dart';
import 'package:trolley/schermate/riepilogo.dart';

import '../aiuti.dart';

/// Il viaggio raccontato (CR-08; 10, regole 10–14; tela, 192–201): le
/// schermate come le storie, i momenti dalle foto del telefono o dal
/// programma, i traguardi solo se verificato, la cartolina da condividere.
void main() {
  late Ambiente ambiente;

  setUp(() => ambiente = Ambiente());
  tearDown(() => ambiente.chiudi());

  final oggi = soloData(DateTime.now());
  String fra(int giorni) => scriviData(oggi.add(Duration(days: giorni)));
  const marco = '22222222-2222-4222-8222-222222222222';
  const ribeira = (lat: 41.1406, lon: -8.6131);
  const clerigos = (lat: 41.1458, lon: -8.6146);

  /// Porto, due giorni, chiuso: Ribeira e poi Clérigos a piedi, fatte; con
  /// Marco e una spesa. [verificato] con un traguardo.
  Future<void> viaggio(WidgetTester tester, {bool verificato = true}) async {
    ambiente.server
      ..viaggi.add(
        rigaViaggio('v', stato: 'definito', inizio: fra(-2), fine: fra(-1)),
      )
      ..partecipazioni.addAll([
        rigaPartecipazione('v')..['verificato'] = verificato,
        rigaPartecipazione('v', utente: marco, ruolo: 'partecipante'),
      ])
      ..utenti.add({
        'id': marco,
        'nome': 'Marco',
        'versione': 1,
        'eliminato_il': null,
      })
      ..giorni.addAll([
        rigaGiorno('v', fra(-2), '10:00:00', '24:00:00', id: 'g1'),
        rigaGiorno('v', fra(-1), '00:00:00', '18:00:00', id: 'g2'),
      ])
      ..tappe.addAll([
        rigaDiTappa(
          't1',
          viaggio: 'v',
          giorno: 'g1',
          titolo: 'Ribeira',
          ora: '10:30:00',
          stato: 'completata',
          lat: ribeira.lat,
          lon: ribeira.lon,
        ),
        rigaDiTappa(
          't2',
          viaggio: 'v',
          giorno: 'g1',
          ordine: 2,
          titolo: 'Torre dos Clérigos',
          ora: '15:00:00',
          stato: 'completata',
          lat: clerigos.lat,
          lon: clerigos.lon,
          mezzo: 'a_piedi',
        ),
        rigaDiTappa(
          't3',
          viaggio: 'v',
          giorno: 'g2',
          titolo: 'Livraria Lello',
          ora: '11:00:00',
          stato: 'saltata',
        ),
      ])
      ..spese.add(
        rigaDiSpesa('s1', viaggio: 'v', data: fra(-2), importo: '40.00'),
      )
      ..tassi.add(rigaTasso('EUR', 1, fra(0)));
    if (verificato) {
      ambiente.server.traguardi.add({
        'id': 'tr1',
        'tipo': 'primo_viaggio_verificato',
        'viaggio_id': 'v',
        'preso_il': '${fra(-1)}T20:00:00Z',
      });
    }
    await ambiente.accedi(tester: tester);
    // Di un viaggio finito la copia ha i giorni e le tappe quando lo si
    // apre: come dal passaporto.
    await tester.runAsync(
      () => ambiente.archivio.aggiornaCopia(viaggioId: 'v'),
    );
    await tester.runAsync(() => ambiente.archivio.chiudiViaggio('v'));
  }

  Future<void> aspetta(WidgetTester tester) async {
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
  }

  /// Un tocco a destra: la schermata dopo.
  Future<void> avanti(WidgetTester tester) async {
    await tester.tapAt(const Offset(320, 500));
    await aspetta(tester);
  }

  Future<List<Map<String, dynamic>>> eventi(
    WidgetTester tester,
    String nome,
  ) async => [
    for (final e in await ambiente.eventi(tester))
      if (e.nome == nome) jsonDecode(e.proprieta) as Map<String, dynamic>,
  ];

  testWidgets('verificato: cinque schermate, un tocco alla volta, fino alla '
      'cartolina; poi il riepilogo con i saldi', (tester) async {
    final semantica = tester.ensureSemantics();
    await viaggio(tester);
    await ambiente.monta(
      tester,
      const SchermataRaccontoViaggio(
        viaggioId: 'v',
        da: DaDoveRacconto.passaporto,
        durata: null,
      ),
    );
    await aspetta(tester);

    // L'apertura: il biglietto.
    expect(find.bySemanticsLabel('Schermata 1 di 5'), findsOneWidget);
    expect(find.text('POR'), findsOneWidget);
    expect(find.text('Due giorni,\nin due'), findsOneWidget);
    expect(find.text('VERIFICATO'), findsOneWidget);

    // I numeri: le tappe, la strada a piedi, la spesa, il paese nuovo.
    await avanti(tester);
    expect(find.text('In due giorni'), findsOneWidget);
    expect(find.text('2 di 3'), findsOneWidget);
    expect(find.text('una saltata'), findsOneWidget);
    expect(find.text('A PIEDI FRA LE TAPPE'), findsOneWidget);
    expect(find.textContaining('40,00'), findsWidgets);
    expect(find.text('Portogallo'), findsOneWidget);

    // I momenti, senza permesso alle foto: dal programma.
    await avanti(tester);
    expect(find.text('Dal vostro programma'), findsOneWidget);
    expect(find.text('LA PRIMA TAPPA'), findsOneWidget);
    expect(find.text('Ribeira'), findsOneWidget);
    expect(find.text('Aggiungi le tue foto'), findsOneWidget);
    expect(ambiente.foto.chieste, isNot(contains('permesso')));

    // I traguardi.
    await avanti(tester);
    expect(find.text('Un traguardo'), findsOneWidget);
    expect(find.text('Primo viaggio verificato'), findsOneWidget);

    // Il finale: non va più avanti da solo.
    await avanti(tester);
    expect(find.text('Porto, fatto.'), findsOneWidget);
    expect(find.bySemanticsLabel('Schermata 5 di 5'), findsOneWidget);
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('Porto, fatto.'), findsOneWidget);

    final [aperto] = await eventi(tester, 'racconto_viaggio_aperto');
    expect(aperto, {
      'viaggio_id': 'v',
      'da': 'passaporto',
      'verificato': true,
      'schermate': 5,
    });

    await tester.tap(find.text('Il riepilogo, con i saldi'));
    await aspetta(tester);
    await tester.pumpAndSettle();
    expect(find.byType(SchermataRiepilogo), findsOneWidget);
    final [visto] = await eventi(tester, 'racconto_viaggio_visto');
    expect(visto, {'viaggio_id': 'v', 'fino_a': 'finale', 'foto': 0});
    semantica.dispose();
  });

  testWidgets('non verificato: senza i traguardi, e senza dire perché', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await viaggio(tester, verificato: false);
    await ambiente.monta(
      tester,
      const SchermataRaccontoViaggio(
        viaggioId: 'v',
        da: DaDoveRacconto.chiusura,
        durata: null,
      ),
    );
    await aspetta(tester);

    expect(find.bySemanticsLabel('Schermata 1 di 4'), findsOneWidget);
    expect(find.text('VERIFICATO'), findsNothing);
    for (var i = 0; i < 3; i++) {
      await avanti(tester);
    }
    expect(find.text('Porto, fatto.'), findsOneWidget);
    expect(find.textContaining('traguard'), findsNothing);
    expect(find.textContaining('verific'), findsNothing);
    semantica.dispose();
  });

  testWidgets('a destra avanti, a sinistra indietro', (tester) async {
    await viaggio(tester);
    await ambiente.monta(
      tester,
      const SchermataRaccontoViaggio(
        viaggioId: 'v',
        da: DaDoveRacconto.passaporto,
        durata: null,
      ),
    );
    await aspetta(tester);
    expect(find.text('Tocca per andare avanti'), findsOneWidget);
    await avanti(tester);
    expect(find.text('In due giorni'), findsOneWidget);
    await tester.tapAt(const Offset(40, 500));
    await aspetta(tester);
    expect(find.text('Tocca per andare avanti'), findsOneWidget);
  });

  testWidgets('senza toccare va avanti da solo, e al finale si ferma', (
    tester,
  ) async {
    await viaggio(tester);
    await ambiente.monta(
      tester,
      const SchermataRaccontoViaggio(
        viaggioId: 'v',
        da: DaDoveRacconto.passaporto,
      ),
    );
    await aspetta(tester);
    await tester.pumpAndSettle();
    expect(find.text('Porto, fatto.'), findsOneWidget);
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('Porto, fatto.'), findsOneWidget);
  });

  testWidgets('con le foto del telefono: le proposte vicino alle tappe, poi '
      'se ne scelgono fino a tre, che restano sul telefono', (tester) async {
    final semantica = tester.ensureSemantics();
    await viaggio(tester);
    final giorno = oggi.add(const Duration(days: -2));
    ambiente.foto
      ..stato = PermessoFoto.tutte
      ..foto.addAll([
        (
          id: 'ribeira',
          scattata: DateTime(giorno.year, giorno.month, giorno.day, 11),
          posto: ribeira,
        ),
        (
          id: 'clerigos',
          scattata: DateTime(giorno.year, giorno.month, giorno.day, 16),
          posto: clerigos,
        ),
        (
          id: 'lontana',
          scattata: DateTime(giorno.year, giorno.month, giorno.day, 18),
          posto: (lat: 41.30, lon: -8.60),
        ),
      ]);
    await ambiente.monta(
      tester,
      const SchermataRaccontoViaggio(
        viaggioId: 'v',
        da: DaDoveRacconto.passaporto,
        durata: null,
      ),
    );
    await aspetta(tester);
    await avanti(tester);
    await avanti(tester);

    expect(
      find.text('Dalle tue foto di quei giorni, vicino alle tappe'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Una tua foto del viaggio'), findsNWidgets(2));

    await tester.tap(find.text('Cambia i momenti'));
    await aspetta(tester);
    await tester.pumpAndSettle();
    expect(find.byType(SchermataMomenti), findsOneWidget);
    // Tutte e tre quelle dei giorni del viaggio, anche la lontana.
    expect(find.bySemanticsLabel(RegExp('^Foto, ')), findsNWidgets(3));
    await tester.tap(find.bySemanticsLabel(RegExp('^Foto, scelta per 1ª')));
    await tester.pump();
    await tester.tap(find.text('Fatto'));
    await aspetta(tester);
    await tester.pumpAndSettle();

    expect(await tester.runAsync(() => ambiente.archivio.momentiScelti('v')), [
      'clerigos',
    ]);
    expect(find.bySemanticsLabel('Una tua foto del viaggio'), findsOneWidget);
    final [scelti] = await eventi(tester, 'momenti_scelti');
    expect(scelti, {'viaggio_id': 'v', 'foto': 1});
    semantica.dispose();
  });

  testWidgets('«Aggiungi le tue foto» chiede il permesso solo allora, e lo '
      'misura', (tester) async {
    await viaggio(tester);
    ambiente.foto.risposta = PermessoFoto.negato;
    await ambiente.monta(
      tester,
      const SchermataRaccontoViaggio(
        viaggioId: 'v',
        da: DaDoveRacconto.passaporto,
        durata: null,
      ),
    );
    await aspetta(tester);
    await avanti(tester);
    await avanti(tester);
    expect(ambiente.foto.chieste, isNot(contains('permesso')));

    await tester.tap(find.text('Aggiungi le tue foto'));
    await aspetta(tester);
    expect(ambiente.foto.chieste, contains('permesso'));
    expect(find.text('Dal vostro programma'), findsOneWidget);
    final [permesso] = await eventi(tester, 'permesso_foto');
    expect(permesso, {'esito': 'negato'});
  });

  testWidgets('l\'immagine da condividere: cosa c\'è e cosa no; mai importi', (
    tester,
  ) async {
    await viaggio(tester);
    await ambiente.monta(
      tester,
      const SchermataRaccontoViaggio(
        viaggioId: 'v',
        da: DaDoveRacconto.passaporto,
        durata: null,
      ),
    );
    await aspetta(tester);
    for (var i = 0; i < 4; i++) {
      await avanti(tester);
    }
    await tester.tap(find.text('Condividi'));
    await aspetta(tester);
    await tester.pumpAndSettle();

    expect(find.byType(SchermataCondividiRacconto), findsOneWidget);
    expect(find.text('NON C\'È'), findsOneWidget);
    expect(find.text('Importi, orari, documenti'), findsOneWidget);
    final cartolina = find.byType(Cartolina);
    expect(cartolina, findsOneWidget);
    for (final segreto in ['€', '40', 'Marco', '10:30', '15:00']) {
      expect(
        find.descendant(of: cartolina, matching: find.textContaining(segreto)),
        findsNothing,
        reason: segreto,
      );
    }
    // Senza foto scelte non c'è l'interruttore.
    expect(find.text('Con le foto'), findsNothing);
  });

  testWidgets('dal viaggio concluso, la riga del racconto (tela, 192)', (
    tester,
  ) async {
    await viaggio(tester);
    await ambiente.monta(tester, const SchermataRiepilogo(viaggioId: 'v'));
    await aspetta(tester);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Rivedi il racconto'), 200);
    await tester.tap(find.text('Rivedi il racconto'));
    await aspetta(tester);
    expect(find.byType(SchermataRaccontoViaggio), findsOneWidget);
    final [aperto] = await eventi(tester, 'racconto_viaggio_aperto');
    expect(aperto['da'], 'riepilogo');
  });
}
