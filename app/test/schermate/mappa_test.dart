import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trolley/aspetto/elementi.dart';
import 'package:trolley/aspetto/segni_mappa.dart';
import 'package:trolley/dati/mappe.dart';
import 'package:trolley/dati/mappe_del_telefono.dart';
import 'package:trolley/dati/posizione.dart';
import 'package:trolley/dominio/calendario.dart';
import 'package:trolley/dominio/mezzi_pubblici.dart';
import 'package:trolley/dominio/tragitti.dart';
import 'package:trolley/dati/database.dart';
import 'package:trolley/dati/guida.dart';
import 'package:trolley/schermate/giornata.dart';
import 'package:trolley/schermate/mappa.dart';
import 'package:trolley/schermate/navigazione.dart';

import 'package:trolley/schermate/dettaglio_tappa.dart';

import '../aiuti.dart';
import '../dominio/mezzi_pubblici_test.dart' show rispostaDiGoogle;

/// La mappa (fase 3.2, 08-mappa.md; tela, 50–56): le tappe di oggi in
/// ordine, la prossima da segnare o da raggiungere, tutto il viaggio a
/// colori, gli indirizzi senza rete; la navigazione con l'arrivo; il posto
/// di una tappa cercato in «Dove?».
void main() {
  late Ambiente ambiente;

  setUp(() => ambiente = Ambiente());
  tearDown(() => ambiente.chiudi());

  final oggi = soloData(DateTime.now());
  String fra(int giorni) => scriviData(oggi.add(Duration(days: giorni)));
  DateTime alle(int ore, [int minuti = 0]) =>
      DateTime(oggi.year, oggi.month, oggi.day, ore, minuti);

  const lello = (lat: 41.14686, lon: -8.61479);
  const torre = (lat: 41.14573, lon: -8.61391);
  const ribeira = (lat: 41.14063, lon: -8.61307);

  /// Oggi: il Duomo già fatto, Lello alle 10:30, la torre alle 12, la cena
  /// senza un posto. Domani la Ribeira.
  final giornata = [
    rigaDiTappa(
      'duomo',
      viaggio: 'v',
      giorno: 'g2',
      titolo: 'Sé do Porto',
      durata: 60,
      stato: 'completata',
      lat: 41.1428,
      lon: -8.6113,
    ),
    rigaDiTappa(
      'lello',
      viaggio: 'v',
      giorno: 'g2',
      ordine: 2,
      titolo: 'Livraria Lello',
      durata: 60,
      ora: '10:30:00',
      luogo: 'Rua das Carmelitas 144, Porto',
      lat: lello.lat,
      lon: lello.lon,
    ),
    rigaDiTappa(
      'torre',
      viaggio: 'v',
      giorno: 'g2',
      ordine: 3,
      titolo: 'Torre dos Clérigos',
      ora: '12:00:00',
      luogo: 'Rua de São Filipe de Nery',
      lat: torre.lat,
      lon: torre.lon,
    ),
    rigaDiTappa(
      'cena',
      viaggio: 'v',
      giorno: 'g2',
      ordine: 4,
      titolo: 'Cena',
      tipo: 'pasto',
      durata: 90,
      luogo: 'Rua das Flores',
    ),
    rigaDiTappa(
      'ribeira',
      viaggio: 'v',
      giorno: 'g3',
      titolo: 'Cais da Ribeira',
      tipo: 'passeggiata',
      durata: 60,
      lat: ribeira.lat,
      lon: ribeira.lon,
    ),
  ];

  /// Porto, cominciato ieri: oggi è il giorno 2 di 3. O fra un mese.
  Future<void> viaggio(WidgetTester tester, {int inizio = -1}) async {
    ambiente.server
      ..viaggi.add(
        rigaViaggio(
          'v',
          stato: 'definito',
          inizio: fra(inizio),
          fine: fra(inizio + 2),
        ),
      )
      ..partecipazioni.add(rigaPartecipazione('v'))
      ..giorni.addAll([
        rigaGiorno('v', fra(inizio), '10:00:00', '24:00:00', id: 'g1'),
        rigaGiorno('v', fra(inizio + 1), '09:00:00', '24:00:00', id: 'g2'),
        rigaGiorno('v', fra(inizio + 2), '00:00:00', '18:00:00', id: 'g3'),
      ])
      // Copie: il server finto cambia le righe che riceve.
      ..tappe.addAll([
        for (final t in giornata) {...t},
      ]);
    await ambiente.accedi(tester: tester);
    await tester.runAsync(ambiente.archivio.aggiornaCopia);
  }

  /// Lascia arrivare le scritture: il database vero non avanza nel tempo
  /// finto dei test.
  Future<void> aspetta(WidgetTester tester) async {
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Future<void> mappa(WidgetTester tester, {String? giorno}) async {
    await ambiente.monta(
      tester,
      SchermataMappa(
        viaggioId: 'v',
        giornoId: giorno,
        orologio: () => alle(10),
      ),
    );
    await aspetta(tester);
  }

  Finder segno(String id) => find.byKey(ValueKey('segno-$id'));

  /// Gli eventi in attesa e quelli già partiti, per nome.
  Future<List<(String, Map<String, dynamic>)>> eventi(
    WidgetTester tester,
  ) async => [
    for (final e in await ambiente.eventi(tester))
      (e.nome, jsonDecode(e.proprieta) as Map<String, dynamic>),
    for (final r in ambiente.server.chiamate('POST', '/rest/v1/evento'))
      for (final e in (jsonDecode(r.body) as List).cast<Map<String, dynamic>>())
        (e['nome'] as String, e['proprieta'] as Map<String, dynamic>),
  ];

  Future<Map<String, dynamic>> evento(WidgetTester tester, String nome) async =>
      (await eventi(tester)).singleWhere((e) => e.$1 == nome).$2;

  Future<String?> statoDi(WidgetTester tester, String id) async =>
      (await tester.runAsync(
        () => (ambiente.db.select(
          ambiente.db.tappe,
        )..where((t) => t.id.equals(id))).getSingle(),
      ))!.stato;

  group('la mappa del giorno', () {
    testWidgets('le tappe di oggi sulla mappa, numerate; quella senza posto '
        'si dice; la prossima in basso con «Portami», «Fatta», «Salta»', (
      tester,
    ) async {
      await viaggio(tester);
      await mappa(tester);

      // Tre di oggi hanno un posto; la cena no, e domani non c'è.
      expect(find.byType(SegnoSullaMappa), findsNWidgets(3));
      expect(segno('cena'), findsNothing);
      expect(segno('ribeira'), findsNothing);
      expect(find.textContaining('4 tappe · 1 senza posto'), findsOneWidget);
      expect(find.text('Oggi'), findsOneWidget);

      expect(find.text('Livraria Lello'), findsOneWidget);
      expect(find.text('Prossima · 10:30 · Visita · 1 h'), findsOneWidget);
      expect(find.text('Portami'), findsOneWidget);
      expect(find.text('Fatta'), findsOneWidget);
      expect(find.text('Salta'), findsOneWidget);
      // La mappa di Google ha il suo marchio: niente ringraziamenti nostri.
      expect(find.textContaining('Mappe finte'), findsNothing);
      // La linea della giornata, e l'inquadratura sulle tappe.
      expect(ambiente.mappe.linee, isNotEmpty);
      expect(ambiente.mappe.inquadrature.last.length, greaterThan(1));
    });

    testWidgets('«Fatta» dalla mappa segna la tappa in un tocco, e la '
        'prossima diventa quella dopo', (tester) async {
      await viaggio(tester);
      await mappa(tester);

      await tester.tap(find.text('Fatta'));
      await aspetta(tester);

      expect(await statoDi(tester, 'lello'), 'completata');
      expect(find.text('Torre dos Clérigos'), findsOneWidget);
      final segnata = (await ambiente.eventi(tester))
          .where((e) => e.nome == 'tappa_marcata')
          .single;
      expect(jsonDecode(segnata.proprieta), {
        'viaggio_id': 'v',
        'durante_il_viaggio': true,
        'da': 'app',
      });
    });

    testWidgets('toccare una tappa apre la sua scheda: ora, durata, tipo, '
        'dove; e da lì la tappa intera', (tester) async {
      await viaggio(tester);
      await mappa(tester);

      await tester.tap(segno('torre'));
      await tester.pumpAndSettle();

      expect(find.text('Torre dos Clérigos'), findsOneWidget);
      expect(find.text('ORA'), findsOneWidget);
      expect(find.text('12:00'), findsOneWidget);
      expect(find.text('1 h 30'), findsOneWidget);
      expect(find.text('Visita'), findsOneWidget);
      expect(find.text('Rua de São Filipe de Nery'), findsOneWidget);

      await tester.tap(find.text('Apri la tappa'));
      await tester.pumpAndSettle();
      // Il dettaglio della tappa (tela, 156); la matita apre il foglio.
      expect(find.byType(SchermataDettaglioTappa), findsOneWidget);
      expect(find.text('Portami lì'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Modifica'));
      await tester.pumpAndSettle();
      expect(find.text('La tappa'), findsOneWidget);
    });

    testWidgets('tutto il viaggio: un colore per giorno, e le tappe senza '
        'posto si dicono invece di sparire', (tester) async {
      await viaggio(tester);
      await mappa(tester);

      await tester.tap(find.text('Tutto il viaggio'));
      await tester.pumpAndSettle();

      expect(find.byType(SegnoSullaMappa), findsNWidgets(4));
      expect(segno('ribeira'), findsOneWidget);
      expect(
        find.text(
          'Una tappa non ha un posto riconoscibile: sta nell\'itinerario, '
          'non qui.',
        ),
        findsOneWidget,
      );
      // Toccare un giorno torna a quel giorno.
      final domani = oggi.add(const Duration(days: 1));
      await tester.tap(find.textContaining('${domani.day}').last);
      await tester.pumpAndSettle();
      expect(find.byType(SegnoSullaMappa), findsOneWidget);
      expect(segno('ribeira'), findsOneWidget);
    });

    testWidgets('il logo di Google va in basso al centro: la zona che gli '
        'si lascia è uguale ai due lati', (tester) async {
      await viaggio(tester);
      await mappa(tester);
      final zona = ambiente.mappe.zonaDelLogo!;
      expect(zona.left, greaterThan(0));
      expect(zona.left, zona.right);
    });

    testWidgets('la mappa vista con delle tappe è la funzione usata; la '
        'mappa di Google sul telefono non costa niente', (tester) async {
      await viaggio(tester);
      await mappa(tester);

      await tester.pumpWidget(const SizedBox());
      await aspetta(tester);

      expect(await evento(tester, 'funzione_usata_nel_viaggio'), {
        'viaggio_id': 'v',
        'funzione': 'mappa',
      });
      expect(
        (await ambiente.eventi(tester)).where((e) => e.nome == 'consumo_mappe'),
        isEmpty,
      );
    });
  });

  group('quale viaggio', () {
    testWidgets('la mappa dice quale viaggio mostra, e lo si cambia '
        'dall\'alto: in corso, in programma, conclusi; le idee no', (
      tester,
    ) async {
      ambiente.server
        ..viaggi.addAll([
          rigaViaggio(
            'l',
            stato: 'definito',
            citta: 'Londra',
            paese: 'GB',
            inizio: fra(40),
            fine: fra(42),
          ),
          rigaViaggio('idea', citta: 'Oslo', paese: 'NO'),
        ])
        ..partecipazioni.addAll([
          rigaPartecipazione('l'),
          rigaPartecipazione('idea'),
        ])
        ..giorni.add(rigaGiorno('l', fra(40), '00:00:00', '24:00:00', id: 'lg'))
        ..tappe.add(
          rigaDiTappa(
            'ben',
            viaggio: 'l',
            giorno: 'lg',
            titolo: 'Big Ben',
            lat: 51.5007,
            lon: -0.1246,
          ),
        );
      await viaggio(tester);
      await mappa(tester);

      expect(find.text('Porto'), findsOneWidget);
      expect(segno('lello'), findsOneWidget);
      await tester.tap(find.text('Porto'));
      await tester.pumpAndSettle();

      expect(find.text('Quale viaggio?'), findsOneWidget);
      expect(find.text('IN CORSO'), findsOneWidget);
      expect(find.text('IN PROGRAMMA'), findsOneWidget);
      expect(find.text('Oslo'), findsNothing);
      expect(find.textContaining('5 tappe, 4 sulla mappa'), findsOneWidget);
      await tester.tap(find.text('Londra'));
      await aspetta(tester);

      expect(find.text('Quale viaggio?'), findsNothing);
      expect(find.text('Londra'), findsOneWidget);
      expect(segno('ben'), findsOneWidget);
      expect(segno('lello'), findsNothing);
      // Un viaggio che deve ancora cominciare: niente «prossima» da segnare.
      expect(find.text('Fatta'), findsNothing);
    });
  });

  group('dove sei (CR-02, regola 8; tela, 159)', () {
    // Un po' più a nord di Lello.
    const qui = (lat: 41.1500, lon: -8.6150);

    Future<void> conLaPosizione(WidgetTester tester, {String? mezzo}) async {
      await viaggio(tester);
      if (mezzo != null) {
        await tester.runAsync(
          () =>
              (ambiente.db.update(ambiente.db.tappe)
                    ..where((t) => t.id.equals('lello')))
                  .write(TappeCompanion(mezzo: Value(mezzo))),
        );
      }
      await mappa(tester);
      ambiente.posizione.vai(qui);
      await aspetta(tester);
    }

    testWidgets('con la posizione si apre su di te e sulla tappa dopo, con '
        'il tragitto e quanto ci vuole', (tester) async {
      await conLaPosizione(tester, mezzo: 'a_piedi');

      expect(find.text('Dove sei'), findsOneWidget);
      expect(find.text('Viaggio'), findsOneWidget);
      expect(ambiente.mappe.inquadrature.last, [qui, lello]);
      final linea = ambiente.mappe.linee.single;
      expect(linea.id, 'da-qui');
      expect(linea.punti, [qui, lello]);
      expect(find.byType(SegnoTragitto), findsOneWidget);
      expect(find.text('Alle 10:30 · 10 min a piedi da qui'), findsOneWidget);
      // Le altre tappe di oggi restano, la prossima da segnare anche.
      expect(find.byType(SegnoSullaMappa), findsNWidgets(3));
      expect(find.text('Fatta'), findsOneWidget);
    });

    testWidgets('senza mezzo, la distanza; nessun tempo sulla mappa', (
      tester,
    ) async {
      await conLaPosizione(tester);
      expect(find.byType(SegnoTragitto), findsNothing);
      expect(ambiente.mappe.linee.single.id, 'da-qui');
      expect(find.textContaining(' m da qui'), findsOneWidget);
    });

    testWidgets('«Oggi» e «Viaggio» allargano, e si misura; ritoccando la '
        'Mappa si torna su di te', (tester) async {
      await conLaPosizione(tester, mezzo: 'a_piedi');

      await tester.tap(find.text('Oggi'));
      await aspetta(tester);
      expect(ambiente.mappe.inquadrature.last.length, 3);
      expect(ambiente.mappe.linee.map((l) => l.id), isNot(contains('da-qui')));
      expect(find.text('Prossima · 10:30 · Visita · 1 h'), findsOneWidget);

      await tester.tap(find.text('Viaggio'));
      await aspetta(tester);
      expect(find.byType(SegnoSullaMappa), findsNWidgets(4));

      final scelte = [
        for (final e in await eventi(tester))
          if (e.$1 == 'vista_mappa_scelta') e.$2,
      ];
      expect(scelte, [
        {'viaggio_id': 'v', 'vista': 'giorno', 'da': 'dove_sei'},
        {'viaggio_id': 'v', 'vista': 'viaggio', 'da': 'giorno'},
      ]);

      await tester.tap(find.text('Dove sei'));
      await aspetta(tester);
      expect(ambiente.mappe.inquadrature.last, [qui, lello]);
    });

    testWidgets('prima del viaggio niente «Dove sei»: il giorno come prima', (
      tester,
    ) async {
      await viaggio(tester, inizio: 30);
      await mappa(tester);
      ambiente.posizione.vai(qui);
      await aspetta(tester);
      expect(find.text('Dove sei'), findsNothing);
      expect(find.text('Tutto il viaggio'), findsOneWidget);
    });
  });

  group('la posizione', () {
    testWidgets('mentre il viaggio è in corso il permesso si chiede, dopo '
        'aver detto a cosa serve, e il puntino compare', (tester) async {
      ambiente.posizione.stato = PermessoPosizione.daChiedere;
      await viaggio(tester);
      await mappa(tester);

      // Prima di iOS, a cosa serve (tela, 58).
      expect(ambiente.posizione.richieste, 0);
      expect(find.text('Sei davvero a Porto?'), findsOneWidget);
      await tester.tap(find.text('Continua'));
      await aspetta(tester);

      expect(ambiente.posizione.richieste, 1);
      expect(find.byType(PuntinoPosizione), findsNothing);
      ambiente.posizione.vai((lat: 41.1470, lon: -8.6160));
      await tester.pumpAndSettle();
      expect(find.byType(PuntinoPosizione), findsOneWidget);
    });

    testWidgets('con il permesso negato la mappa funziona lo stesso, senza '
        'puntino', (tester) async {
      ambiente.posizione.stato = PermessoPosizione.negato;
      await viaggio(tester);
      await mappa(tester);

      // Si dice una volta che il viaggio non sarà verificato (tela, 59).
      expect(find.text('Va bene anche così'), findsOneWidget);
      await tester.tap(find.text('Ho capito'));
      await aspetta(tester);

      expect(ambiente.posizione.seguita, isFalse);
      expect(find.byType(SegnoSullaMappa), findsNWidgets(3));
    });

    testWidgets('prima della partenza la posizione non si chiede', (
      tester,
    ) async {
      ambiente.posizione.stato = PermessoPosizione.daChiedere;
      await viaggio(tester, inizio: 30);
      await mappa(tester);

      expect(ambiente.posizione.richieste, 0);
      // Si apre sul primo giorno, e non c'è una prossima da segnare.
      expect(find.text('Fatta'), findsNothing);
    });
  });

  group('senza la mappa', () {
    testWidgets('senza rete restano gli indirizzi, da aprire nelle Mappe del '
        'telefono', (tester) async {
      await viaggio(tester);
      ambiente.rete.disponibile = false;
      await mappa(tester);

      expect(find.text('La mappa ha bisogno della rete'), findsOneWidget);
      expect(find.text('Sei offline'), findsOneWidget);
      expect(find.text('Rua das Carmelitas 144, Porto'), findsOneWidget);
      expect(find.byType(SegnoSullaMappa), findsNothing);

      await tester.tap(find.text('Mappe').first);
      await tester.pumpAndSettle();
      final aperta = ambiente.mappeDelTelefono.aperte.single;
      expect(aperta.nome, 'Sé do Porto');
      expect(aperta.posto, (lat: 41.1428, lon: -8.6113));

      final senza = (await ambiente.eventi(tester))
          .where((e) => e.nome == 'apertura_senza_rete')
          .single;
      expect(jsonDecode(senza.proprieta)['schermata'], 'mappa');
    });

    testWidgets('senza fornitore lo stesso, detto diversamente', (
      tester,
    ) async {
      await viaggio(tester);
      ambiente.mappe.disponibili = false;
      await mappa(tester);

      expect(find.text('La mappa non è disponibile'), findsOneWidget);
      expect(find.text('Sei offline'), findsNothing);
    });

    testWidgets('«Portami» senza il permesso di posizione: ti portano le '
        'Mappe del telefono', (tester) async {
      ambiente.posizione.stato = PermessoPosizione.negato;
      await viaggio(tester);
      await mappa(tester);
      await tester.tap(find.text('Ho capito'));
      await aspetta(tester);

      await tester.tap(find.text('Portami'));
      await tester.pumpAndSettle();

      final aperta = ambiente.mappeDelTelefono.aperte.single;
      expect(aperta.nome, 'Livraria Lello');
      expect(aperta.posto, lello);
      expect(find.byType(SchermataNavigazione), findsNothing);
    });
  });

  group('la guida', () {
    Future<void> portami(WidgetTester tester) async {
      await viaggio(tester);
      await mappa(tester);
      await tester.tap(find.text('Portami'));
      await aspetta(tester);
    }

    testWidgets('«Portami»: la guida di Google dentro Trolley, verso la '
        'tappa, con la nostra scheda in basso (tela, 163)', (tester) async {
      await portami(tester);

      expect(find.byType(SchermataNavigazione), findsOneWidget);
      final guida = ambiente.guida;
      expect(guida.preparazioni, 1);
      // Prima di partire il server conta la destinazione, per il viaggio.
      expect(ambiente.mappe.guide, ['v']);
      final partita = guida.partite.single;
      expect(partita.titolo, 'Livraria Lello');
      expect(partita.posto, lello);
      expect(partita.placeId, isNull);
      // Sulla mappa, il segno della tappa: il nostro.
      expect(guida.segni.single.posto, lello);
      // L'intestazione è nostra anche mentre si cammina (tela, 163).
      expect(find.text('Si parte'), findsOneWidget);
      expect(find.text('Apri in Google Maps'), findsOneWidget);
      guida.indica(
        const Indicazione(
          svolta: Svolta.aDestra,
          testo: 'Svolta a destra in Rua das Carmelitas',
          metri: 118,
        ),
      );
      await aspetta(tester);
      expect(find.text('120 m'), findsOneWidget);
      expect(
        find.text('Svolta a destra in Rua das Carmelitas'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.turn_right_rounded), findsOneWidget);
      expect(find.text('Rua das Carmelitas 144, Porto'), findsOneWidget);

      guida.manca(450, const Duration(minutes: 6));
      await aspetta(tester);
      expect(find.textContaining('6 min · arrivi alle'), findsOneWidget);
    });

    testWidgets('spostata la mappa, il pulsante tondo la riporta dove si '
        'è', (tester) async {
      await portami(tester);
      // Partita la guida, la mappa segue la persona da sola.
      expect(ambiente.guida.seguimi, 1);
      expect(find.bySemanticsLabel('Torna dove sei'), findsNothing);

      ambiente.guida.spostaLaMappa();
      await aspetta(tester);
      await tester.tap(find.bySemanticsLabel('Torna dove sei'));
      await aspetta(tester);

      expect(ambiente.guida.seguimi, 2);
      expect(find.bySemanticsLabel('Torna dove sei'), findsNothing);
    });

    testWidgets('la posizione del telefono arriva alla mappa della guida, '
        'per il puntino', (tester) async {
      await portami(tester);
      const qui = (lat: 41.1475, lon: -8.6160);
      ambiente.posizione.vai(qui);
      await aspetta(tester);
      expect(ambiente.guida.qui, qui);

      // E dove punta, per il cono.
      ambiente.posizione.gira(135);
      await aspetta(tester);
      expect(ambiente.guida.verso, 135);
    });

    testWidgets('il mezzo sta nella scheda: cambiato, la strada si '
        'ricalcola e il mezzo resta nella tappa (tela, 171–172)', (
      tester,
    ) async {
      await portami(tester);
      final guida = ambiente.guida;
      expect(guida.partite.single.mezzo, Mezzo.aPiedi);
      expect(find.bySemanticsLabel('A piedi: cambia il mezzo'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('A piedi: cambia il mezzo'));
      await tester.pumpAndSettle();
      expect(find.text('Come ci vai?'), findsOneWidget);
      expect(find.text('Il percorso a passi'), findsWidgets);
      expect(find.text('Guida come in bici'), findsOneWidget);

      await tester.tap(find.text('In bici'));
      await aspetta(tester);

      // La strada di nuovo, in bici, contata sul tetto un'altra volta.
      expect(guida.partite.map((p) => p.mezzo), [Mezzo.aPiedi, Mezzo.bici]);
      expect(ambiente.mappe.guide, ['v', 'v']);
      final lello = ambiente.server.tappe.singleWhere(
        (t) => t['id'] == 'lello',
      );
      expect(lello['mezzo'], 'bici');
      expect(find.bySemanticsLabel('In bici: cambia il mezzo'), findsOneWidget);
      expect(await evento(tester, 'tragitto_sistemato'), {
        'viaggio_id': 'v',
        'mezzo': 'bici',
        'prima': 'nessuno',
        'da': 'guida',
        'non_ci_stava': false,
      });

      // Arrivati, la si segna con la versione nuova: niente due versioni.
      guida.arriva();
      await aspetta(tester);
      await tester.tap(find.text('Fatta').last);
      await aspetta(tester);
      expect(await statoDi(tester, 'lello'), 'completata');
    });

    Finder intestazione(String testo) => find.textContaining(testo);

    testWidgets('con i mezzi, la stessa schermata della guida: la mappa '
        'live con la linea e le fermate, il passo di adesso in alto, da '
        'dove si è arrotondato a circa cento metri (tela, 164)', (
      tester,
    ) async {
      // A Copenaghen, come il percorso finto.
      ambiente.posizione.dove = (lat: 55.68012, lon: 12.58061);
      ambiente.mappe.percorsoMezzi = percorsoDaGoogle(rispostaDiGoogle());
      await portami(tester);
      await tester.tap(find.bySemanticsLabel('A piedi: cambia il mezzo'));
      await tester.pumpAndSettle();
      expect(find.text('Il percorso a passi'), findsOneWidget);
      await tester.tap(find.text('Con i mezzi'));
      await aspetta(tester);

      // La stessa schermata: la guida di Google si ferma, i passi seguono.
      expect(find.byType(SchermataNavigazione), findsOneWidget);
      expect(ambiente.guida.fermate, 1);
      expect(ambiente.guida.partite, hasLength(1));
      final lello = ambiente.server.tappe.singleWhere(
        (t) => t['id'] == 'lello',
      );
      expect(lello['mezzo'], 'mezzi');
      final chiesto = ambiente.mappe.mezziChiesti.single;
      expect(chiesto.da, (lat: 55.68, lon: 12.581));
      expect(chiesto.a, (lat: 41.14686, lon: -8.61479));

      expect(find.text('4 min'), findsOneWidget);
      expect(
        intestazione('A piedi fino a Kongens Nytorv · 300 m'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Con i mezzi: cambia il mezzo'),
        findsOneWidget,
      );
      expect(find.textContaining('arrivi alle'), findsOneWidget);
      expect(find.text('Apri in Google Maps'), findsOneWidget);
      // Sulla mappa la linea, i cambi di mezzo (si sale sulla M1, si cambia
      // sul 5C, si scende e si va a piedi), la tappa e il puntino.
      expect(ambiente.mappe.linee.single.punti, hasLength(3));
      expect(find.byKey(const ValueKey('cambio-0')), findsOneWidget);
      expect(find.byKey(const ValueKey('cambio-2')), findsOneWidget);
      expect(find.byKey(const ValueKey('cambio-3')), findsNothing);
      expect(
        ambiente.mappe.segni.map((s) => s.aspetto),
        containsAll([
          'cambio|metro|M1|false',
          'cambio|bus|5C|true',
          'cambio|piedi',
        ]),
      );

      // «Tutti i passi»: il percorso intero, in un foglio sopra la mappa.
      await tester.tap(find.bySemanticsLabel('Tutti i passi'));
      await tester.pumpAndSettle();
      expect(find.text('Fino a Livraria Lello'), findsOneWidget);
      expect(find.text('Metro M1'), findsOneWidget);
      expect(find.text('Bus 5C'), findsOneWidget);
      expect(find.text('Adesso'), findsOneWidget);
      expect(find.textContaining('dalla metro al bus 5C'), findsOneWidget);
      expect(find.text('Google Maps'), findsOneWidget);
      expect((await evento(tester, 'passi_dei_mezzi_aperti')), {
        'viaggio_id': 'v',
        'passi': 4,
        'cambi': 1,
      });
      await tester.tap(find.text('Chiudi'));
      await tester.pumpAndSettle();
      expect(find.text('Fino a Livraria Lello'), findsNothing);
      expect(find.byKey(const ValueKey('tappa')), findsOneWidget);
      expect(find.byKey(const ValueKey('qui')), findsOneWidget);
      // Né voce né 2D/3D: la guida di Google non c'è.
      expect(find.bySemanticsLabel('Togli la voce'), findsNothing);
      // Lo stesso evento può passare due volte dall'invio: il server lo
      // tiene una (stesso id).
      expect(
        (await eventi(tester))
            .firstWhere((e) => e.$1 == 'percorso_coi_mezzi')
            .$2,
        {
          'viaggio_id': 'v',
          'da': 'guida',
          'esito': 'ok',
          'passi': 4,
          'cambi': 1,
        },
      );
    });

    testWidgets('«Portami» su una tappa con i mezzi parte coi passi, senza '
        'la guida di Google; il passo di adesso segue la posizione, e si '
        'torna a piedi', (tester) async {
      ambiente.posizione.dove = (lat: 55.6801, lon: 12.5805);
      ambiente.mappe.percorsoMezzi = percorsoDaGoogle(rispostaDiGoogle());
      await viaggio(tester);
      ambiente.server.tappe.singleWhere((t) => t['id'] == 'lello')['mezzo'] =
          'mezzi';
      await tester.runAsync(ambiente.archivio.aggiornaCopia);
      await mappa(tester);
      await tester.tap(find.text('Portami'));
      await aspetta(tester);

      expect(find.byType(SchermataNavigazione), findsOneWidget);
      expect(ambiente.guida.preparazioni, 0);
      expect(ambiente.guida.partite, isEmpty);
      expect(intestazione('A piedi fino a Kongens Nytorv'), findsOneWidget);

      ambiente.posizione.vai((lat: 55.6820, lon: 12.5780));
      await aspetta(tester);
      // «Metro M1», o «M1 fra 3 min» se non è ancora partita.
      expect(find.textContaining(RegExp('Metro M1|M1 fra')), findsOneWidget);
      expect(
        intestazione(
          'Direzione Vanløse · da Kongens Nytorv · 3 fermate · scendi a '
          'Nørreport',
        ),
        findsOneWidget,
      );
      expect((await evento(tester, 'percorso_coi_mezzi'))['da'], 'portami');

      // A piedi: la guida di Google riparte nella stessa schermata.
      await tester.tap(find.bySemanticsLabel('Con i mezzi: cambia il mezzo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('A piedi'));
      await aspetta(tester);
      expect(ambiente.guida.preparazioni, 1);
      expect(ambiente.guida.partite.single.mezzo, Mezzo.aPiedi);
      expect(find.textContaining(RegExp('Metro M1|M1 fra')), findsNothing);
    });

    testWidgets('se Google non trova un percorso coi mezzi lo dice, e resta '
        'Google Maps sui mezzi', (tester) async {
      ambiente.posizione.dove = (lat: 41.1475, lon: -8.6160);
      await viaggio(tester);
      ambiente.server.tappe.singleWhere((t) => t['id'] == 'lello')['mezzo'] =
          'mezzi';
      await tester.runAsync(ambiente.archivio.aggiornaCopia);
      await mappa(tester);
      await tester.tap(find.text('Portami'));
      await aspetta(tester);

      expect(find.text('Niente strada'), findsOneWidget);
      expect(
        intestazione('Google non trova un percorso con i mezzi'),
        findsOneWidget,
      );
      await tester.tap(find.text('Apri in Google Maps'));
      await aspetta(tester);
      expect(ambiente.mappeDelTelefono.aperte.single.mezzo, Mezzo.mezzi);
      expect((await evento(tester, 'percorso_coi_mezzi'))['esito'], 'nessuno');
    });

    testWidgets('in taxi, il tasto per l\'app del taxi che il telefono ha; '
        'a piedi no (tela, 174)', (tester) async {
      ambiente.mappeDelTelefono.app
        ..add(const AppDelMezzo('Uber', 'uber://'))
        ..add(const AppDelMezzo('Lime', 'lime://'));
      await portami(tester);
      expect(find.textContaining('Chiama un taxi'), findsNothing);

      await tester.tap(find.bySemanticsLabel('A piedi: cambia il mezzo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('In taxi'));
      await aspetta(tester);

      expect(ambiente.guida.partite.last.mezzo, Mezzo.taxi);
      await tester.tap(find.text('Chiama un taxi con Uber'));
      await aspetta(tester);
      expect(ambiente.mappeDelTelefono.appAperte.single.nome, 'Uber');
      expect(await evento(tester, 'app_del_mezzo_aperta'), {
        'viaggio_id': 'v',
        'mezzo': 'taxi',
        'app': 'Uber',
      });
    });

    testWidgets('la voce si toglie e si rimette dal pulsante', (tester) async {
      await portami(tester);
      expect(ambiente.guida.voceAccesa, isTrue);

      await tester.tap(find.bySemanticsLabel('Togli la voce'));
      await aspetta(tester);
      expect(ambiente.guida.voceAccesa, isFalse);

      await tester.tap(find.bySemanticsLabel('Rimetti la voce'));
      await aspetta(tester);
      expect(ambiente.guida.voceAccesa, isTrue);
    });

    testWidgets('la voce spenta resta spenta alla guida dopo', (tester) async {
      await portami(tester);
      await tester.tap(find.bySemanticsLabel('Togli la voce'));
      await aspetta(tester);
      await tester.tap(find.text('Fine'));
      await aspetta(tester);

      ambiente.guida.voceAccesa = true;
      await tester.tap(find.text('Portami'));
      await aspetta(tester);
      expect(ambiente.guida.voceAccesa, isFalse);
      expect(find.bySemanticsLabel('Rimetti la voce'), findsOneWidget);
    });

    testWidgets('2D e 3D dal pulsante, e il telefono se lo ricorda', (
      tester,
    ) async {
      await portami(tester);
      expect(ambiente.guida.inclinata, isTrue);
      expect(find.text('2D'), findsOneWidget);

      await tester.tap(find.text('2D'));
      await aspetta(tester);
      expect(ambiente.guida.inclinata, isFalse);
      expect(find.text('3D'), findsOneWidget);

      await tester.tap(find.text('Fine'));
      await aspetta(tester);
      await tester.tap(find.text('Portami'));
      await aspetta(tester);
      // La vista riparte in 2D.
      expect(ambiente.guida.inclinata, isFalse);
      expect(find.text('3D'), findsOneWidget);
    });

    testWidgets('anche se la guida non parte, il pulsante tondo porta dove '
        'si è', (tester) async {
      ambiente.guida.partenza = EsitoGuida.nonTrovata;
      await portami(tester);

      expect(find.text('Niente strada'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Torna dove sei'));
      await aspetta(tester);
      expect(ambiente.guida.seguimi, 1);
    });

    testWidgets('una tappa con il posto di Google va al suo place_id', (
      tester,
    ) async {
      final prima = giornata[1];
      giornata[1] = {
        ...prima,
        'place_id': 'ChIJ-lello',
        'coordinate_il': prima['creato_il'],
      };
      addTearDown(() => giornata[1] = prima);
      await portami(tester);
      expect(ambiente.guida.partite.single.placeId, 'ChIJ-lello');
    });

    testWidgets('all\'arrivo «Sei qui» propone di segnarla: un tocco, e la '
        'guida si chiude', (tester) async {
      await portami(tester);

      ambiente.guida.arriva();
      await aspetta(tester);
      expect(find.text('SEI QUI'), findsOneWidget);

      await tester.tap(find.text('Fatta').last);
      await aspetta(tester);

      expect(find.byType(SchermataNavigazione), findsNothing);
      expect(ambiente.guida.fermate, 1);
      expect(await statoDi(tester, 'lello'), 'completata');
    });

    testWidgets('«Apri in Google Maps» c\'è sempre, e «Fine» torna alla '
        'mappa; la destinazione si conta', (tester) async {
      await portami(tester);

      await tester.tap(find.text('Apri in Google Maps'));
      await tester.pumpAndSettle();
      final aperta = ambiente.mappeDelTelefono.aperte.single;
      expect(aperta.posto, lello);
      expect(aperta.conGoogle, isTrue);

      await tester.tap(find.text('Fine'));
      await aspetta(tester);
      expect(find.byType(SchermataNavigazione), findsNothing);
      expect(find.byType(SchermataMappa), findsOneWidget);
      expect(ambiente.guida.fermate, 1);

      expect((await evento(tester, 'consumo_mappe'))['destinazioni'], 1);
    });

    testWidgets('senza le condizioni di Google la guida non parte, e non si '
        'conta niente: restano le Mappe', (tester) async {
      ambiente.guida.preparata = EsitoGuida.condizioniRifiutate;
      await portami(tester);

      expect(find.text('Niente strada'), findsOneWidget);
      expect(
        find.textContaining('Senza le condizioni di Google'),
        findsOneWidget,
      );
      expect(find.text('Apri in Google Maps'), findsOneWidget);
      expect(ambiente.mappe.guide, isEmpty);
      expect(ambiente.guida.partite, isEmpty);
    });

    testWidgets('se Google non trova la strada lo dice, e restano le Mappe', (
      tester,
    ) async {
      ambiente.guida.partenza = EsitoGuida.nonTrovata;
      await portami(tester);

      expect(find.text('Niente strada'), findsOneWidget);
      expect(find.textContaining('Non c\'è una strada fino'), findsOneWidget);
      expect(find.text('Apri in Google Maps'), findsOneWidget);
    });

    testWidgets('al tetto di oggi la guida non parte: lo dice, e restano le '
        'Mappe (U.2)', (tester) async {
      ambiente.mappe.tetto = true;
      await portami(tester);

      expect(ambiente.mappe.viaggi, ['v']);
      expect(ambiente.guida.partite, isEmpty);
      expect(find.text('Niente strada'), findsOneWidget);
      expect(find.textContaining('le guide sono finite'), findsOneWidget);

      await tester.tap(find.text('Fine'));
      await aspetta(tester);
      expect((await evento(tester, 'consumo_mappe'))['fermati'], 1);
    });

    testWidgets('senza la guida su questo telefono, «Portami» apre le Mappe', (
      tester,
    ) async {
      ambiente.guida.disponibile = false;
      await viaggio(tester);
      await mappa(tester);
      await tester.tap(find.text('Portami'));
      await tester.pumpAndSettle();

      expect(find.byType(SchermataNavigazione), findsNothing);
      expect(ambiente.mappeDelTelefono.aperte.single.posto, lello);
    });
  });

  group('«Dove?»: il posto di una tappa', () {
    Finder pulsante(String etichetta) => find.descendant(
      of: find.byType(PulsanteGrande),
      matching: find.text(etichetta),
    );

    Future<void> nuovaTappa(WidgetTester tester) async {
      await viaggio(tester, inizio: 30);
      await ambiente.monta(
        tester,
        const SchermataGiornata(viaggioId: 'v', giornoId: 'g1'),
      );
      await tester.ensureVisible(pulsante('Aggiungi una tappa'));
      await tester.tap(pulsante('Aggiungi una tappa'));
      await tester.pumpAndSettle();
    }

    testWidgets('si cerca con Google vicino alle tappe del viaggio: la '
        'tappa tiene il place_id e le coordinate con la data, non il nome né '
        'l\'indirizzo (ADR-014)', (tester) async {
      ambiente.mappe.aggiungi(
        'Café Majestic',
        indirizzo: 'Rua de Santa Catarina 112, Porto',
        posto: (lat: 41.1468, lon: -8.6067),
      );
      ambiente.mappe.aggiungi(
        'Majestic Hotel',
        indirizzo: 'Avenida 5, Porto',
        posto: (lat: 41.15, lon: -8.6),
      );
      await nuovaTappa(tester);
      await tester.enterText(find.byType(TextField).first, 'Colazione');

      // Il campo, non la sua etichetta: «Facoltativo» è il segnaposto.
      await tester.tap(find.text('Facoltativo'));
      await tester.pumpAndSettle();
      expect(find.text('Vicino alle altre tappe del viaggio.'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, 'Majestic');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      // Una ricerca sola, quando si smette di scrivere.
      expect(ambiente.mappe.cercati, ['Majestic']);
      expect(ambiente.mappe.vicino.single, isNotNull);
      expect(find.text('Usa «Majestic» com\'è'), findsOneWidget);
      expect(find.text('Google Maps'), findsOneWidget);
      await tester.tap(find.text('Café Majestic'));
      await tester.pumpAndSettle();

      // Il posto scelto chiude la stessa sessione dei suggerimenti.
      final sessione = ambiente.mappe.sessioni.single;
      expect(sessione, isNotNull);
      expect(ambiente.mappe.postiChiesti, [(id: 'p-1', sessione: sessione)]);

      // Finché il foglio è aperto si vede il posto di Google.
      expect(
        find.text('Café Majestic, Rua de Santa Catarina 112, Porto'),
        findsOneWidget,
      );
      await tester.tap(pulsante('Aggiungi'));
      await aspetta(tester);

      final arrivata = ambiente.server.tappe.firstWhere(
        (t) => t['titolo'] == 'Colazione',
      );
      expect(arrivata['luogo_nome'], isNull);
      expect(arrivata['place_id'], 'p-1');
      expect((arrivata['lat'], arrivata['lon']), (41.1468, -8.6067));
      expect(DateTime.parse(arrivata['coordinate_il'] as String).isUtc, isTrue);
      final consumo = await evento(tester, 'consumo_mappe');
      expect((consumo['ricerche'], consumo['dettagli']), (1, 1));
    });

    testWidgets('se Google non dice dove sta il posto, il foglio resta aperto '
        'e lo dice', (tester) async {
      ambiente.mappe.luoghi.add(
        const Luogo(id: 'sparito', nome: 'Café Majestic'),
      );
      await nuovaTappa(tester);
      await tester.tap(find.text('Facoltativo'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Majestic');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Café Majestic'));
      await tester.pumpAndSettle();
      expect(find.text('La mappa non risponde.'), findsOneWidget);
      expect(find.text('Usa «Majestic» com\'è'), findsOneWidget);
    });

    Future<void> torreDiGoogle(WidgetTester tester) async {
      await viaggio(tester);
      ambiente.server.tappe.firstWhere((t) => t['id'] == 'torre')
        ..['luogo_nome'] = null
        ..['place_id'] = 'ChIJ-torre'
        ..['coordinate_il'] = DateTime.now().toUtc().toIso8601String()
        ..['versione'] = 99;
      await tester.runAsync(ambiente.archivio.aggiornaCopia);
    }

    testWidgets('il dettaglio di una tappa di Google: «Info» chiede a Google '
        'indirizzo, orari e descrizione, con la rete, e lo dice suo (tela, '
        '161)', (tester) async {
      ambiente.mappe.schedaDelPosto = (id) => SchedaPosto(
        id: id,
        indirizzo: 'R. de São Filipe de Nery, Porto',
        apertoOra: true,
        cambiaAlle: DateTime.utc(2026, 11, 26, 19),
        descrizione: 'Torre barocca del Settecento.',
      );
      await torreDiGoogle(tester);
      await ambiente.monta(
        tester,
        const SchermataDettaglioTappa(viaggioId: 'v', tappaId: 'torre'),
      );
      await aspetta(tester);

      expect(ambiente.mappe.schedeChieste, ['ChIJ-torre']);
      expect(find.text('R. de São Filipe de Nery, Porto'), findsOneWidget);
      expect(find.text('Aperto · fino alle 19:00'), findsOneWidget);
      expect(find.text('Torre barocca del Settecento.'), findsOneWidget);
      expect(find.text('Google Maps'), findsOneWidget);
      expect(find.text('Portami lì'), findsOneWidget);
    });

    testWidgets('«Mappa»: la mini mappa con il solo segno della tappa, e '
        'niente di Google accanto; tornando a «Info» non si richiede '
        '(tela, 162)', (tester) async {
      await torreDiGoogle(tester);
      await ambiente.monta(
        tester,
        const SchermataDettaglioTappa(viaggioId: 'v', tappaId: 'torre'),
      );
      await aspetta(tester);
      await tester.ensureVisible(find.text('Mappa'));
      await tester.tap(find.text('Mappa'));
      await aspetta(tester);

      expect(segno('torre'), findsOneWidget);
      expect(find.text('Via finta 1, Città'), findsNothing);
      expect(find.text('Google Maps'), findsNothing);
      expect(
        find.textContaining('Google non li lascia accanto alla mappa'),
        findsOneWidget,
      );

      await tester.tap(find.text('Info'));
      await aspetta(tester);
      expect(find.text('Via finta 1, Città'), findsOneWidget);
      expect(ambiente.mappe.schedeChieste, hasLength(1));
      expect(ambiente.mappe.consumo.schede, 1);
    });

    testWidgets('senza rete il dettaglio dice solo che è sulla mappa', (
      tester,
    ) async {
      await torreDiGoogle(tester);
      ambiente.rete.disponibile = false;
      await ambiente.monta(
        tester,
        const SchermataDettaglioTappa(viaggioId: 'v', tappaId: 'torre'),
      );
      await aspetta(tester);

      expect(ambiente.mappe.schedeChieste, isEmpty);
      expect(find.text('Sulla mappa'), findsOneWidget);
      expect(find.text('Google Maps'), findsNothing);
      expect(find.text('Portami lì'), findsOneWidget);
    });

    testWidgets('al tetto di oggi la ricerca lo dice, e il posto si scrive '
        'com\'è (U.2)', (tester) async {
      ambiente.mappe.tetto = true;
      await nuovaTappa(tester);

      await tester.tap(find.text('Facoltativo'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Majestic');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(ambiente.mappe.viaggi, ['v']);
      expect(find.textContaining('le ricerche sono finite'), findsOneWidget);
      expect(find.text('Usa «Majestic» com\'è'), findsOneWidget);
    });

    testWidgets('senza rete il posto si scrive com\'è: la tappa c\'è, senza '
        'coordinate, e non si cerca niente', (tester) async {
      await nuovaTappa(tester);
      ambiente.rete.disponibile = false;
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Cena al porto');
      // Il campo, non la sua etichetta: «Facoltativo» è il segnaposto.
      await tester.tap(find.text('Facoltativo'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Senza rete scrivi il posto'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, 'Rua das Flores');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(ambiente.mappe.cercati, isEmpty);

      await tester.tap(find.text('Usa «Rua das Flores» com\'è'));
      await tester.pumpAndSettle();
      expect(find.text('Rua das Flores'), findsOneWidget);
      expect(
        find.text('Non è sulla mappa: tocca «Dove?» per cercare il posto.'),
        findsOneWidget,
      );
      await tester.tap(pulsante('Aggiungi'));
      await aspetta(tester);

      final tappa = (await tester.runAsync(
        () => (ambiente.db.select(
          ambiente.db.tappe,
        )..where((t) => t.titolo.equals('Cena al porto'))).getSingle(),
      ))!;
      expect(tappa.luogoNome, 'Rua das Flores');
      expect(tappa.lat, isNull);
    });
  });
}
