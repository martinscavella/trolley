import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:trolley/dominio/in_tasca.dart';
import 'package:trolley/dominio/mezzi_pubblici.dart';
import 'package:trolley/dominio/tragitti.dart';

/// La giornata in tasca (tela, 203–209): quello che lo schermo bloccato
/// mostra, e quello che mostrerà da solo dopo, nel tempo e dopo un gesto.
void main() {
  final oggi = DateTime(2026, 10, 11);
  Duration h(int ore, [int minuti = 0]) =>
      Duration(hours: ore, minutes: minuti);
  DateTime alle(int ore, [int minuti = 0, int secondi = 0]) =>
      DateTime(2026, 10, 11, ore, minuti, secondi);

  TappaInTasca tappa(
    String id,
    String titolo,
    Duration inizio, {
    Duration durata = const Duration(hours: 1),
    bool fatta = false,
    bool saltata = false,
    Mezzo? mezzo = Mezzo.aPiedi,
    double? metriDaPrima = 1500,
    double? metriDaQui,
    Duration? chiude,
  }) => (
    id: id,
    titolo: titolo,
    inizio: inizio,
    durata: durata,
    daFare: !fatta && !saltata,
    fatta: fatta,
    mezzo: mezzo,
    metriDaPrima: metriDaPrima,
    metriDaQui: metriDaQui,
    chiude: chiude,
  );

  /// Porto: il duomo fatto, la torre alle 15 a 1,5 km a piedi (30 min),
  /// la borsa alle 16:30, la cena.
  List<TappaInTasca> giornata({double? daQui, Duration? chiude}) => [
    tappa('duomo', 'Sé do Porto', h(10), fatta: true),
    tappa('lello', 'Livraria Lello', h(11, 30), fatta: true),
    tappa(
      'torre',
      'Torre dos Clérigos',
      h(15),
      metriDaQui: daQui,
      chiude: chiude,
    ),
    tappa('borsa', 'Palácio da Bolsa', h(16, 30), metriDaPrima: 600),
    tappa('cena', 'Cena', h(20), mezzo: null),
  ];

  VistaInTasca? vista(Duration adesso, List<TappaInTasca> tappe) =>
      giornataInTasca(
        viaggioId: 'v',
        luogo: 'Porto',
        oggi: oggi,
        tappe: tappe,
        adesso: adesso,
      );

  test('molto prima di partire: il tempo libero fino a quando partire, e '
      'da solo poi il conto alla rovescia e poi l\'ora della tappa', () {
    final v = vista(h(13), giornata())!;
    expect(v.tipo, TipoInTasca.libero);
    expect(v.sopra, 'PORTO · TAPPA 3 DI 5');
    expect(v.grande, 'Libero fino alle');
    // 30 minuti a piedi: si parte alle 14:30.
    expect(v.alle, '14:30');
    expect(v.titolo, 'Poi Torre dos Clérigos');
    expect(v.riga, '30 min a piedi');
    expect(v.azioni, [AzioneInTasca.vicino]);
    // Quindici minuti prima di partire diventa il conto alla rovescia…
    expect(v.scade, alle(14, 15));
    final parti = v.poi!;
    expect(parti.tipo, TipoInTasca.parti);
    expect(parti.conto, alle(14, 30));
    // …e all'ora della tappa, «Fatta» e «Salta».
    expect(parti.scade, alle(15));
    expect(parti.poi!.tipo, TipoInTasca.ora);
    expect(parti.poi!.azioni, [AzioneInTasca.fatta, AzioneInTasca.salta]);
  });

  test('quasi ora di partire (203): il conto alla rovescia, la tappa con '
      'il tragitto, «Portami» e «Salta»', () {
    final v = vista(h(14, 25), giornata())!;
    expect(v.tipo, TipoInTasca.parti);
    expect(v.tappaId, 'torre');
    expect(v.grande, 'Parti fra');
    expect(v.conto, alle(14, 30));
    expect(v.titolo, 'Torre dos Clérigos');
    expect(v.riga, 'alle 15:00 · 30 min a piedi');
    expect(v.mezzo, 'a_piedi');
    expect(v.azioni, [AzioneInTasca.portami, AzioneInTasca.salta]);
  });

  test('da dove si è, se il telefono lo sa: più vicino, si parte dopo', () {
    final v = vista(h(14, 25), giornata(daQui: 300))!;
    // 300 m a piedi sono 10 minuti: si parte alle 14:50, c'è ancora tempo.
    expect(v.tipo, TipoInTasca.libero);
    expect(v.alle, '14:50');
  });

  test('già lì (206): «SEI LÌ», «Fatta» e «Salta», e quando chiude', () {
    final v = vista(h(14, 40), giornata(daQui: 40, chiude: h(18)))!;
    expect(v.tipo, TipoInTasca.ora);
    expect(v.sopra, 'SEI LÌ · TAPPA 3 DI 5');
    expect(v.riga, 'chiude alle 18:00');
    expect(v.chiude, isTrue);
    expect(v.isola, '3/5');
    expect(v.azioni, [AzioneInTasca.fatta, AzioneInTasca.salta]);
  });

  test('all\'ora della tappa senza sapere dove si è: fino a quando dura', () {
    final v = vista(h(15, 10), giornata())!;
    expect(v.tipo, TipoInTasca.ora);
    expect(v.sopra, 'PORTO · TAPPA 3 DI 5');
    expect(v.riga, 'fino alle 16:00');
  });

  test('dopo «Fatta» dallo schermo bloccato (207): il tempo libero fino '
      'alla prossima, e la tappa appena fatta', () {
    final v = vista(h(15, 10), giornata())!;
    final dopo = v.dopo!;
    expect(dopo.tipo, TipoInTasca.libero);
    expect(dopo.sopra, '3 DI 5 FATTE');
    expect(dopo.prima, 'Torre dos Clérigos');
    expect(dopo.titolo, 'Poi Palácio da Bolsa');
    // 600 m dalla torre: 15 minuti a piedi, si parte alle 16:15.
    expect(dopo.alle, '16:15');
    expect(dopo.riga, '15 min a piedi');
    // Una vista dopo un gesto non ne porta un'altra: l'app riscrive tutto.
    expect(dopo.poi!.dopo, isNull);
  });

  test('dopo l\'ultima tappa la giornata è finita', () {
    final tappe = [
      tappa('duomo', 'Sé do Porto', h(10), fatta: true),
      tappa('cena', 'Cena', h(20), mezzo: null),
    ];
    final v = vista(h(20, 10), tappe)!;
    expect(v.dopo!.tipo, TipoInTasca.finita);
    expect(v.dopo!.sopra, '2 DI 2 FATTE');
  });

  test('senza tappe, o con tutte segnate, non c\'è niente da mostrare', () {
    expect(vista(h(10), const []), isNull);
    expect(
      vista(h(10), [tappa('duomo', 'Sé do Porto', h(10), fatta: true)]),
      isNull,
    );
  });

  test('una tappa senza mezzo: si parte all\'inizio', () {
    final tappe = [tappa('cena', 'Cena', h(20), mezzo: null)];
    final v = vista(h(19, 50), tappe)!;
    expect(v.tipo, TipoInTasca.parti);
    expect(v.riga, 'alle 20:00');
    expect(v.mezzo, isNull);
  });

  test('ci sta nei 4 KB che iOS tiene per una live activity', () {
    final lunghe = [
      for (var i = 0; i < 8; i++)
        tappa(
          't$i-000000-0000-4000-8000-000000000000',
          'Una tappa con un titolo davvero molto lungo numero $i',
          h(9 + i),
          chiude: h(23),
        ),
    ];
    final v = giornataInTasca(
      viaggioId: '11111111-1111-4111-8111-111111111111',
      luogo: 'Santiago de Compostela',
      oggi: oggi,
      tappe: lunghe,
      adesso: h(8),
    )!;
    expect(utf8.encode(jsonEncode(v.toJson())).length, lessThan(3500));
  });

  group('coi mezzi (208, 209)', () {
    final linea = SullaLinea(
      inizio: (lat: 41.15, lon: -8.60),
      fine: (lat: 41.15, lon: -8.64),
      durata: const Duration(minutes: 8),
      linea: 'D',
      veicolo: Veicolo.metro,
      scendi: 'São Bento',
      partenza: alle(15, 44),
      arrivo: alle(15, 52),
      fermate: 4,
    );

    VistaInTasca coiMezzi({required DateTime adesso, qui}) => vistaCoiMezzi(
      viaggioId: 'v',
      tappaId: 'borsa',
      verso: 'Palácio da Bolsa',
      linea: linea,
      adesso: adesso,
      qui: qui,
    );

    test('dalla posizione: la linea, dove scendere e fra quante fermate', () {
      final v = coiMezzi(adesso: alle(15, 46), qui: (lat: 41.15, lon: -8.625));
      expect(v.tipo, TipoInTasca.mezzi);
      expect(v.sopra, 'CON I MEZZI · VERSO PALÁCIO DA BOLSA');
      expect(v.linea, 'D');
      expect(v.titolo, 'Scendi a São Bento fra 2 fermate');
      expect(v.riga, 'arrivi alle 15:52');
      expect(v.isola, '2 fermate');
      expect(v.fermata, 2);
      expect(v.azioni, [AzioneInTasca.passi]);
    });

    test('senza posizione, dall\'orologio; poi da solo dice solo dove '
        'scendere', () {
      final v = coiMezzi(adesso: alle(15, 47));
      // 3 minuti su 8: una fermata fatta, ne mancano 3.
      expect(v.titolo, 'Scendi a São Bento fra 3 fermate');
      expect(v.scade, alle(15, 48));
      expect(v.poi!.titolo, 'Scendi a São Bento');
      expect(v.poi!.isola, '15:52');
    });

    test('alla penultima: «Scendi alla prossima»', () {
      final v = coiMezzi(adesso: alle(15, 50, 30));
      expect(v.titolo, 'Scendi alla prossima: São Bento');
      expect(v.isola, '1 fermata');
    });
  });
}
