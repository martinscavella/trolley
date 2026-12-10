import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trolley/dati/racconti.dart';
import 'package:trolley/dominio/calendario.dart';
import 'package:trolley/schermate/adesso.dart';
import 'package:trolley/schermate/dettaglio_tappa.dart';
import 'package:trolley/schermate/racconto.dart';

import '../aiuti.dart';

/// «Raccontamelo» (CR-01; 09, regola 18; tela, 187–191): vicino a un luogo
/// che ha una voce su Wikipedia, «Adesso» lo propone; la scheda si scrive la
/// prima volta e resta; si ascolta, si segnala.
void main() {
  late Ambiente ambiente;

  setUp(() => ambiente = Ambiente());
  tearDown(() => ambiente.chiudi());

  final oggi = soloData(DateTime.now());
  String fra(int giorni) => scriviData(oggi.add(Duration(days: giorni)));
  DateTime alle(int ore, [int minuti = 0]) =>
      DateTime(oggi.year, oggi.month, oggi.day, ore, minuti);

  const qui = (lat: 41.1413, lon: -8.6155);
  const bolsa = LuogoDaRaccontare(
    chiave: 'it:123',
    titolo: 'Palácio da Bolsa',
    posto: (lat: 41.1420, lon: -8.6155),
  );
  final scheda = Racconto(
    chiave: 'it:123',
    titolo: 'Palácio da Bolsa',
    storia: 'La Borsa di Porto, costruita dal 1842.',
    curiosita: const ['Il Salone arabo.', 'Il mosaico.', 'I ricevimenti.'],
    guardare: 'Il soffitto di vetro.',
    fonte: 'https://it.wikipedia.org/wiki/Pal%C3%A1cio_da_Bolsa',
    scrittoIl: DateTime.utc(2026, 11, 30),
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
          'bolsa',
          viaggio: 'v',
          giorno: 'g2',
          titolo: 'Palacio da Bolsa',
          durata: 60,
          ora: '15:00:00',
          lat: 41.1421,
          lon: -8.6156,
        ),
      );
    ambiente.racconti
      ..luoghi.add(bolsa)
      ..daScrivere['it:123'] = scheda;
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

  Future<void> adessoVicino(WidgetTester tester) async {
    await ambiente.monta(
      tester,
      SchermataAdesso(viaggioId: 'v', orologio: () => alle(12, 40)),
    );
    await aspetta(tester);
    ambiente.posizione.spostati(qui);
    await aspetta(tester);
  }

  Future<List<Map<String, dynamic>>> eventi(
    WidgetTester tester,
    String nome,
  ) async => [
    for (final e in await ambiente.eventi(tester))
      if (e.nome == nome) jsonDecode(e.proprieta) as Map<String, dynamic>,
    for (final e in ambiente.server.eventiArrivati)
      if (e['nome'] == nome) (e['proprieta'] as Map).cast<String, dynamic>(),
  ];

  Future<void> apriDaAdesso(WidgetTester tester) async {
    final riga = find.text('Sei vicino a Palácio da Bolsa');
    await tester.scrollUntilVisible(riga, 200);
    await tester.tap(riga);
    await aspetta(tester);
  }

  testWidgets('vicino a un luogo «Adesso» lo propone (tela, 187); la prima '
      'volta la scheda si scrive, e resta sul telefono (188)', (tester) async {
    await viaggio(tester);
    await adessoVicino(tester);
    expect(ambiente.racconti.viciniChiesti, [qui]);
    expect(find.text('Sei vicino a Palácio da Bolsa'), findsOneWidget);
    expect(await eventi(tester, 'racconto_proposto'), [
      {'viaggio_id': 'v'},
    ]);

    await apriDaAdesso(tester);
    expect(find.byType(SchermataRacconto), findsOneWidget);
    expect(find.text('RACCONTAMELO · A 80 M DA TE'), findsOneWidget);
    expect(find.text('La Borsa di Porto, costruita dal 1842.'), findsOneWidget);
    expect(find.text('Il mosaico.'), findsOneWidget);
    expect(find.text('Il soffitto di vetro.'), findsOneWidget);
    expect(find.textContaining('Scritta da un modello'), findsOneWidget);
    expect(await eventi(tester, 'racconto_aperto'), [
      {'viaggio_id': 'v', 'da': 'adesso', 'esito': 'scritto'},
    ]);
    final sulTelefono = await tester.runAsync(
      () => RaccontiSulTelefono(ambiente.db).letto('it:123'),
    );
    expect(sulTelefono?.storia, scheda.storia);
  });

  testWidgets('aperta una volta, si rilegge senza rete', (tester) async {
    await viaggio(tester);
    await tester.runAsync(
      () => RaccontiSulTelefono(ambiente.db).ricorda(scheda),
    );
    ambiente.rete.disponibile = false;
    await ambiente.monta(
      tester,
      const SchermataRacconto(
        viaggioId: 'v',
        luogo: bolsa,
        da: DaDoveRacconto.adesso,
      ),
    );
    await aspetta(tester);
    expect(find.text('La Borsa di Porto, costruita dal 1842.'), findsOneWidget);
    expect(ambiente.racconti.schedeChieste, isEmpty);
  });

  testWidgets('senza rete e mai aperta lo dice; al tetto lo dice', (
    tester,
  ) async {
    await viaggio(tester);
    ambiente.rete.disponibile = false;
    await ambiente.monta(
      tester,
      const SchermataRacconto(
        viaggioId: 'v',
        luogo: bolsa,
        da: DaDoveRacconto.tappa,
      ),
    );
    await aspetta(tester);
    expect(
      find.textContaining('Senza rete la scheda non si scrive'),
      findsOneWidget,
    );

    ambiente.rete.disponibile = true;
    ambiente.racconti.tetto = true;
    ambiente.racconti.daScrivere.clear();
    await ambiente.monta(
      tester,
      const SchermataRacconto(
        key: ValueKey('di nuovo'),
        viaggioId: 'v',
        luogo: bolsa,
        da: DaDoveRacconto.tappa,
      ),
    );
    await aspetta(tester);
    expect(find.textContaining('le schede nuove sono finite'), findsOneWidget);
    expect(
      [for (final e in await eventi(tester, 'racconto_aperto')) e['esito']],
      ['senza_rete', 'tetto'],
    );
  });

  testWidgets('«Ascolta» la legge con la voce del telefono, e si ferma', (
    tester,
  ) async {
    await viaggio(tester);
    await ambiente.monta(
      tester,
      const SchermataRacconto(
        viaggioId: 'v',
        luogo: bolsa,
        da: DaDoveRacconto.tappa,
      ),
    );
    await aspetta(tester);
    await tester.tap(find.text('Ascolta'));
    await tester.pump();
    expect(ambiente.voce.letti.single, scheda.daLeggere);
    expect(find.text('Ferma la lettura'), findsOneWidget);
    await tester.tap(find.text('Ferma la lettura'));
    await aspetta(tester);
    expect(ambiente.voce.legge, isFalse);
    expect(find.text('Ascolta'), findsOneWidget);
    expect(await eventi(tester, 'racconto_ascoltato'), [
      {'viaggio_id': 'v'},
    ]);
  });

  testWidgets('«Segnala un errore»: il motivo, e basta (tela, 190)', (
    tester,
  ) async {
    await viaggio(tester);
    await ambiente.monta(
      tester,
      const SchermataRacconto(
        viaggioId: 'v',
        luogo: bolsa,
        da: DaDoveRacconto.tappa,
      ),
    );
    await aspetta(tester);
    await tester.scrollUntilVisible(find.text('Segnala un errore'), 200);
    await tester.tap(find.text('Segnala un errore'));
    await aspetta(tester);
    await tester.tap(find.text('Non parla di questo posto'));
    await tester.pump();
    await tester.tap(find.text('Segnala'));
    await aspetta(tester);
    expect(ambiente.racconti.segnalazioni, [
      ('it:123', MotivoSegnalazione.altroPosto),
    ]);
    expect(find.text('Grazie: la guardiamo noi.'), findsOneWidget);
    expect(await eventi(tester, 'racconto_segnalato'), [
      {'viaggio_id': 'v', 'motivo': 'altro_posto'},
    ]);
  });

  testWidgets('dalla tappa, sotto «Info» (tela, 191)', (tester) async {
    await viaggio(tester);
    await ambiente.monta(
      tester,
      const SchermataDettaglioTappa(viaggioId: 'v', tappaId: 'bolsa'),
    );
    await aspetta(tester);
    final riga = find.text('Raccontamelo');
    await tester.scrollUntilVisible(riga, 200);
    expect(
      find.text('La storia e tre curiosità: Palácio da Bolsa'),
      findsOneWidget,
    );
    await tester.tap(riga);
    await aspetta(tester);
    expect(find.byType(SchermataRacconto), findsOneWidget);
    expect(find.text('RACCONTAMELO'), findsOneWidget);
  });
}
