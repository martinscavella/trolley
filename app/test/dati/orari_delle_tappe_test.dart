import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:trolley/dati/database.dart';
import 'package:trolley/dati/mappe.dart';
import 'package:trolley/dominio/apertura.dart';
import 'package:trolley/dominio/calendario.dart';
import 'package:trolley/misurazione/misurazione.dart';

import '../aiuti.dart';

/// Gli orari delle tappe (CR-03, passo 2; 08, regola 10): arrivata la
/// copia, il telefono chiede a Google gli orari dei posti delle tappe dei
/// prossimi sette giorni, una volta al giorno, e tiene solo il verdetto.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Ambiente ambiente;
  final oggi = soloData(DateTime.now());
  String fra(int giorni) => scriviData(oggi.add(Duration(days: giorni)));

  /// Aperto tutti i giorni dalle 10 alle 17.
  SchedaPosto dalle10alle17(String id) => SchedaPosto(
    id: id,
    orari: OrariDiApertura([
      for (var g = 0; g < 7; g++)
        Apertura(
          giorno: g,
          apre: const Duration(hours: 10),
          chiude: const Duration(hours: 17),
        ),
    ]),
  );

  setUp(() {
    ambiente = Ambiente();
    ambiente.mappe.orariDelPosto
      ..['P-museo'] = dalle10alle17('P-museo')
      ..['P-torre'] = dalle10alle17('P-torre');
  });
  tearDown(() => ambiente.chiudi());

  Future<void> viaggio() async {
    ambiente.server
      ..viaggi.add(
        rigaViaggio('v', stato: 'definito', inizio: fra(1), fine: fra(9)),
      )
      ..partecipazioni.add(rigaPartecipazione('v'))
      ..giorni.addAll([
        rigaGiorno('v', fra(1), '09:00:00', '23:00:00', id: 'g1'),
        rigaGiorno('v', fra(9), '09:00:00', '23:00:00', id: 'g9'),
      ])
      ..tappe.addAll([
        rigaDiTappa(
          'torre',
          viaggio: 'v',
          giorno: 'g1',
          ora: '11:00:00',
          durata: 60,
          placeId: 'P-torre',
          lat: 41.1,
          lon: -8.6,
        ),
        rigaDiTappa(
          'museo',
          viaggio: 'v',
          giorno: 'g1',
          ordine: 2,
          ora: '18:00:00',
          durata: 60,
          placeId: 'P-museo',
          lat: 41.1,
          lon: -8.6,
        ),
        // Lo stesso posto un'altra volta: gli orari si chiedono una volta.
        rigaDiTappa(
          'museo-bis',
          viaggio: 'v',
          giorno: 'g1',
          ordine: 3,
          ora: '20:00:00',
          durata: 30,
          placeId: 'P-museo',
          lat: 41.1,
          lon: -8.6,
        ),
        // Fatta, senza posto di Google, oltre i sette giorni: non si chiede.
        rigaDiTappa(
          'fatta',
          viaggio: 'v',
          giorno: 'g1',
          ordine: 4,
          ora: '21:00:00',
          stato: 'completata',
          placeId: 'P-fatta',
          lat: 41.1,
          lon: -8.6,
        ),
        rigaDiTappa(
          'a-mano',
          viaggio: 'v',
          giorno: 'g1',
          ordine: 5,
          ora: '22:00:00',
          durata: 30,
          lat: 41.1,
          lon: -8.6,
        ),
        rigaDiTappa(
          'lontana',
          viaggio: 'v',
          giorno: 'g9',
          ora: '11:00:00',
          placeId: 'P-lontana',
          lat: 41.1,
          lon: -8.6,
        ),
      ]);
    await ambiente.accedi();
  }

  Future<Map<String, Chiusura?>> verdetti() async => {
    for (final MapEntry(:key, :value)
        in (await ambiente.archivio.orari.osserva().first).entries)
      key: value.chiusura,
  };

  Future<List<Map<String, Object?>>> eventi(String nome) async => [
    for (final e in await ambiente.db.select(ambiente.db.eventiInAttesa).get())
      if (e.nome == nome) jsonDecode(e.proprieta) as Map<String, Object?>,
  ];

  test('arrivata la copia: un posto una volta, solo le tappe da fare dei '
      'prossimi sette giorni; si tiene il verdetto, e si misura', () async {
    await viaggio();
    await ambiente.archivio.aggiornaCopia();

    expect(ambiente.mappe.orariChiesti, ['P-torre', 'P-museo']);
    expect(await verdetti(), {
      'torre': null,
      'museo': Chiusura.allInizio,
      'museo-bis': Chiusura.allInizio,
    });
    expect(await eventi(Eventi.orariControllati), [
      {'viaggio_id': 'v', 'posti': 2, 'chiuse': 2},
    ]);
    // Del posto si tiene solo il verdetto: né gli orari, né il nome.
    final tenute = await ambiente.db.select(ambiente.db.impostazioni).get();
    for (final r in tenute.where((r) => r.chiave.startsWith('orari:'))) {
      expect(
        (jsonDecode(r.valore) as Map).keys,
        unorderedEquals(['firma', 'il', 'chiusura']),
      );
    }
  });

  test('una volta al giorno: la copia di nuovo non richiede', () async {
    await viaggio();
    await ambiente.archivio.aggiornaCopia();
    await ambiente.archivio.aggiornaCopia();
    expect(ambiente.mappe.orariChiesti, hasLength(2));
    expect(await eventi(Eventi.orariControllati), hasLength(1));
  });

  test('spostata la tappa, il verdetto vecchio non vale; con gli orari di '
      'oggi in memoria si rifà senza chiedere', () async {
    await viaggio();
    await ambiente.archivio.aggiornaCopia();
    await (ambiente.db.update(ambiente.db.tappe)
          ..where((t) => t.id.equals('museo')))
        .write(const TappeCompanion(oraInizio: Value('15:00:00')));

    await ambiente.archivio.orari.controlla(['v']);
    expect(ambiente.mappe.orariChiesti, hasLength(2));
    expect((await verdetti())['museo'], isNull);
  });

  test(
    'senza rete o al tetto non si scrive niente, e si riprova dopo',
    () async {
      await viaggio();
      ambiente.mappe.tetto = true;
      await ambiente.archivio.aggiornaCopia();
      expect(await verdetti(), isEmpty);
      expect(await eventi(Eventi.orariControllati), isEmpty);

      ambiente.mappe.tetto = false;
      await ambiente.archivio.orari.controlla(['v']);
      expect(await verdetti(), hasLength(3));
    },
  );

  test('un viaggio ancora idea non si guarda', () async {
    ambiente.server
      ..viaggi.add(rigaViaggio('v', stato: 'idea'))
      ..partecipazioni.add(rigaPartecipazione('v'));
    await ambiente.accedi();
    await ambiente.archivio.aggiornaCopia();
    expect(ambiente.mappe.orariChiesti, isEmpty);
  });
}
