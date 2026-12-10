import 'package:flutter_test/flutter_test.dart';
import 'package:trolley/dominio/racconti.dart';

/// Quale luogo raccontare (CR-01; 09, regola 18).
void main() {
  const qui = (lat: 41.1413, lon: -8.6155);
  // Circa 80 metri a nord, e circa 400.
  const bolsa = LuogoDaRaccontare(
    chiave: 'it:1',
    titolo: 'Palácio da Bolsa',
    posto: (lat: 41.1420, lon: -8.6155),
  );
  const chiesa = LuogoDaRaccontare(
    chiave: 'it:2',
    titolo: 'Chiesa di San Francesco',
    posto: (lat: 41.1416, lon: -8.6155),
  );
  const lontano = LuogoDaRaccontare(
    chiave: 'it:3',
    titolo: 'Torre dos Clérigos',
    posto: (lat: 41.1449, lon: -8.6155),
  );

  test('il più vicino entro 150 metri, con la distanza', () {
    final v = luogoVicino(qui, [bolsa, chiesa, lontano])!;
    expect(v.luogo, chiesa);
    expect(v.metri, closeTo(33, 2));
    expect(luogoVicino(qui, [lontano]), isNull);
    expect(luogoVicino(qui, const []), isNull);
  });

  test('per una tappa: il titolo più somigliante, senza accenti; a pari, il '
      'più vicino; mai oltre 150 metri', () {
    expect(
      luogoDellaTappa('Visita al Palacio da Bolsa', qui, [chiesa, bolsa]),
      bolsa,
    );
    expect(luogoDellaTappa('Pranzo', qui, [bolsa, chiesa]), chiesa);
    expect(luogoDellaTappa('Torre dos Clérigos', qui, [lontano]), isNull);
  });
}
