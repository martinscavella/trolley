import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trolley/dati/mappe.dart';
import 'package:trolley/dominio/calendario.dart';
import 'package:trolley/dominio/vicini.dart';
import 'package:trolley/schermate/adesso.dart';
import 'package:trolley/schermate/dettaglio_tappa.dart';
import 'package:trolley/schermate/navigazione.dart';
import 'package:trolley/schermate/qui_vicino.dart';
import 'package:trolley/schermate/tappa.dart';

import '../aiuti.dart';

/// «Qui vicino» (CR-03, passo 1; 08, regola 9; tela, 181–184): i locali
/// intorno a te da «Adesso», o intorno a una tappa dal suo dettaglio; un
/// elenco, mai una mappa; da un locale, la guida o una tappa nuova.
void main() {
  late Ambiente ambiente;

  setUp(() => ambiente = Ambiente());
  tearDown(() => ambiente.chiudi());

  final oggi = soloData(DateTime.now());
  String fra(int giorni) => scriviData(oggi.add(Duration(days: giorni)));
  DateTime alle(int ore, [int minuti = 0]) =>
      DateTime(oggi.year, oggi.month, oggi.day, ore, minuti);

  const lello = (lat: 41.14686, lon: -8.61479);
  const qui = (lat: 41.1470, lon: -8.6150);

  const majestic = LocaleVicino(
    id: 'ChIJ-majestic',
    nome: 'Café Majestic',
    tipo: TipoLocale.caffe,
    posto: (lat: 41.1475, lon: -8.6150),
    apertoOra: true,
  );
  const taberna = LocaleVicino(
    id: 'ChIJ-taberna',
    nome: 'Taberna dos Mercadores',
    tipo: TipoLocale.ristorante,
    posto: (lat: 41.1440, lon: -8.6140),
    apertoOra: false,
  );

  Future<void> viaggio(WidgetTester tester) async {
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
      ..tappe.add(
        rigaDiTappa(
          'lello',
          viaggio: 'v',
          giorno: 'g2',
          titolo: 'Livraria Lello',
          durata: 60,
          ora: '15:00:00',
          lat: lello.lat,
          lon: lello.lon,
        ),
      );
    ambiente.mappe.locali
      ..[CategoriaVicini.tutto] = [majestic, taberna]
      ..[CategoriaVicini.caffe] = [majestic];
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

  Future<void> adesso(WidgetTester tester) async {
    await ambiente.monta(
      tester,
      SchermataAdesso(viaggioId: 'v', orologio: () => alle(12, 40)),
    );
    await aspetta(tester);
  }

  Future<List<Map<String, dynamic>>> eventi(
    WidgetTester tester,
    String nome,
  ) async => [
    for (final e in await ambiente.eventi(tester))
      if (e.nome == nome) jsonDecode(e.proprieta) as Map<String, dynamic>,
  ];

  Future<void> apriDaAdesso(WidgetTester tester) async {
    await tester.scrollUntilVisible(find.text('Qui vicino'), 200);
    await tester.tap(find.text('Qui vicino'));
    await aspetta(tester);
  }

  testWidgets('da «Adesso», intorno a dove sei: i più vicini, aperti o '
      'chiusi, con «Google Maps»; si misura', (tester) async {
    ambiente.posizione.dove = qui;
    await viaggio(tester);
    await adesso(tester);
    expect(find.text('Caffè, ristoranti e bar intorno a te'), findsOneWidget);
    await apriDaAdesso(tester);

    expect(find.byType(SchermataQuiVicino), findsOneWidget);
    expect(ambiente.mappe.viciniChiesti.single.intorno, qui);
    expect(
      ambiente.mappe.viciniChiesti.single.categoria,
      CategoriaVicini.tutto,
    );
    expect(find.text('Café Majestic'), findsOneWidget);
    expect(find.text('Taberna dos Mercadores'), findsOneWidget);
    expect(find.textContaining('Caffè · 55 m · 1 min a piedi'), findsOneWidget);
    expect(find.textContaining('Aperto'), findsOneWidget);
    expect(find.textContaining('Chiuso'), findsOneWidget);
    expect(find.text('Google Maps'), findsOneWidget);
    expect(await eventi(tester, 'qui_vicino_cercato'), [
      {'viaggio_id': 'v', 'da': 'adesso', 'categoria': 'tutto', 'risultati': 2},
    ]);
  });

  testWidgets('le scelte in alto: un\'altra si chiede, una già vista no', (
    tester,
  ) async {
    ambiente.posizione.dove = qui;
    await viaggio(tester);
    await adesso(tester);
    await apriDaAdesso(tester);

    await tester.tap(find.text('Caffè').first);
    await aspetta(tester);
    expect(find.text('Taberna dos Mercadores'), findsNothing);
    await tester.tap(find.text('Tutto'));
    await aspetta(tester);
    expect(find.text('Taberna dos Mercadores'), findsOneWidget);
    expect(
      [for (final c in ambiente.mappe.viciniChiesti) c.categoria],
      [CategoriaVicini.tutto, CategoriaVicini.caffe],
    );
  });

  testWidgets('«Aggiungilo come tappa»: il foglio con il posto di Google e '
      'un nome nostro, all\'orario di adesso', (tester) async {
    ambiente.posizione.dove = qui;
    await viaggio(tester);
    await adesso(tester);
    await apriDaAdesso(tester);

    await tester.tap(find.text('Taberna dos Mercadores'));
    await aspetta(tester);
    expect(find.text('Portami lì'), findsOneWidget);
    await tester.tap(find.text('Aggiungilo come tappa'));
    await aspetta(tester);

    final foglio = tester.widget<SchermataTappa>(find.byType(SchermataTappa));
    final p = foglio.dalLocale!;
    expect(
      (p.titolo, p.placeId, p.posto),
      ('Pranzo', 'ChIJ-taberna', taberna.posto),
    );
    expect(foglio.giornoId, 'g2');
    expect(foglio.ora, const Duration(hours: 12, minutes: 45));
    // Il nome di Google si vede come «Dove», non come titolo.
    expect(find.text('Taberna dos Mercadores'), findsWidgets);
    expect(await eventi(tester, 'locale_vicino_scelto'), [
      {
        'viaggio_id': 'v',
        'da': 'adesso',
        'azione': 'tappa',
        'tipo': 'ristorante',
      },
    ]);
  });

  testWidgets('«Portami lì»: la guida verso il locale, che non è una tappa', (
    tester,
  ) async {
    ambiente.posizione.dove = qui;
    await viaggio(tester);
    await adesso(tester);
    await apriDaAdesso(tester);

    await tester.tap(find.text('Café Majestic'));
    await aspetta(tester);
    await tester.tap(find.text('Portami lì'));
    await aspetta(tester);

    final guida = tester.widget<SchermataNavigazione>(
      find.byType(SchermataNavigazione),
    );
    expect(guida.unPosto, isTrue);
    expect(ambiente.guida.partite.single.posto, majestic.posto);
    expect(ambiente.guida.partite.single.placeId, 'ChIJ-majestic');
  });

  testWidgets('senza rete la riga è spenta, e dice perché', (tester) async {
    ambiente.posizione.dove = qui;
    await viaggio(tester);
    ambiente.rete.disponibile = false;
    await adesso(tester);
    expect(
      find.text('Senza rete: i locali li chiede a Google'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(find.text('Qui vicino'), 200);
    await tester.tap(find.text('Qui vicino'));
    await aspetta(tester);
    expect(find.byType(SchermataQuiVicino), findsNothing);
    expect(ambiente.mappe.viciniChiesti, isEmpty);
  });

  testWidgets('senza la posizione lo dice, e non chiede niente', (
    tester,
  ) async {
    await viaggio(tester);
    await adesso(tester);
    await apriDaAdesso(tester);
    expect(find.byType(SchermataQuiVicino), findsNothing);
    expect(find.textContaining('Senza la posizione'), findsOneWidget);
    expect(ambiente.mappe.viciniChiesti, isEmpty);
  });

  testWidgets('dalla tappa, sotto «Info»: intorno a lei (tela, 184)', (
    tester,
  ) async {
    await viaggio(tester);
    await ambiente.monta(
      tester,
      const SchermataDettaglioTappa(viaggioId: 'v', tappaId: 'lello'),
    );
    await aspetta(tester);
    expect(
      find.text('Caffè, ristoranti e bar intorno a Livraria Lello'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(find.text('Qui vicino'), 200);
    await tester.tap(find.text('Qui vicino'));
    await aspetta(tester);

    expect(find.text('INTORNO A LIVRARIA LELLO'), findsOneWidget);
    expect(ambiente.mappe.viciniChiesti.single.intorno, lello);
    final pagina = tester.widget<SchermataQuiVicino>(
      find.byType(SchermataQuiVicino),
    );
    // La tappa nuova, dopo questa.
    expect(pagina.ora, const Duration(hours: 16));
    expect(pagina.da, DaDoveVicini.tappa);
  });
}
