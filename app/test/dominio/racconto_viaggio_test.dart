import 'package:flutter_test/flutter_test.dart';
import 'package:trolley/dominio/calendario.dart';
import 'package:trolley/dominio/racconto_viaggio.dart';
import 'package:trolley/dominio/tragitti.dart';

/// Il viaggio raccontato (CR-08; 10, regole 10–14).
void main() {
  final ven = DateTime(2026, 10, 10);
  final sab = DateTime(2026, 10, 11);
  final dom = DateTime(2026, 10, 12);
  // Porto: Ribeira, Clérigos (~600 m), Bolsa (~250 m da Ribeira), Foz (~5 km).
  const ribeira = (lat: 41.1406, lon: -8.6131);
  const clerigos = (lat: 41.1458, lon: -8.6146);
  const bolsa = (lat: 41.1413, lon: -8.6155);
  const foz = (lat: 41.1520, lon: -8.6750);

  TappaRaccontata tappa(
    String id,
    DateTime giorno,
    int ora, {
    String? titolo,
    bool fatta = true,
    bool saltata = false,
    Mezzo? mezzo,
    ({double lat, double lon})? posto,
  }) => (
    id: id,
    titolo: titolo ?? id,
    giorno: giorno,
    inizio: Duration(hours: ora),
    fine: Duration(hours: ora + 1),
    fatta: fatta,
    saltata: saltata,
    mezzo: mezzo,
    posto: posto,
  );

  group('schermate', () {
    test('verificato con traguardi: cinque, con i traguardi', () {
      expect(
        schermateDelRacconto(verificato: true, traguardi: 2),
        SchermataRacconto.values,
      );
    });

    test('non verificato: senza i traguardi, e niente altro manca', () {
      expect(schermateDelRacconto(verificato: false, traguardi: 2), [
        SchermataRacconto.apertura,
        SchermataRacconto.numeri,
        SchermataRacconto.momenti,
        SchermataRacconto.finale,
      ]);
    });

    test('verificato ma senza traguardi nuovi: niente schermata vuota', () {
      expect(
        schermateDelRacconto(verificato: true, traguardi: 0),
        isNot(contains(SchermataRacconto.traguardi)),
      );
    });
  });

  group('numeri', () {
    test('le tappe fatte, e la strada per mezzo dai tragitti', () {
      final n = numeriDelViaggio([
        tappa('a', sab, 9, posto: ribeira),
        tappa('b', sab, 11, mezzo: Mezzo.aPiedi, posto: clerigos),
        tappa('c', sab, 13, mezzo: Mezzo.aPiedi, posto: bolsa),
        tappa('d', sab, 15, mezzo: Mezzo.mezzi, posto: foz),
        tappa('e', dom, 10, fatta: false, saltata: true, mezzo: Mezzo.taxi),
      ]);
      expect(n.tappe, 5);
      expect(n.fatte, 4);
      expect(n.piuUsato, Mezzo.aPiedi);
      expect(n.tragittiPerMezzo[Mezzo.aPiedi], 2);
      expect(n.tragittiPerMezzo[Mezzo.taxi], isNull);
      // Ribeira→Clérigos e Clérigos→Bolsa, allungati: fra 1 e 2 km.
      expect(n.metriDelPiuUsato, inInclusiveRange(1000, 2000));
    });

    test('i tragitti non passano da un giorno all\'altro', () {
      final n = numeriDelViaggio([
        tappa('a', sab, 20, posto: ribeira),
        tappa('b', dom, 9, mezzo: Mezzo.aPiedi, posto: foz),
      ]);
      expect(n.piuUsato, isNull);
    });

    test('a pari tragitti vince chi ha fatto più strada', () {
      final n = numeriDelViaggio([
        tappa('a', sab, 9, posto: ribeira),
        tappa('b', sab, 11, mezzo: Mezzo.aPiedi, posto: bolsa),
        tappa('c', sab, 13, mezzo: Mezzo.bici, posto: foz),
      ]);
      expect(n.piuUsato, Mezzo.bici);
    });

    test('le distanze in breve', () {
      expect(distanzaInBreve(780), '800 m');
      expect(distanzaInBreve(2430), '2,4 km');
      expect(distanzaInBreve(14260), '14 km');
    });
  });

  group('momenti dal programma', () {
    test('la prima, il giorno più pieno, la più lontana', () {
      final m = momentiDalProgramma([
        tappa('Ribeira', ven, 10, posto: ribeira),
        tappa('Bolsa', sab, 10, posto: bolsa),
        tappa('Clérigos', sab, 12, posto: clerigos),
        tappa('Foz', sab, 16, posto: foz),
      ]);
      expect([for (final x in m) x.tipo], TipoMomento.values);
      expect(m[0].titolo, 'Ribeira');
      expect(m[0].inizio, const Duration(hours: 10));
      expect(m[1].giorno, soloData(sab));
      expect(m[1].quante, 3);
      expect(m[2].titolo, 'Foz');
      expect(m[2].metri, greaterThan(4000));
    });

    test('contano le fatte; le saltate mai', () {
      final m = momentiDalProgramma([
        tappa('Saltata', ven, 9, fatta: false, saltata: true, posto: foz),
        tappa('Da fare', ven, 10, fatta: false, posto: ribeira),
        tappa('Fatta', ven, 12, posto: bolsa),
      ]);
      expect(m.single.titolo, 'Fatta');
    });

    test('un giorno solo e tutto vicino: solo la prima', () {
      final m = momentiDalProgramma([
        tappa('Ribeira', ven, 10, posto: ribeira),
        tappa('Bolsa', ven, 12, posto: bolsa),
      ]);
      expect(m.single.tipo, TipoMomento.primaTappa);
    });

    test('nessuna tappa: nessun momento', () {
      expect(momentiDalProgramma(const []), isEmpty);
    });
  });

  group('foto da proporre', () {
    FotoDelViaggio foto(
      String id,
      DateTime giorno,
      int ora, [
      ({double lat, double lon})? posto,
    ]) => (id: id, scattata: giorno.add(Duration(hours: ora)), posto: posto);

    final tappe = [
      tappa('Ribeira', ven, 10, posto: ribeira),
      tappa('Clérigos', sab, 11, posto: clerigos),
      tappa('Foz', dom, 16, posto: foz),
      tappa(
        'Saltata',
        dom,
        18,
        fatta: false,
        saltata: true,
        posto: (lat: 41.1700, lon: -8.5800),
      ),
    ];

    test('una per giorno, la più vicina, in ordine di scatto', () {
      final scelte = fotoDaProporre(
        [
          foto('sab-lontana', sab, 9, (lat: 41.1490, lon: -8.6146)),
          foto('sab-vicina', sab, 12, clerigos),
          foto('ven', ven, 11, ribeira),
          foto('dom', dom, 17, foz),
          foto('ven-2', ven, 12, ribeira),
        ],
        tappe,
        inizio: ven,
        fine: dom,
      );
      expect(scelte, ['ven', 'sab-vicina', 'dom']);
    });

    test(
      'fuori dai giorni, lontane, senza posto o vicino a una saltata: no',
      () {
        final scelte = fotoDaProporre(
          [
            foto('prima', DateTime(2026, 10, 9), 12, ribeira),
            foto('dopo', DateTime(2026, 10, 13), 12, ribeira),
            foto('senza posto', sab, 12),
            foto('lontana', sab, 12, (lat: 41.20, lon: -8.60)),
            foto('alla saltata', dom, 18, (lat: 41.1701, lon: -8.5801)),
          ],
          tappe,
          inizio: ven,
          fine: dom,
        );
        expect(scelte, isEmpty);
      },
    );

    test('con un giorno solo di foto, fino a tre da quel giorno', () {
      final scelte = fotoDaProporre(
        [for (var i = 0; i < 5; i++) foto('f$i', ven, 10 + i, ribeira)],
        tappe,
        inizio: ven,
        fine: dom,
      );
      expect(scelte, hasLength(massimoMomenti));
    });
  });
}
