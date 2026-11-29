/// «Qui vicino» (CR-03, passo 1; 08, regola 9; tela, 181–184): i caffè, i
/// ristoranti e i bar intorno a chi guarda o a una tappa. Le regole stanno
/// qui; i locali li trova Google, e non si tengono.
library;

import 'tappe.dart';

/// Che cosa si cerca: le quattro scelte in alto (tela, 182).
enum CategoriaVicini {
  tutto('tutto', 'Tutto'),
  caffe('caffe', 'Caffè'),
  ristoranti('ristoranti', 'Ristoranti'),
  bar('bar', 'Bar');

  const CategoriaVicini(this.codice, this.nome);

  /// Come lo chiede il server, e come si scrive negli eventi.
  final String codice;
  final String nome;
}

/// Che locale è, per il nome della riga e per la tappa che diventa.
enum TipoLocale {
  caffe('Caffè'),
  ristorante('Ristorante'),
  bar('Bar'),
  altro('Locale');

  const TipoLocale(this.nome);

  final String nome;

  /// Dai tipi di Google: il principale, se è uno dei nostri, se no il primo
  /// dei nostri fra gli altri.
  static TipoLocale daGoogle(String? principale, Iterable<String> tipi) {
    TipoLocale? di(String t) => switch (t) {
      'cafe' || 'coffee_shop' || 'cafeteria' => TipoLocale.caffe,
      'bar' || 'wine_bar' || 'pub' || 'cocktail_bar' => TipoLocale.bar,
      _ when t == 'restaurant' || t.endsWith('_restaurant') =>
        TipoLocale.ristorante,
      _ => null,
    };
    if (principale != null) {
      if (di(principale) case final t?) return t;
    }
    for (final t in tipi) {
      if (di(t) case final tipo?) return tipo;
    }
    return TipoLocale.altro;
  }
}

/// Quanto lontano si cerca: una passeggiata.
const raggioVicini = 800;

/// La tappa che un locale diventa (tela, 183): un nome nostro, non quello di
/// Google, che non si tiene (ADR-014). Il caffè è una pausa breve, il
/// ristorante un pasto — pranzo o cena secondo l'ora —, il bar un aperitivo.
({String titolo, TipoTappa tipo, Duration durata}) tappaDalLocale(
  TipoLocale tipo,
  Duration alle,
) => switch (tipo) {
  TipoLocale.caffe => (
    titolo: 'Caffè',
    tipo: TipoTappa.pausa,
    durata: const Duration(minutes: 30),
  ),
  TipoLocale.ristorante => (
    titolo: alle < const Duration(hours: 16) ? 'Pranzo' : 'Cena',
    tipo: TipoTappa.pasto,
    durata: TipoTappa.pasto.durataProposta,
  ),
  TipoLocale.bar => (
    titolo: alle < const Duration(hours: 16) ? 'Bar' : 'Aperitivo',
    tipo: TipoTappa.pausa,
    durata: const Duration(hours: 1),
  ),
  TipoLocale.altro => (
    titolo: 'Pausa',
    tipo: TipoTappa.pausa,
    durata: const Duration(minutes: 45),
  ),
};
