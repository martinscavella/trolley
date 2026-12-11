import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trolley/aspetto/elementi.dart';
import 'package:trolley/aspetto/pagina.dart';
import 'package:trolley/dati/acquisizione.dart';
import 'package:trolley/dati/database.dart';
import 'package:trolley/dati/in_tasca.dart';
import 'package:trolley/dati/posizione.dart';
import 'package:trolley/dominio/calendario.dart';
import 'package:trolley/dominio/in_tasca.dart';
import 'package:trolley/dominio/tappe.dart';
import 'package:trolley/schermate/adesso.dart';
import 'package:trolley/schermate/dettaglio_tappa.dart';
import 'package:trolley/schermate/viaggi.dart';

import '../aiuti.dart';

/// «Adesso», mentre il viaggio è in corso (fase 3.1): la tappa di adesso da
/// segnare con un tocco, cosa viene dopo, il documento di questo momento, una
/// spesa con un tocco e l'importo; la giornata libera, senza rete, due
/// viaggi in corso.
void main() {
  late Ambiente ambiente;

  setUp(() => ambiente = Ambiente());
  tearDown(() => ambiente.chiudi());

  final oggi = soloData(DateTime.now());
  String fra(int giorni) => scriviData(oggi.add(Duration(days: giorni)));
  DateTime alle(int ore, [int minuti = 0]) =>
      DateTime(oggi.year, oggi.month, oggi.day, ore, minuti);
  const marco = '22222222-2222-4222-8222-222222222222';

  /// Porto, cominciato ieri: oggi è il giorno 2 di 3, g2 dalle 9.
  Future<void> viaggio(
    WidgetTester tester, {
    List<Map<String, Object?>> tappe = const [],
    bool conMarco = false,
  }) async {
    ambiente.server
      ..viaggi.add(
        rigaViaggio('v', stato: 'definito', inizio: fra(-1), fine: fra(1)),
      )
      ..partecipazioni.add(rigaPartecipazione('v'))
      ..giorni.addAll([
        rigaGiorno('v', fra(-1), '10:00:00', '24:00:00', id: 'g1'),
        rigaGiorno('v', fra(0), '09:00:00', '24:00:00', id: 'g2'),
        rigaGiorno('v', fra(1), '00:00:00', '18:00:00', id: 'g3'),
      ])
      // Copie: il server finto cambia le righe che riceve.
      ..tappe.addAll([
        for (final t in tappe) {...t},
      ])
      ..tassi.add(rigaTasso('EUR', 1, fra(0)));
    if (conMarco) {
      ambiente.server
        ..partecipazioni.add(
          rigaPartecipazione('v', utente: marco, ruolo: 'partecipante'),
        )
        ..utenti.add({
          'id': marco,
          'nome': 'Marco',
          'versione': 1,
          'eliminato_il': null,
        });
    }
    await ambiente.accedi(tester: tester);
    await tester.runAsync(ambiente.archivio.aggiornaCopia);
  }

  /// La giornata di oggi: il Duomo già fatto, poi Lello alle 10:30, la torre
  /// alle 12, la cena dopo.
  final giornata = [
    rigaDiTappa(
      'duomo',
      viaggio: 'v',
      giorno: 'g2',
      titolo: 'Sé do Porto',
      durata: 60,
      stato: 'completata',
    ),
    rigaDiTappa(
      'lello',
      viaggio: 'v',
      giorno: 'g2',
      ordine: 2,
      titolo: 'Livraria Lello',
      durata: 60,
      ora: '10:30:00',
    ),
    rigaDiTappa(
      'torre',
      viaggio: 'v',
      giorno: 'g2',
      ordine: 3,
      titolo: 'Torre dos Clérigos',
      durata: 90,
      ora: '12:00:00',
    ),
    rigaDiTappa(
      'cena',
      viaggio: 'v',
      giorno: 'g2',
      ordine: 4,
      titolo: 'Cena',
      tipo: 'pasto',
      durata: 90,
    ),
  ];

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

  Future<void> adesso(WidgetTester tester, DateTime quando) async {
    await ambiente.monta(
      tester,
      SchermataAdesso(viaggioId: 'v', orologio: () => quando),
    );
    await aspetta(tester);
  }

  Future<Documento> documento(
    WidgetTester tester,
    String nome, {
    required String giorno,
    Duration? ora,
  }) async => (await tester.runAsync(() async {
    final arrivo = File('${ambiente.cartella.path}/$nome.pdf')
      ..writeAsStringSync('contenuto');
    return ambiente.documenti.aggiungi(
      viaggioId: 'v',
      giornoId: giorno,
      ora: ora,
      nome: nome,
      sorgente: FileAcquisito(
        percorso: arrivo.path,
        sorgente: Sorgente.file,
        nome: '$nome.pdf',
      ),
    );
  }))!;

  Future<List<(String, Map<String, dynamic>)>> eventi(
    WidgetTester tester,
  ) async => [
    for (final e in await ambiente.eventi(tester))
      (e.nome, jsonDecode(e.proprieta) as Map<String, dynamic>),
    // Quelli già partiti.
    for (final r in ambiente.server.chiamate('POST', '/rest/v1/evento'))
      for (final e in (jsonDecode(r.body) as List).cast<Map<String, dynamic>>())
        (e['nome'] as String, e['proprieta'] as Map<String, dynamic>),
  ];

  Future<List<OperazioneInCoda>> inCoda(WidgetTester tester) async =>
      (await tester.runAsync(
        () => ambiente.db.select(ambiente.db.codaScrittura).get(),
      ))!;

  Finder pulsante(String etichetta) => find.descendant(
    of: find.byType(PulsanteGrande),
    matching: find.text(etichetta),
  );

  testWidgets('tre cose in un colpo d\'occhio: la tappa di adesso, cosa '
      'viene dopo e fra quanto, il documento di questo momento', (
    tester,
  ) async {
    await viaggio(tester, tappe: giornata);
    await documento(
      tester,
      'Biglietto Lello',
      giorno: 'g2',
      ora: const Duration(hours: 10, minutes: 30),
    );
    await adesso(tester, alle(11, 5));

    expect(find.text('PORTO · GIORNO 2 DI 3'), findsOneWidget);
    expect(find.text('ORA · 10:30–11:30'), findsOneWidget);
    expect(find.text('Livraria Lello'), findsOneWidget);
    expect(find.text('Visita · 1 h'), findsOneWidget);
    expect(find.text('DOPO · TRA 55 MINUTI'), findsOneWidget);
    expect(find.text('Torre dos Clérigos'), findsOneWidget);
    expect(find.text('12:00 · Visita · 1 h 30'), findsOneWidget);
    expect(find.text('IL DOCUMENTO DI ADESSO'), findsOneWidget);
    expect(find.text('Biglietto Lello'), findsOneWidget);
    // La tappa già fatta non è più quella di adesso.
    expect(find.text('Sé do Porto'), findsNothing);
  });

  testWidgets('«Fatta» segna la tappa con un tocco, durante il viaggio, e '
      'adesso diventa la seguente', (tester) async {
    await viaggio(tester, tappe: giornata);
    await adesso(tester, alle(11, 5));

    await tester.tap(find.text('Fatta'));
    await aspetta(tester);

    final lello = ambiente.server.tappe.singleWhere((t) => t['id'] == 'lello');
    expect(lello['stato'], StatoTappa.completata.codice);
    expect(lello['marcata_durante_il_viaggio'], isTrue);
    // La torre comincia fra 55 minuti e non ha un mezzo: si parte alle 12,
    // in grande un quarto d'ora prima; fino ad allora è tempo libero (CR-05).
    expect(find.text('Fino alle 12:00'), findsOneWidget);
    expect(find.text('PROSSIMA · ALLE 12:00 · FRA 55 MIN'), findsOneWidget);
    expect(find.text('Torre dos Clérigos'), findsOneWidget);
    expect(find.text('DOPO · TRA 2 ORE E 25 MINUTI'), findsOneWidget);
    expect(find.text('Cena'), findsOneWidget);
    final marcata = (await eventi(tester))
        .singleWhere((e) => e.$1 == 'tappa_marcata');
    expect(marcata.$2, {
      'viaggio_id': 'v',
      'durante_il_viaggio': true,
      'da': 'app',
    });
  });

  testWidgets('se il programma è indietro non si rimprovera niente: si dice '
      'da quando era in programma, e cosa resta', (tester) async {
    await viaggio(tester, tappe: giornata);
    await adesso(tester, alle(12, 10));

    expect(find.text('IN PROGRAMMA DALLE 10:30'), findsOneWidget);
    expect(find.text('Livraria Lello'), findsOneWidget);
    expect(find.text('Restano 3 tappe oggi, fino alle 15:00.'), findsOneWidget);
    // La torre doveva cominciare alle 12: non si dice «fra» un tempo passato.
    expect(find.text('DOPO'), findsOneWidget);
  });

  testWidgets('una giornata senza tappe si dice libera, e guarda a domani con '
      'il suo documento', (tester) async {
    await viaggio(
      tester,
      tappe: [
        rigaDiTappa(
          'mercato',
          viaggio: 'v',
          giorno: 'g3',
          titolo: 'Mercado do Bolhão',
          ora: '09:00:00',
          durata: 60,
        ),
        rigaDiTappa('foz', viaggio: 'v', giorno: 'g3', ordine: 2, durata: 60),
      ],
    );
    await documento(
      tester,
      'Volo di ritorno',
      giorno: 'g3',
      ora: const Duration(hours: 18, minutes: 40),
    );
    await adesso(tester, alle(11));

    expect(find.text('Oggi niente in programma'), findsOneWidget);
    expect(find.textContaining('DOMANI · '), findsOneWidget);
    expect(find.text('Mercado do Bolhão'), findsOneWidget);
    expect(
      find.text('09:00 · e un\'altra tappa, fino alle 11:00'),
      findsOneWidget,
    );
    expect(find.text('IL DOCUMENTO DI DOMANI'), findsOneWidget);
    expect(find.text('Volo di ritorno'), findsOneWidget);
    expect(pulsante('Aggiungi una tappa'), findsOneWidget);
  });

  testWidgets('senza rete lo dice una volta con l\'età della copia, i gesti '
      'funzionano e si contano quelli in attesa', (tester) async {
    await viaggio(tester, tappe: giornata);
    ambiente.rete.disponibile = false;
    await adesso(tester, alle(11, 5));

    expect(find.text('Sei offline'), findsOneWidget);
    expect(
      find.textContaining('Stai vedendo la copia sul telefono, aggiornata'),
      findsOneWidget,
    );
    // «Salta» chiede (tela, 154): senza rete si salta soltanto.
    await tester.tap(find.text('Salta'));
    await aspetta(tester);
    expect(find.text('Salta «Livraria Lello»?'), findsOneWidget);
    expect(find.textContaining('Senza rete non si sposta.'), findsOneWidget);
    expect(find.text('Serve la rete'), findsNWidgets(3));
    await tester.tap(pulsante('Saltala e basta'));
    await aspetta(tester);

    expect((await inCoda(tester)).single.gesto, GestoOffline.marcaTappa);
    expect(
      find.text('Una cosa fatta senza rete aspetta di partire'),
      findsOneWidget,
    );
    expect(find.text('Torre dos Clérigos'), findsWidgets);
    final apertura = (await eventi(tester))
        .singleWhere((e) => e.$1 == 'apertura_senza_rete');
    expect(apertura.$2, {'schermata': 'adesso', 'mancante': null});
  });

  testWidgets('toccando la tappa si apre il suo dettaglio: quando, il '
      'documento di quel momento, chi l\'ha aggiunta; si segna da lì', (
    tester,
  ) async {
    await viaggio(tester, tappe: giornata);
    await documento(
      tester,
      'Biglietto Lello',
      giorno: 'g2',
      ora: const Duration(hours: 10, minutes: 30),
    );
    await adesso(tester, alle(11, 5));

    await tester.tap(find.text('Livraria Lello').first);
    await aspetta(tester);

    expect(find.byType(SchermataDettaglioTappa), findsOneWidget);
    expect(find.textContaining('10:30–11:30'), findsOneWidget);
    expect(find.text('Biglietto Lello'), findsOneWidget);
    expect(find.text('Aggiunta da te'), findsOneWidget);
    // Senza posto sulla mappa: si cerca da «Modifica».
    expect(find.text('Cerca il posto'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(SchermataDettaglioTappa),
        matching: find.text('Fatta'),
      ),
    );
    await aspetta(tester);
    final lello = ambiente.server.tappe.firstWhere((t) => t['id'] == 'lello');
    expect(lello['stato'], 'completata');
    expect(find.textContaining('Fatta.'), findsOneWidget);
  });

  group('«Salta» chiede: rimandala o saltala e basta (04, 31–33)', () {
    testWidgets('più tardi oggi: nel primo spazio libero dopo il suo posto, '
        'e torna da fare; si conta', (tester) async {
      await viaggio(tester, tappe: giornata);
      await adesso(tester, alle(11, 5));

      await tester.tap(find.text('Salta'));
      await aspetta(tester);
      expect(find.text('Salta «Livraria Lello»?'), findsOneWidget);
      // Lello finiva alle 11:30; fino alle 15 ci sono la torre e la cena.
      expect(find.text('Alle 15:00 · lì è libero'), findsOneWidget);
      await tester.tap(find.text('Più tardi oggi'));
      await aspetta(tester);

      final lello = ambiente.server.tappe.firstWhere((t) => t['id'] == 'lello');
      expect(lello['ora_inizio'], '15:00:00');
      expect(lello['giorno_id'], 'g2');
      expect(lello['stato'], 'da_fare');
      expect(find.text('Rimandata a più tardi, alle 15:00.'), findsOneWidget);
      final rimandata = (await eventi(tester))
          .singleWhere((e) => e.$1 == 'tappa_rimandata');
      expect(rimandata.$2, {
        'viaggio_id': 'v',
        'quando': 'oggi',
        'da': 'salta',
        'durante_il_viaggio': true,
      });
      expect(
        (await eventi(tester)).where((e) => e.$1 == 'tappa_marcata'),
        isEmpty,
      );
    });

    testWidgets('domani: all\'orario proposto del giorno dopo', (tester) async {
      await viaggio(tester, tappe: giornata);
      await adesso(tester, alle(11, 5));

      await tester.tap(find.text('Salta'));
      await aspetta(tester);
      // Dietro il foglio c'è anche la scheda «Domani» di «Adesso».
      await tester.tap(
        find.descendant(of: find.byType(Foglio), matching: find.text('Domani')),
      );
      await aspetta(tester);

      final lello = ambiente.server.tappe.firstWhere((t) => t['id'] == 'lello');
      expect(lello['giorno_id'], 'g3');
      expect(lello['ora_inizio'], '09:00:00');
      final rimandata = (await eventi(tester))
          .singleWhere((e) => e.$1 == 'tappa_rimandata');
      expect(rimandata.$2['quando'], 'domani');
    });

    testWidgets('un altro giorno: l\'elenco dei giorni da oggi in poi, '
        'all\'orario proposto', (tester) async {
      await viaggio(tester, tappe: giornata);
      await adesso(tester, alle(11, 5));

      await tester.tap(find.text('Salta'));
      await aspetta(tester);
      await tester.tap(find.text('Un altro giorno'));
      await aspetta(tester);

      expect(find.text('Quando la rimandi?'), findsOneWidget);
      // Ieri non c'è: si rimanda solo in avanti.
      expect(find.text('Alle 15:00'), findsOneWidget);
      expect(find.text('Alle 09:00'), findsOneWidget);
      await tester.tap(find.text('Alle 09:00'));
      await aspetta(tester);

      final lello = ambiente.server.tappe.firstWhere((t) => t['id'] == 'lello');
      expect(lello['giorno_id'], 'g3');
      final rimandata = (await eventi(tester))
          .singleWhere((e) => e.$1 == 'tappa_rimandata');
      expect(rimandata.$2['quando'], 'altro_giorno');
    });

    testWidgets('saltala e basta: il segno di sempre, che conta per la '
        'verifica', (tester) async {
      await viaggio(tester, tappe: giornata);
      await adesso(tester, alle(11, 5));

      await tester.tap(find.text('Salta'));
      await aspetta(tester);
      await tester.tap(pulsante('Saltala e basta'));
      await aspetta(tester);

      final lello = ambiente.server.tappe.firstWhere((t) => t['id'] == 'lello');
      expect(lello['stato'], 'saltata');
      expect(lello['ora_inizio'], '10:30:00');
      final eventi_ = await eventi(tester);
      expect(eventi_.where((e) => e.$1 == 'tappa_marcata'), hasLength(1));
      expect(eventi_.where((e) => e.$1 == 'tappa_rimandata'), isEmpty);
    });

    testWidgets('chiuso il foglio senza scegliere, non cambia niente', (
      tester,
    ) async {
      await viaggio(tester, tappe: giornata);
      await adesso(tester, alle(11, 5));

      await tester.tap(find.text('Salta'));
      await aspetta(tester);
      await tester.tap(find.text('Annulla'));
      await aspetta(tester);

      final lello = ambiente.server.tappe.firstWhere((t) => t['id'] == 'lello');
      expect(lello['stato'], 'da_fare');
      expect(lello['ora_inizio'], '10:30:00');
      expect(await inCoda(tester), isEmpty);
    });
  });

  testWidgets('una spesa costa un tocco più l\'importo: in euro, oggi, pagata '
      'da te per tutti', (tester) async {
    await viaggio(tester, tappe: giornata, conMarco: true);
    await adesso(tester, alle(11, 5));

    await tester.tap(pulsante('Spesa'));
    await aspetta(tester);
    expect(find.text('Una spesa'), findsOneWidget);
    expect(
      find.text(
        'In euro, oggi, pagata da te per tutti e due: il resto è già scelto.',
      ),
      findsOneWidget,
    );
    for (final tasto in ['1', '2', ',', '5']) {
      await tester.tap(find.text(tasto).last);
      await tester.pump();
    }
    expect(find.text('12,5'), findsOneWidget);
    await tester.tap(pulsante('Registra'));
    await aspetta(tester);

    expect(find.text('Una spesa'), findsNothing);
    final spesa = ambiente.server.spese.single;
    expect(spesa['importo'], 12.5);
    expect(spesa['valuta'], 'EUR');
    expect(spesa['data'], fra(0));
    expect(spesa['pagante_id'], idDiProva);
    expect(
      {for (final q in ambiente.server.quote) q['utente_id']: q['quota']},
      {idDiProva: 6.25, marco: 6.25},
    );
    final funzione = (await eventi(tester))
        .singleWhere((e) => e.$1 == 'funzione_usata_nel_viaggio');
    expect(funzione.$2, {'viaggio_id': 'v', 'funzione': 'spese'});
  });

  testWidgets('da soli non si parla di dividere, e senza importo non si '
      'registra', (tester) async {
    await viaggio(tester, tappe: giornata);
    await adesso(tester, alle(11, 5));

    await tester.tap(pulsante('Spesa'));
    await aspetta(tester);
    expect(find.text('In euro, oggi: il resto è già scelto.'), findsOneWidget);
    await tester.tap(pulsante('Registra'));
    await aspetta(tester);
    expect(find.text('Una spesa'), findsOneWidget);
    expect(ambiente.server.spese, isEmpty);
  });

  group('fuori dall\'app (tela, 203–210)', () {
    testWidgets('«Adesso» mette in tasca quello che ha in cima, e quando '
        'la tappa è segnata passa alla seguente', (tester) async {
      await viaggio(tester, tappe: giornata);
      await adesso(tester, alle(11, 5));

      final v = ambiente.tasca.ultima!;
      expect(v.tipo, TipoInTasca.ora);
      expect(v.viaggioId, 'v');
      expect(v.tappaId, 'lello');
      expect(v.sopra, 'PORTO · TAPPA 2 DI 4');
      expect(v.titolo, 'Livraria Lello');
      expect(v.riga, 'fino alle 11:30');
      expect(ambiente.tasca.luoghi.last, 'Porto');
      // Dopo «Fatta», la prossima è la torre alle 12.
      expect(v.dopo?.titolo, contains('Torre dos Clérigos'));

      await tester.tap(find.text('Fatta'));
      await aspetta(tester);
      expect(ambiente.tasca.ultima?.titolo, contains('Torre dos Clérigos'));
    });

    testWidgets('spenta dal profilo non si mette in tasca niente', (
      tester,
    ) async {
      await viaggio(tester, tappe: giornata);
      await tester.runAsync(() => ambiente.fuori.accendi(false));
      await adesso(tester, alle(11, 5));
      expect(ambiente.tasca.ultima, isNull);
    });

    testWidgets('aperta da «+ Spesa» nel Centro di Controllo, apre il foglio '
        'della spesa', (tester) async {
      await viaggio(tester, tappe: giornata);
      await ambiente.monta(
        tester,
        SchermataAdesso(
          viaggioId: 'v',
          orologio: () => alle(11, 5),
          daFuori: (
            azione: AzioneDaFuori.spesa,
            viaggioId: null,
            tappaId: null,
          ),
        ),
      );
      await aspetta(tester);
      expect(find.text('Una spesa'), findsOneWidget);
    });
  });

  testWidgets('«Oggi» mostra la giornata come percorso, e porta a quella '
      'intera', (tester) async {
    await viaggio(tester, tappe: giornata);
    await adesso(tester, alle(11, 5));

    await tester.tap(find.text('Oggi'));
    await aspetta(tester);
    expect(find.text('Sé do Porto'), findsOneWidget);
    expect(find.text('Cena'), findsOneWidget);
    expect(pulsante('La giornata intera'), findsOneWidget);
  });

  testWidgets('con un viaggio in corso l\'app si apre su «adesso»', (
    tester,
  ) async {
    await viaggio(tester, tappe: giornata);
    await ambiente.monta(tester, SchermataViaggi(onCodice: (_) {}));
    await aspetta(tester);

    expect(find.byType(SchermataAdesso), findsOneWidget);
    expect(find.text('Adesso'), findsWidgets);
  });

  testWidgets('con due viaggi in corso si sceglie, e la scelta vale fino a '
      'sera', (tester) async {
    await viaggio(tester, tappe: giornata);
    ambiente.server
      ..viaggi.add(
        rigaViaggio(
          'w',
          stato: 'definito',
          citta: 'Milano',
          paese: 'IT',
          inizio: fra(0),
          fine: fra(1),
        ),
      )
      ..partecipazioni.add(rigaPartecipazione('w'))
      ..giorni.addAll([
        rigaGiorno('w', fra(0), '10:00:00', '24:00:00'),
        rigaGiorno('w', fra(1), '00:00:00', '18:00:00'),
      ]);
    await tester.runAsync(ambiente.archivio.aggiornaCopia);
    await ambiente.monta(tester, SchermataViaggi(onCodice: (_) {}));
    await aspetta(tester);

    expect(find.text('Due viaggi in corso'), findsOneWidget);
    await tester.tap(find.text('Milano'));
    await aspetta(tester);
    expect(find.text('MILANO · GIORNO 1 DI 2'), findsOneWidget);
    expect(
      await tester.runAsync(
        () => ambiente.archivio.viaggioSceltoOggi(DateTime.now()),
      ),
      'w',
    );
  });

  group('quando partire (CR-05; tela, 177–180)', () {
    // La torre alle 12, a piedi; Lello, già fatta, a 1500 metri.
    const torre = (lat: 41.1456, lon: -8.6146);
    const lello = (lat: 41.1456 - 0.0135, lon: -8.6146);
    List<Map<String, Object?>> giornataCoiPosti({String? mezzo = 'a_piedi'}) =>
        [
          rigaDiTappa(
            'lello',
            viaggio: 'v',
            giorno: 'g2',
            titolo: 'Livraria Lello',
            durata: 60,
            ora: '10:30:00',
            stato: 'completata',
            lat: lello.lat,
            lon: lello.lon,
          ),
          rigaDiTappa(
            'torre',
            viaggio: 'v',
            giorno: 'g2',
            ordine: 2,
            titolo: 'Torre dos Clérigos',
            durata: 90,
            ora: '12:00:00',
            lat: torre.lat,
            lon: torre.lon,
            mezzo: mezzo,
          ),
        ];

    testWidgets('prima dell\'ora di partire in cima c\'è il tempo libero, e '
        'la tappa in piccolo con il tragitto da dove sei', (tester) async {
      await viaggio(tester, tappe: giornataCoiPosti());
      await adesso(tester, alle(10));
      ambiente.posizione.spostati(lello);
      await aspetta(tester);

      // A piedi 30 minuti: si parte alle 11:30.
      expect(find.text('TEMPO LIBERO'), findsOneWidget);
      expect(find.text('Fino alle 11:30'), findsOneWidget);
      expect(
        find.text(
          'Poi parti per Torre dos Clérigos: 30 min a piedi da dove sei.',
        ),
        findsOneWidget,
      );
      expect(find.text('PROSSIMA · ALLE 12:00 · FRA 2 H'), findsOneWidget);
      expect(find.text('Fatta'), findsNothing);
      expect(find.text('Portami'), findsNothing);
    });

    testWidgets('all\'ora di partire torna in grande: fra quanto, il '
        'tragitto, «Portami»', (tester) async {
      await viaggio(tester, tappe: giornataCoiPosti());
      await adesso(tester, alle(11, 20));
      ambiente.posizione.spostati(lello);
      await aspetta(tester);

      expect(find.text('PARTI FRA 10 MIN · ALLE 12:00'), findsOneWidget);
      expect(find.text('30 min a piedi da dove sei'), findsOneWidget);
      expect(find.text('Portami'), findsOneWidget);
      expect(find.text('Fatta'), findsNothing);
      expect(find.text('Salta'), findsOneWidget);
    });

    testWidgets('senza la posizione il tragitto parte dalla tappa prima', (
      tester,
    ) async {
      ambiente.posizione.stato = PermessoPosizione.negato;
      await viaggio(tester, tappe: giornataCoiPosti());
      await adesso(tester, alle(11, 30));
      // Il foglio di chi ha detto no alla posizione, una volta (tela, 59).
      await tester.tap(find.text('Ho capito'));
      await aspetta(tester);

      expect(find.text('È ORA DI PARTIRE · ALLE 12:00'), findsOneWidget);
      expect(find.text('30 min a piedi da Livraria Lello'), findsOneWidget);
      expect(ambiente.posizione.seguitaDaLontano, isFalse);
    });

    testWidgets('se a piedi non arrivi, il mezzo più veloce che ci arriva: '
        'un tocco, e resta nella tappa', (tester) async {
      await viaggio(tester, tappe: giornataCoiPosti());
      await adesso(tester, alle(11, 40));
      ambiente.posizione.spostati(lello);
      await aspetta(tester);

      expect(find.text('È ORA DI PARTIRE · ALLE 12:00'), findsOneWidget);
      expect(
        find.text('A piedi arrivi alle 12:10.\nIn bici ci sei alle 11:50.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Vai in bici'));
      await aspetta(tester);

      final riga = ambiente.server.tappe.singleWhere((t) => t['id'] == 'torre');
      expect(riga['mezzo'], 'bici');
      final sistemato = (await eventi(tester))
          .singleWhere((e) => e.$1 == 'tragitto_sistemato');
      expect(sistemato.$2, {
        'viaggio_id': 'v',
        'mezzo': 'bici',
        'prima': 'a_piedi',
        'da': 'adesso',
        'non_ci_stava': true,
      });
      // In bici ci si arriva: la proposta se ne va.
      expect(find.text('Vai in bici'), findsNothing);
      expect(find.text('10 min in bici da dove sei'), findsOneWidget);
    });

    testWidgets('senza rete il mezzo più veloce si vede, ma non si cambia', (
      tester,
    ) async {
      await viaggio(tester, tappe: giornataCoiPosti());
      ambiente.rete.disponibile = false;
      await adesso(tester, alle(11, 40));
      ambiente.posizione.spostati(lello);
      await aspetta(tester);

      expect(
        find.textContaining('Senza rete il mezzo non si cambia.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Vai in bici'));
      await aspetta(tester);
      final riga = ambiente.server.tappe.singleWhere((t) => t['id'] == 'torre');
      expect(riga['mezzo'], 'a_piedi');
    });

    testWidgets('senza mezzo è in grande un quarto d\'ora prima, e «Come ci '
        'vai?» lo fa scegliere', (tester) async {
      ambiente.posizione.stato = PermessoPosizione.negato;
      await viaggio(tester, tappe: giornataCoiPosti(mezzo: null));
      await adesso(tester, alle(11, 50));
      // Il foglio di chi ha detto no alla posizione, una volta (tela, 59).
      await tester.tap(find.text('Ho capito'));
      await aspetta(tester);

      expect(find.text('PARTI FRA 10 MIN · ALLE 12:00'), findsOneWidget);
      expect(find.text('da Livraria Lello'), findsOneWidget);
      await tester.tap(find.text('Come ci vai?'));
      await aspetta(tester);
      expect(
        find.text(
          'A Torre dos Clérigos, da Livraria Lello · 1,5 km '
          'in linea d\'aria',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('A piedi').last);
      await aspetta(tester);

      final riga = ambiente.server.tappe.singleWhere((t) => t['id'] == 'torre');
      expect(riga['mezzo'], 'a_piedi');
      final sistemato = (await eventi(tester))
          .singleWhere((e) => e.$1 == 'tragitto_sistemato');
      expect(sistemato.$2['da'], 'adesso');
      expect(sistemato.$2['prima'], 'nessuno');
    });

    testWidgets('«Portami» da adesso si conta, con il mezzo', (tester) async {
      await viaggio(tester, tappe: giornataCoiPosti());
      ambiente.rete.disponibile = false;
      await adesso(tester, alle(11, 20));
      ambiente.posizione.spostati(lello);
      await aspetta(tester);

      // Senza rete la portano le Mappe del telefono (ADR-006).
      await tester.tap(find.text('Portami'));
      await aspetta(tester);
      // Senza rete l'evento aspetta sul telefono (il server finto conta
      // anche le chiamate rifiutate).
      final partito = (await ambiente.eventi(tester))
          .singleWhere((e) => e.nome == 'partito_da_adesso');
      expect(jsonDecode(partito.proprieta), {
        'viaggio_id': 'v',
        'mezzo': 'a_piedi',
        'in_ritardo': false,
      });
    });
  });
}
