import 'package:flutter_test/flutter_test.dart';
import 'package:trolley/dominio/tappe.dart';
import 'package:trolley/dominio/vicini.dart';

/// «Qui vicino» (CR-03; tela, 182–183): che locale è, e che tappa diventa.
void main() {
  test('il tipo dal principale di Google, se no dagli altri', () {
    expect(TipoLocale.daGoogle('coffee_shop', const []), TipoLocale.caffe);
    expect(
      TipoLocale.daGoogle('portuguese_restaurant', const []),
      TipoLocale.ristorante,
    );
    expect(TipoLocale.daGoogle('wine_bar', const []), TipoLocale.bar);
    expect(
      TipoLocale.daGoogle('food', const ['point_of_interest', 'restaurant']),
      TipoLocale.ristorante,
    );
    expect(TipoLocale.daGoogle(null, const ['store']), TipoLocale.altro);
  });

  test('la tappa ha un nome nostro, secondo il tipo e l\'ora', () {
    const mezzogiorno = Duration(hours: 13);
    const sera = Duration(hours: 20);
    expect(tappaDalLocale(TipoLocale.ristorante, mezzogiorno).titolo, 'Pranzo');
    expect(tappaDalLocale(TipoLocale.ristorante, sera).titolo, 'Cena');
    expect(tappaDalLocale(TipoLocale.ristorante, sera).tipo, TipoTappa.pasto);
    expect(tappaDalLocale(TipoLocale.bar, sera).titolo, 'Aperitivo');
    final caffe = tappaDalLocale(TipoLocale.caffe, mezzogiorno);
    expect(
      (caffe.titolo, caffe.tipo, caffe.durata),
      ('Caffè', TipoTappa.pausa, const Duration(minutes: 30)),
    );
  });
}
