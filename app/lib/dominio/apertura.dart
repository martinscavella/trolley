/// Gli orari di apertura di un posto (CR-06, passo 3; poi CR-03 per gli
/// avvisi sulle tappe): in che ore di un certo giorno è aperto, nell'ora del
/// posto. Gli orari arrivano dal fornitore e non si tengono (ADR-014): queste
/// regole lavorano su quello che arriva, finché la schermata è aperta.
library;

/// Un'apertura: da quando a quando, in un giorno della settimana. Il giorno
/// è quello di Google: 0 è domenica, 6 sabato. Se chiude il giorno dopo
/// (un bar fino alle 2), [chiude] va oltre le 24 ore.
class Apertura {
  const Apertura({required this.giorno, required this.apre, this.chiude});

  final int giorno;
  final Duration apre;

  /// `null`: non chiude (aperto sempre).
  final Duration? chiude;
}

/// Quando un posto è aperto, giorno per giorno.
class OrariDiApertura {
  const OrariDiApertura(this.aperture);

  final List<Apertura> aperture;

  /// Aperto sempre: una sola apertura senza chiusura.
  bool get sempre => aperture.length == 1 && aperture.single.chiude == null;

  /// Le aperture del giorno di [data], in ordine. Vuoto: chiuso tutto il
  /// giorno.
  List<({Duration apre, Duration chiude})> del(DateTime data) {
    if (sempre) {
      return const [(apre: Duration.zero, chiude: Duration(hours: 24))];
    }
    final giorno = data.weekday % 7;
    return [
      for (final a in aperture)
        if (a.giorno == giorno)
          (apre: a.apre, chiude: a.chiude ?? const Duration(hours: 24)),
    ]..sort((x, y) => x.apre.compareTo(y.apre));
  }

  /// Gli orari di una risposta di Google (`regularOpeningHours.periods`);
  /// `null` se non ce ne sono.
  static OrariDiApertura? daGoogle(Object? json) {
    if (json is! Map) return null;
    final periodi = json['periods'];
    if (periodi is! List || periodi.isEmpty) return null;
    final aperture = <Apertura>[];
    for (final p in periodi.whereType<Map>()) {
      final apre = _punto(p['open']);
      if (apre == null) continue;
      final chiude = _punto(p['close']);
      Duration? fine;
      if (chiude != null) {
        // Chiude un altro giorno della settimana: sono ore in più.
        final giorni = (chiude.giorno - apre.giorno) % 7;
        fine = Duration(days: giorni) + chiude.ora;
        if (fine <= apre.ora) fine += const Duration(days: 7);
      }
      aperture.add(Apertura(giorno: apre.giorno, apre: apre.ora, chiude: fine));
    }
    return aperture.isEmpty ? null : OrariDiApertura(aperture);
  }

  static ({int giorno, Duration ora})? _punto(Object? json) {
    if (json is! Map) return null;
    final giorno = json['day'];
    if (giorno is! int || giorno < 0 || giorno > 6) return null;
    final ore = json['hour'] is int ? json['hour'] as int : 0;
    final minuti = json['minute'] is int ? json['minute'] as int : 0;
    return (giorno: giorno, ora: Duration(hours: ore, minutes: minuti));
  }
}

/// Perché una tappa trova chiuso (CR-03, passo 2; 08, regola 10; tela,
/// 185–186). Il [codice] è quello che si tiene sul telefono e negli eventi:
/// un verdetto sulla nostra tappa, non gli orari di Google.
enum Chiusura {
  /// Google dice che ha chiuso per sempre.
  perSempre('per_sempre'),

  /// Google dice che per ora è chiuso.
  perOra('per_ora'),

  /// Quel giorno è chiuso.
  tuttoIlGiorno('tutto_il_giorno'),

  /// All'ora in cui comincia la tappa è chiuso.
  allInizio('all_inizio'),

  /// Apre, ma chiude prima che la tappa finisca.
  primaDellaFine('prima_della_fine');

  const Chiusura(this.codice);

  final String codice;

  static Chiusura? daCodice(String? codice) =>
      values.where((c) => c.codice == codice).firstOrNull;

  /// Com'è detta sulla giornata, dopo l'orario (tela, 185).
  String get breve => switch (this) {
    perSempre => 'ha chiuso',
    perOra => 'chiuso per ora',
    tuttoIlGiorno => 'chiuso tutto il giorno',
    allInizio => 'chiuso a quell\'ora',
    primaDellaFine => 'chiude prima della fine',
  };
}

/// Le aperture che toccano il giorno di [data], nelle ore di quel giorno:
/// le sue, e quelle del giorno prima che vanno oltre la mezzanotte (un bar
/// aperto fino alle 2).
List<({Duration apre, Duration chiude})> aperturaDelGiorno(
  OrariDiApertura orari,
  DateTime data,
) {
  const giorno = Duration(hours: 24);
  final prima = DateTime(data.year, data.month, data.day - 1);
  final tutte = [
    for (final a in orari.del(prima))
      if (a.chiude > giorno) (apre: Duration.zero, chiude: a.chiude - giorno),
    ...orari.del(data),
  ]..sort((x, y) => x.apre.compareTo(y.apre));
  // Due aperture che si toccano sono una sola: 10–14 e 14–18 è 10–18.
  final unite = <({Duration apre, Duration chiude})>[];
  for (final a in tutte) {
    final ultima = unite.lastOrNull;
    if (ultima != null && a.apre <= ultima.chiude) {
      if (a.chiude > ultima.chiude) {
        unite.last = (apre: ultima.apre, chiude: a.chiude);
      }
    } else {
      unite.add(a);
    }
  }
  return unite;
}

/// Se una tappa del giorno [data], dalle [inizio] per [durata], trova chiuso
/// (08, regola 10). `null`: è aperto, o non si sa (Google non ha gli
/// orari). Le ore della tappa sono quelle del posto, come le ore della
/// giornata.
Chiusura? chiusuraDellaTappa({
  required OrariDiApertura? orari,
  required DateTime data,
  required Duration inizio,
  required Duration durata,
  bool chiusoPerSempre = false,
  bool chiusoPerOra = false,
}) {
  if (chiusoPerSempre) return Chiusura.perSempre;
  if (chiusoPerOra) return Chiusura.perOra;
  if (orari == null || orari.sempre) return null;
  final aperture = aperturaDelGiorno(orari, data);
  if (aperture.isEmpty) return Chiusura.tuttoIlGiorno;
  final dentro = aperture
      .where((a) => a.apre <= inizio && inizio < a.chiude)
      .firstOrNull;
  if (dentro == null) return Chiusura.allInizio;
  return inizio + durata > dentro.chiude ? Chiusura.primaDellaFine : null;
}
