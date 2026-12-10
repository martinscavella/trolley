/// Il viaggio raccontato (CR-08; 10, regole 10–14; tela, 192–202): quali
/// schermate, quali numeri, quali momenti e quali foto proporre. La
/// notifica del giorno dopo sta con le altre, in dominio/notifiche.dart. Le
/// regole stanno qui; le schermate in schermate/racconto_viaggio
/// e le foto, che non lasciano mai il telefono, in dati/foto.dart.
library;

import 'calendario.dart';
import 'mappa.dart';
import 'tragitti.dart';

/// Una tappa del viaggio vista dal racconto: dove sta nel tempo, com'è
/// andata, come ci si è arrivati e dove sta.
typedef TappaRaccontata = ({
  String id,
  String titolo,
  DateTime giorno,
  Duration inizio,
  Duration fine,
  bool fatta,
  bool saltata,
  Mezzo? mezzo,
  Coordinate? posto,
});

/// Le schermate del racconto, nell'ordine in cui scorrono.
enum SchermataRacconto { apertura, numeri, momenti, traguardi, finale }

/// I traguardi solo se il viaggio è verificato e ne ha portati (regola 12):
/// gli altri hanno il racconto senza quella schermata, e senza dire perché.
List<SchermataRacconto> schermateDelRacconto({
  required bool verificato,
  required int traguardi,
}) => [
  for (final s in SchermataRacconto.values)
    if (s != SchermataRacconto.traguardi || (verificato && traguardi > 0)) s,
];

/// Quanto dura una schermata se non la si tocca.
const durataSchermata = Duration(seconds: 6);

/// I numeri del viaggio (tela, 195).
class NumeriDelViaggio {
  const NumeriDelViaggio({
    required this.tappe,
    required this.fatte,
    required this.metriPerMezzo,
    required this.tragittiPerMezzo,
  });

  /// Le tappe del viaggio, e quelle fatte.
  final int tappe;
  final int fatte;

  /// Quanta strada con ogni mezzo, a stima: la linea d'aria allungata come
  /// sulla giornata (ADR-015). Solo i tragitti con il mezzo detto.
  final Map<Mezzo, double> metriPerMezzo;
  final Map<Mezzo, int> tragittiPerMezzo;

  /// Il mezzo con più tragitti; a pari, quello con più strada. `null` se
  /// nessun tragitto ha il mezzo.
  Mezzo? get piuUsato {
    Mezzo? migliore;
    for (final m in Mezzo.values) {
      final n = tragittiPerMezzo[m] ?? 0;
      if (n == 0) continue;
      final b = migliore;
      if (b == null ||
          n > tragittiPerMezzo[b]! ||
          (n == tragittiPerMezzo[b]! &&
              (metriPerMezzo[m] ?? 0) > (metriPerMezzo[b] ?? 0))) {
        migliore = m;
      }
    }
    return migliore;
  }

  /// La strada fatta con il mezzo più usato.
  double? get metriDelPiuUsato =>
      piuUsato == null ? null : metriPerMezzo[piuUsato];
}

NumeriDelViaggio numeriDelViaggio(Iterable<TappaRaccontata> tappe) {
  final metri = <Mezzo, double>{};
  final quanti = <Mezzo, int>{};
  final perGiorno = <DateTime, List<TappaRaccontata>>{};
  for (final t in tappe) {
    perGiorno.putIfAbsent(soloData(t.giorno), () => []).add(t);
  }
  for (final giorno in perGiorno.values) {
    final tragitti = tragittiDelGiorno([
      for (final t in giorno)
        (
          id: t.id,
          inizio: t.inizio,
          fine: t.fine,
          saltata: t.saltata,
          mezzo: t.mezzo,
          posto: t.posto,
        ),
    ]);
    for (final tr in tragitti) {
      final m = tr.mezzo;
      final d = tr.metri;
      if (m == null || d == null) continue;
      metri[m] = (metri[m] ?? 0) + d * allungamento;
      quanti[m] = (quanti[m] ?? 0) + 1;
    }
  }
  final tutte = tappe.toList();
  return NumeriDelViaggio(
    tappe: tutte.length,
    fatte: tutte.where((t) => t.fatta).length,
    metriPerMezzo: metri,
    tragittiPerMezzo: quanti,
  );
}

/// Una distanza in breve: «800 m», «2,4 km», «14 km».
String distanzaInBreve(double metri) {
  if (metri < 1000) return '${(metri / 50).round() * 50} m';
  if (metri < 10000) {
    return '${(metri / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
  }
  return '${(metri / 1000).round()} km';
}

/// Un momento quando le foto non ci sono (tela, 198): dal programma.
enum TipoMomento { primaTappa, giornoPiuPieno, piuLontana }

class MomentoDalProgramma {
  const MomentoDalProgramma({
    required this.tipo,
    required this.titolo,
    required this.giorno,
    this.inizio,
    this.quante,
    this.metri,
  });

  final TipoMomento tipo;

  /// La tappa; per il giorno più pieno, la prima tappa di quel giorno.
  final String titolo;
  final DateTime giorno;
  final Duration? inizio;

  /// Le tappe del giorno più pieno.
  final int? quante;

  /// Dalla prima tappa, per la più lontana.
  final double? metri;
}

/// Al massimo tre: la prima tappa, il giorno più pieno (se ne ha almeno due
/// e il viaggio più di un giorno), la tappa più lontana dalla prima (oltre
/// 500 m). Contano le fatte; se nessuna è segnata, quelle non saltate.
List<MomentoDalProgramma> momentiDalProgramma(Iterable<TappaRaccontata> tappe) {
  final fatte = [
    for (final t in tappe)
      if (t.fatta) t,
  ];
  final base = fatte.isNotEmpty
      ? fatte
      : [
          for (final t in tappe)
            if (!t.saltata) t,
        ];
  if (base.isEmpty) return const [];
  int prima(TappaRaccontata a, TappaRaccontata b) {
    final g = soloData(a.giorno).compareTo(soloData(b.giorno));
    return g != 0 ? g : a.inizio.compareTo(b.inizio);
  }

  final inOrdine = [...base]..sort(prima);
  final inizio = inOrdine.first;
  final momenti = [
    MomentoDalProgramma(
      tipo: TipoMomento.primaTappa,
      titolo: inizio.titolo,
      giorno: soloData(inizio.giorno),
      inizio: inizio.inizio,
    ),
  ];
  final perGiorno = <DateTime, List<TappaRaccontata>>{};
  for (final t in inOrdine) {
    perGiorno.putIfAbsent(soloData(t.giorno), () => []).add(t);
  }
  if (perGiorno.length > 1) {
    MapEntry<DateTime, List<TappaRaccontata>>? pieno;
    for (final e in perGiorno.entries) {
      if (pieno == null || e.value.length > pieno.value.length) pieno = e;
    }
    if (pieno != null && pieno.value.length >= 2) {
      momenti.add(
        MomentoDalProgramma(
          tipo: TipoMomento.giornoPiuPieno,
          titolo: pieno.value.first.titolo,
          giorno: pieno.key,
          quante: pieno.value.length,
        ),
      );
    }
  }
  final da = inizio.posto;
  if (da != null) {
    TappaRaccontata? lontana;
    double distanza = 500;
    for (final t in inOrdine.skip(1)) {
      final p = t.posto;
      if (p == null) continue;
      final d = distanzaInMetri(da, p);
      if (d > distanza) {
        distanza = d;
        lontana = t;
      }
    }
    if (lontana != null) {
      momenti.add(
        MomentoDalProgramma(
          tipo: TipoMomento.piuLontana,
          titolo: lontana.titolo,
          giorno: soloData(lontana.giorno),
          metri: distanza,
        ),
      );
    }
  }
  return momenti;
}

/// Una foto del telefono, vista dal racconto: solo quando e dove. La foto
/// resta sul telefono (regola 11).
typedef FotoDelViaggio = ({String id, DateTime scattata, Coordinate? posto});

/// Quanto vicino a una tappa dev'essere stata scattata una foto.
const raggioDeiMomenti = 500.0;

/// Quante foto stanno nel racconto, e nell'immagine.
const massimoMomenti = 3;

/// Le foto da proporre (tela, 196): scattate nei giorni del viaggio (fra
/// [inizio] e [fine], compresi) entro [raggioDeiMomenti] da una tappa non
/// saltata. Una per giorno finché ci sono giorni, la più vicina a una tappa;
/// poi le altre. In ordine di scatto.
List<String> fotoDaProporre(
  Iterable<FotoDelViaggio> foto,
  Iterable<TappaRaccontata> tappe, {
  required DateTime inizio,
  required DateTime fine,
}) {
  final posti = [
    for (final t in tappe)
      if (!t.saltata && t.posto != null) t.posto!,
  ];
  if (posti.isEmpty) return const [];
  final da = soloData(inizio);
  final a = soloData(fine);
  final vicine = <(FotoDelViaggio, double)>[];
  for (final f in foto) {
    final giorno = soloData(f.scattata);
    if (giorno.isBefore(da) || giorno.isAfter(a)) continue;
    final p = f.posto;
    if (p == null) continue;
    var meno = double.infinity;
    for (final q in posti) {
      final d = distanzaInMetri(p, q);
      if (d < meno) meno = d;
    }
    if (meno <= raggioDeiMomenti) vicine.add((f, meno));
  }
  final perGiorno = <DateTime, List<(FotoDelViaggio, double)>>{};
  for (final v in vicine) {
    perGiorno.putIfAbsent(soloData(v.$1.scattata), () => []).add(v);
  }
  for (final l in perGiorno.values) {
    l.sort((x, y) {
      final d = x.$2.compareTo(y.$2);
      return d != 0 ? d : x.$1.scattata.compareTo(y.$1.scattata);
    });
  }
  final giorni = perGiorno.keys.toList()..sort();
  final scelte = <FotoDelViaggio>[];
  for (var giro = 0; scelte.length < massimoMomenti; giro++) {
    var preso = false;
    for (final g in giorni) {
      final l = perGiorno[g]!;
      if (giro < l.length && scelte.length < massimoMomenti) {
        scelte.add(l[giro].$1);
        preso = true;
      }
    }
    if (!preso) break;
  }
  scelte.sort((x, y) => x.scattata.compareTo(y.scattata));
  return [for (final f in scelte) f.id];
}
