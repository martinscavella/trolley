/// «Raccontamelo» (CR-01; 09, regola 18): quale luogo raccontare. I luoghi
/// sono le voci di Wikipedia con le coordinate (ADR-016); qui si sceglie
/// quello vicino a chi guarda, o quello di una tappa.
library;

import 'mappa.dart';

/// Entro quanto un luogo è «vicino» (09, regola 18).
const raggioRacconti = 150.0;

/// Un luogo che si può raccontare: una voce di Wikipedia, con dove sta.
class LuogoDaRaccontare {
  const LuogoDaRaccontare({
    required this.chiave,
    required this.titolo,
    required this.posto,
  });

  /// La lingua e il numero della voce: «it:12345».
  final String chiave;

  /// Il titolo della voce, com'è.
  final String titolo;
  final Coordinate posto;

  @override
  bool operator ==(Object other) =>
      other is LuogoDaRaccontare && other.chiave == chiave;

  @override
  int get hashCode => chiave.hashCode;
}

/// Il luogo più vicino a [qui], se è entro [raggioRacconti]: quello di
/// «Sei vicino al …» in «Adesso». Con la sua distanza.
({LuogoDaRaccontare luogo, double metri})? luogoVicino(
  Coordinate qui,
  Iterable<LuogoDaRaccontare> luoghi,
) {
  ({LuogoDaRaccontare luogo, double metri})? migliore;
  for (final l in luoghi) {
    final metri = distanzaInMetri(qui, l.posto);
    if (metri > raggioRacconti) continue;
    if (migliore == null || metri < migliore.metri) {
      migliore = (luogo: l, metri: metri);
    }
  }
  return migliore;
}

/// Il luogo di una tappa: fra quelli entro [raggioRacconti] dal suo
/// [posto], quello il cui titolo somiglia di più al [titolo] della tappa
/// («Torre dos Clérigos» e «Torre dei Chierici» hanno «torre» in comune);
/// a pari somiglianza, il più vicino. Una tappa «Pranzo» non somiglia a
/// niente: si prende il più vicino.
LuogoDaRaccontare? luogoDellaTappa(
  String titolo,
  Coordinate posto,
  Iterable<LuogoDaRaccontare> luoghi,
) {
  final parole = _parole(titolo);
  LuogoDaRaccontare? migliore;
  var somiglianza = -1;
  var distanza = double.infinity;
  for (final l in luoghi) {
    final metri = distanzaInMetri(posto, l.posto);
    if (metri > raggioRacconti) continue;
    final s = _parole(l.titolo).intersection(parole).length;
    if (s > somiglianza || (s == somiglianza && metri < distanza)) {
      (migliore, somiglianza, distanza) = (l, s, metri);
    }
  }
  return migliore;
}

/// Le parole che contano di un titolo, senza accenti e senza le piccole.
Set<String> _parole(String testo) {
  const accenti = {
    'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', //
    'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', //
    'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', //
    'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ø': 'o', //
    'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', 'ç': 'c', 'ñ': 'n', //
  };
  final semplice = [
    for (final c in testo.toLowerCase().split('')) accenti[c] ?? c,
  ].join();
  return {
    for (final p in semplice.split(RegExp(r'[^a-z0-9]+')))
      if (p.length > 3) p,
  };
}
