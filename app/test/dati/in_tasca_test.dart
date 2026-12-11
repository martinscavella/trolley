import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trolley/dati/in_tasca.dart';
import 'package:trolley/dominio/calendario.dart';
import 'package:trolley/dominio/in_tasca.dart';
import 'package:trolley/dominio/mappa.dart';
import 'package:trolley/dominio/tappe.dart';

import '../aiuti.dart';

/// Fuori dall'app (tela, 203–210): la giornata in tasca mandata al
/// telefono, spenta dal profilo, coi mezzi; i gesti dallo schermo bloccato
/// che vanno nella coda; i pulsanti che aprono l'app.
void main() {
  late Ambiente ambiente;

  setUp(() => ambiente = Ambiente());
  tearDown(() => ambiente.chiudi());

  final oggi = soloData(DateTime.now());
  String fra(int giorni) => scriviData(oggi.add(Duration(days: giorni)));

  VistaInTasca giornata(String titolo) => VistaInTasca(
    tipo: TipoInTasca.ora,
    viaggioId: 'v',
    tappaId: 'torre',
    sopra: 'PORTO · TAPPA 3 DI 5',
    titolo: titolo,
  );
  const mezzi = VistaInTasca(
    tipo: TipoInTasca.mezzi,
    viaggioId: 'v',
    tappaId: 'borsa',
    sopra: 'CON I MEZZI · VERSO PALÁCIO DA BOLSA',
    titolo: 'Scendi a São Bento fra 2 fermate',
  );

  /// Gli eventi registrati, come `nome {proprietà}`.
  Future<List<String>> eventi([String? nome]) async => [
    for (final e in await ambiente.db.select(ambiente.db.eventiInAttesa).get())
      if (nome == null || e.nome == nome) '${e.nome} ${e.proprieta}',
  ];

  group('i link e i gesti come li scrive il telefono', () {
    test('un pulsante che apre l\'app', () {
      final t = leggiToccoDaFuori(
        Uri.parse('trolley://fuori/portami?v=VIAGGIO&t=TAPPA'),
      );
      expect(t?.azione, AzioneDaFuori.portami);
      expect(t?.viaggioId, 'VIAGGIO');
      expect(t?.tappaId, 'TAPPA');
      final spesa = leggiToccoDaFuori(Uri.parse('trolley://fuori/spesa'));
      expect(spesa?.azione, AzioneDaFuori.spesa);
      expect(spesa?.viaggioId, isNull);
      // Gli inviti, e le cose sconosciute, non sono di qui.
      expect(leggiToccoDaFuori(Uri.parse('trolley://invito/ABC')), isNull);
      expect(leggiToccoDaFuori(Uri.parse('trolley://fuori/boh')), isNull);
    });

    test('un gesto dallo schermo bloccato, con o senza dove', () {
      final g = leggiGestoDaFuori({
        'viaggio': 'v',
        'tappa': 'torre',
        'stato': 'fatta',
        'il': 1760187600.5,
        'lat': 41.1,
        'lon': -8.6,
      })!;
      expect(g.stato, StatoTappa.completata);
      expect(g.il, DateTime.fromMillisecondsSinceEpoch(1760187600500));
      expect(g.qui, (lat: 41.1, lon: -8.6));
      final senza = leggiGestoDaFuori({
        'viaggio': 'v',
        'tappa': 'torre',
        'stato': 'salta',
        'il': 1760187600,
      })!;
      expect(senza.stato, StatoTappa.saltata);
      expect(senza.qui, isNull);
      expect(leggiGestoDaFuori({'viaggio': 'v'}), isNull);
    });
  });

  test('la giornata arriva al telefono una volta per ogni cambio, e la '
      'prima conta come avviata', () async {
    final fuori = ambiente.fuori;
    await fuori.giornata(giornata('Torre dos Clérigos'), luogo: 'Porto');
    await fuori.giornata(giornata('Torre dos Clérigos'), luogo: 'Porto');
    await fuori.giornata(giornata('Palácio da Bolsa'), luogo: 'Porto');
    expect(ambiente.tasca.mostrate.map((v) => v?.titolo), [
      'Torre dos Clérigos',
      'Palácio da Bolsa',
    ]);
    expect(ambiente.tasca.luoghi.last, 'Porto');
    expect(await eventi(), [
      'giornata_in_tasca_avviata {"viaggio_id":"v","coi_mezzi":false}',
    ]);
  });

  test('coi mezzi prende il posto della giornata, e scesi torna', () async {
    final fuori = ambiente.fuori;
    await fuori.giornata(giornata('Torre dos Clérigos'));
    await fuori.mezzi(mezzi);
    expect(ambiente.tasca.ultima?.tipo, TipoInTasca.mezzi);
    // La giornata cambia sotto: si vede ancora la linea.
    await fuori.giornata(giornata('Palácio da Bolsa'));
    expect(ambiente.tasca.ultima?.tipo, TipoInTasca.mezzi);
    await fuori.mezzi(null);
    expect(ambiente.tasca.ultima?.titolo, 'Palácio da Bolsa');
  });

  test('spenta dal profilo si chiude, e non riparte finché non la si '
      'riaccende', () async {
    final fuori = ambiente.fuori;
    await fuori.giornata(giornata('Torre dos Clérigos'));
    await fuori.accendi(false);
    expect(await fuori.accesa(), isFalse);
    expect(ambiente.tasca.ultima, isNull);
    await fuori.giornata(giornata('Palácio da Bolsa'));
    expect(ambiente.tasca.ultima, isNull);
    await fuori.accendi(true);
    expect(ambiente.tasca.ultima?.titolo, 'Palácio da Bolsa');
    expect(await eventi('giornata_in_tasca_impostata'), [
      'giornata_in_tasca_impostata {"accesa":false}',
      'giornata_in_tasca_impostata {"accesa":true}',
    ]);
  });

  test('«Fatta» dallo schermo bloccato va nella coda all\'ora in cui è '
      'stata toccata, conta per la verifica e per essere sul posto', () async {
    ambiente.server
      ..viaggi.add(
        rigaViaggio('v', stato: 'definito', inizio: fra(-1), fine: fra(1)),
      )
      ..partecipazioni.add(rigaPartecipazione('v'))
      ..giorni.add(rigaGiorno('v', fra(0), '09:00:00', '24:00:00', id: 'g'))
      ..tappe.add(rigaDiTappa('torre', viaggio: 'v', giorno: 'g'));
    await ambiente.accedi();
    await ambiente.archivio.aggiornaCopia();
    ambiente.rete.disponibile = false;

    final il = DateTime.now().subtract(const Duration(minutes: 40));
    ambiente.tasca.gesto((
      viaggioId: 'v',
      tappaId: 'torre',
      stato: StatoTappa.completata,
      il: il,
      qui: (lat: 41.1458, lon: -8.6114),
    ));
    final posti = <Coordinate>[];
    final messi = await ambiente.fuori.svuota(
      archivio: ambiente.archivio,
      sulPosto: (viaggio, qui) async => posti.add(qui),
    );

    expect(messi, 1);
    final coda = await ambiente.db.select(ambiente.db.codaScrittura).get();
    final carico = jsonDecode(coda.single.carico) as Map<String, dynamic>;
    expect(carico['tappa_id'], 'torre');
    expect(carico['stato'], 'completata');
    expect(carico['marcata_il'], il.toUtc().toIso8601String());
    expect(carico['marcata_durante_il_viaggio'], isTrue);
    expect(posti, [(lat: 41.1458, lon: -8.6114)]);
    expect(await eventi('tappa_marcata'), [
      'tappa_marcata {"viaggio_id":"v","durante_il_viaggio":true,'
          '"da":"schermo_bloccato"}',
    ]);
    // Presi una volta: il telefono li ha dimenticati.
    expect(
      await ambiente.fuori.svuota(
        archivio: ambiente.archivio,
        sulPosto: (_, _) async {},
      ),
      0,
    );
  });
}
