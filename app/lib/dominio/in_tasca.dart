/// La giornata in tasca (punti aperti, «Le live activity»; tela, 203–209):
/// quello che «Adesso» ha in cima, sullo schermo bloccato e nella Dynamic
/// Island, per chi è in giro e non ha voglia di aprire l'app.
///
/// Senza il programma sviluppatori l'app non può aggiornarla da lontano:
/// la aggiorna quando gira. Per questo ogni vista porta con sé quella che
/// viene dopo nel tempo ([VistaInTasca.poi], che il telefono mostra da solo
/// quando la vista scade) e quella dopo un gesto fatto dallo schermo
/// bloccato ([VistaInTasca.dopo]), già scritte qui. Le regole sono quelle
/// di «Adesso» (adesso.dart): qui si mettono in parole.
library;

import 'dart:math';

import 'adesso.dart';
import 'mappa.dart';
import 'mezzi_pubblici.dart';
import 'tragitti.dart';

/// Che cosa dice la vista.
enum TipoInTasca {
  /// C'è tempo prima di partire: fino a quando (tela, 207).
  libero,

  /// È quasi ora di partire: il conto alla rovescia (tela, 203).
  parti,

  /// È l'ora della tappa, o si è già lì: «Fatta» e «Salta» (tela, 206).
  ora,

  /// Coi mezzi pubblici: la linea e dove scendere (tela, 208).
  mezzi,

  /// Tutte le tappe di oggi sono segnate.
  finita,
}

/// I pulsanti della vista. «Fatta» e «Salta» si fanno dallo schermo
/// bloccato; gli altri aprono l'app.
enum AzioneInTasca {
  portami('portami'),
  fatta('fatta'),
  salta('salta'),
  vicino('vicino'),
  passi('passi');

  const AzioneInTasca(this.codice);
  final String codice;
}

/// Una vista della giornata in tasca. I testi sono già scritti: il telefono
/// li mette dove dice la tela.
class VistaInTasca {
  const VistaInTasca({
    required this.tipo,
    required this.viaggioId,
    required this.sopra,
    required this.titolo,
    this.tappaId,
    this.grande,
    this.conto,
    this.alle,
    this.prima,
    this.riga,
    this.mezzo,
    this.chiude = false,
    this.linea,
    this.fermate,
    this.fermata,
    this.isola,
    this.azioni = const [],
    this.scade,
    this.poi,
    this.dopo,
  });

  final TipoInTasca tipo;
  final String viaggioId;

  /// La tappa dei pulsanti, se ce n'è una.
  final String? tappaId;

  /// La riga piccola in alto: «PORTO · TAPPA 3 DI 5».
  final String sopra;

  /// La riga in grassetto: la tappa, «Poi Palácio da Bolsa», «Scendi a…».
  final String titolo;

  /// Sopra il numero grande: «Parti fra», «Libero fino alle».
  final String? grande;

  /// Il numero grande che si conta da solo fino a qui.
  final DateTime? conto;

  /// Il numero grande fermo, quando non si conta: «16:15».
  final String? alle;

  /// La tappa appena segnata: «Fatta: Torre dos Clérigos».
  final String? prima;

  /// La riga sotto il titolo: «alle 15:00 · 25 min a piedi».
  final String? riga;

  /// Il mezzo, per l'icona: il codice di [Mezzo], o quello di [Veicolo].
  final String? mezzo;

  /// [riga] dice quando chiude il posto: si mostra con l'orologio giallo.
  final bool chiude;

  /// Coi mezzi: la linea, quante fermate si fanno e quante sono fatte.
  final String? linea;
  final int? fermate;
  final int? fermata;

  /// A destra nella Dynamic Island chiusa, quando non c'è [conto].
  final String? isola;
  final List<AzioneInTasca> azioni;

  /// Quando la vista non vale più: allora il telefono mostra [poi].
  final DateTime? scade;
  final VistaInTasca? poi;

  /// Quella da mostrare dopo «Fatta» o «Salta» dallo schermo bloccato, con
  /// la tappa appena segnata in [prima] (il telefono ci mette davanti
  /// «Fatta:» o «Saltata:»).
  final VistaInTasca? dopo;

  /// Come la legge il telefono. Le chiavi sono corte: iOS tiene al massimo
  /// 4 KB per una live activity. Le ore in secondi dal 1970.
  Map<String, Object?> toJson() => {
    'ti': tipo.name,
    'v': viaggioId,
    't': ?tappaId,
    's': sopra,
    'n': titolo,
    'g': ?grande,
    if (conto != null) 'c': _secondi(conto!),
    'a': ?alle,
    'p': ?prima,
    'r': ?riga,
    'm': ?mezzo,
    if (chiude) 'k': true,
    'l': ?linea,
    'f': ?fermate,
    'fi': ?fermata,
    'i': ?isola,
    if (azioni.isNotEmpty) 'az': [for (final a in azioni) a.codice],
    if (scade != null) 'sc': _secondi(scade!),
    if (poi != null) 'poi': [poi!.toJson()],
    if (dopo != null) 'd': [dopo!.toJson()],
  };

  static int _secondi(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;

  @override
  String toString() => toJson().toString();
}

/// Una tappa di oggi vista dalla giornata in tasca, nel suo ordine.
typedef TappaInTasca = ({
  String id,
  String titolo,

  /// Quando comincia e quanto dura, nel programma.
  Duration inizio,
  Duration durata,

  /// Da fare, fatta o saltata.
  bool daFare,
  bool fatta,
  Mezzo? mezzo,

  /// Quanto è lontana dalla tappa prima, e da dove si è se il telefono lo
  /// sa, in linea d'aria.
  double? metriDaPrima,
  double? metriDaQui,

  /// Quando chiude oggi il posto, se Google lo dice.
  Duration? chiude,
});

/// Quanti passi avanti nel tempo una vista si porta dietro: libero, poi
/// parti, poi l'ora della tappa.
const _passiAvanti = 2;

/// La giornata in tasca [adesso], in un giorno [oggi] di [tappe] in ordine.
/// `null` se oggi non c'è niente: la live activity si chiude.
VistaInTasca? giornataInTasca({
  required String viaggioId,
  required String luogo,
  required DateTime oggi,
  required List<TappaInTasca> tappe,
  required Duration adesso,
}) {
  if (tappe.isEmpty) return null;
  final v = _Calcolo(
    viaggioId,
    luogo.toUpperCase(),
    oggi,
    tappe,
  ).vista(adesso, qui: true, passi: _passiAvanti, conDopo: true);
  return v.tipo == TipoInTasca.finita ? null : v;
}

class _Calcolo {
  _Calcolo(this.viaggioId, this.luogo, this.oggi, this.tappe);

  final String viaggioId;
  final String luogo;
  final DateTime oggi;
  final List<TappaInTasca> tappe;

  DateTime _alle(Duration d) =>
      DateTime(oggi.year, oggi.month, oggi.day).add(d);

  /// [qui]: si conta da dove si è; dopo un gesto no, si è alla tappa
  /// appena segnata.
  VistaInTasca vista(
    Duration adesso, {
    bool qui = false,
    String? prima,
    required int passi,
    required bool conDopo,
  }) {
    final stato = cosaSuccedeAdesso<TappaInTasca>(
      tappe: tappe,
      oraDi: (t) => t.inizio,
      durataDi: (t) => t.durata,
      daFare: (t) => t.daFare,
      inizioGiornata: Duration.zero,
      adesso: adesso,
    );
    final n = tappe.length;
    final fatte = tappe.where((t) => t.fatta).length;
    final corrente = stato.corrente;
    if (corrente == null) {
      return VistaInTasca(
        tipo: TipoInTasca.finita,
        viaggioId: viaggioId,
        sopra: '$fatte DI $n FATTE',
        titolo: 'Giornata finita',
        prima: prima,
      );
    }
    final t = corrente.tappa;
    final orario = corrente.orario;
    final daQui = qui ? t.metriDaQui : null;
    final sopraTappa = '$luogo · TAPPA ${tappe.indexOf(t) + 1} DI $n';
    final numero = '${tappe.indexOf(t) + 1}/$n';

    // Dopo un gesto dallo schermo bloccato: la stessa giornata con questa
    // tappa segnata, da dove si è (cioè lì).
    VistaInTasca? dopo() {
      if (!conDopo) return null;
      final segnata = [
        for (final x in tappe)
          x.id == t.id
              ? (
                  id: x.id,
                  titolo: x.titolo,
                  inizio: x.inizio,
                  durata: x.durata,
                  daFare: false,
                  fatta: true,
                  mezzo: x.mezzo,
                  metriDaPrima: x.metriDaPrima,
                  metriDaQui: null,
                  chiude: x.chiude,
                )
              : x,
      ];
      return _Calcolo(
        viaggioId,
        luogo,
        oggi,
        segnata,
      ).vista(adesso, prima: t.titolo, passi: _passiAvanti, conDopo: false);
    }

    VistaInTasca ora({required bool qui}) {
      final chiude = t.chiude != null && t.chiude! > adesso;
      return VistaInTasca(
        tipo: TipoInTasca.ora,
        viaggioId: viaggioId,
        tappaId: t.id,
        sopra: qui
            ? 'SEI LÌ · TAPPA ${tappe.indexOf(t) + 1} DI $n'
            : sopraTappa,
        prima: prima,
        titolo: t.titolo,
        riga: chiude
            ? 'chiude alle ${_ora(t.chiude!)}'
            : switch (stato.puntualita!) {
                Puntualita.inArrivo => 'alle ${_ora(orario.inizio)}',
                Puntualita.inCorso => 'fino alle ${_ora(orario.fine)}',
                Puntualita.indietro =>
                  'in programma dalle ${_ora(orario.inizio)}',
              },
        chiude: chiude,
        mezzo: t.mezzo?.codice,
        isola: numero,
        azioni: const [AzioneInTasca.fatta, AzioneInTasca.salta],
        dopo: dopo(),
      );
    }

    if (stato.puntualita != Puntualita.inArrivo) return ora(qui: _li(daQui));

    final metri = daQui ?? t.metriDaPrima;
    final p = Partenza(inizio: orario.inizio, mezzo: t.mezzo, metri: metri);
    if (p.giaQui) return ora(qui: true);
    final tragitto = p.tragitto;
    final mezzo = t.mezzo;
    final comeCiVai = mezzo != null && tragitto != null
        ? '${_minuti(tragitto)} ${mezzoInFrase(mezzo)}'
        : null;
    // Più avanti nel tempo la tappa è la stessa, e si è ancora qui.
    VistaInTasca? piuAvanti(Duration quando) => passi > 0
        ? vista(
            quando,
            qui: qui,
            prima: prima,
            passi: passi - 1,
            conDopo: conDopo,
          )
        : null;

    if (!p.imminente(adesso)) {
      final dalle = p.alle - anticipo;
      return VistaInTasca(
        tipo: TipoInTasca.libero,
        viaggioId: viaggioId,
        tappaId: t.id,
        sopra: prima != null ? '$fatte DI $n FATTE' : sopraTappa,
        grande: 'Libero fino alle',
        alle: _ora(p.alle),
        prima: prima,
        titolo: 'Poi ${t.titolo}',
        riga: comeCiVai ?? 'alle ${_ora(orario.inizio)}',
        mezzo: mezzo?.codice,
        isola: _ora(p.alle),
        azioni: const [AzioneInTasca.vicino],
        scade: _alle(dalle),
        poi: piuAvanti(dalle),
      );
    }
    final fra = p.fra(adesso);
    return VistaInTasca(
      tipo: TipoInTasca.parti,
      viaggioId: viaggioId,
      tappaId: t.id,
      sopra: sopraTappa,
      grande: fra > Duration.zero ? 'Parti fra' : 'Parti',
      conto: fra > Duration.zero ? _alle(p.alle) : null,
      alle: fra > Duration.zero ? null : 'adesso',
      prima: prima,
      titolo: t.titolo,
      riga: ['alle ${_ora(orario.inizio)}', ?comeCiVai].join(' · '),
      mezzo: mezzo?.codice,
      isola: fra > Duration.zero ? null : 'ora',
      azioni: const [AzioneInTasca.portami, AzioneInTasca.salta],
      scade: _alle(orario.inizio),
      poi: piuAvanti(orario.inizio),
      dopo: dopo(),
    );
  }

  static bool _li(double? metri) => metri != null && metri < giaLi;
}

/// Coi mezzi, su una linea (tela, 208–209): dove scendere e fra quante
/// fermate, dalla posizione [qui] se c'è, se no dall'orologio. Google dice
/// solo quante fermate si fanno, non dove sono: si contano come se fossero
/// a distanza uguale lungo la linea, o nel tempo.
VistaInTasca vistaCoiMezzi({
  required String viaggioId,
  required String tappaId,
  required String verso,
  required SullaLinea linea,
  required DateTime adesso,
  Coordinate? qui,
}) {
  final fermate = linea.fermate;
  final (partenza, arrivo) = (linea.partenza, linea.arrivo);
  double? fatto;
  if (qui != null) {
    fatto = lungoIlSegmento(qui, linea.inizio, linea.fine);
  } else if (partenza != null && arrivo != null && arrivo.isAfter(partenza)) {
    fatto =
        (adesso.difference(partenza).inSeconds /
                arrivo.difference(partenza).inSeconds)
            .clamp(0.0, 1.0);
  }
  final fatte = fermate == null || fatto == null
      ? null
      : min((fatto * fermate).floor(), fermate);
  final mancano = fermate == null || fatte == null ? null : fermate - fatte;
  final dove = linea.scendi;
  final scendi = dove == null ? 'Scendi alla tua fermata' : 'Scendi a $dove';
  final titolo = switch (mancano) {
    null => scendi,
    0 => dove == null ? 'Scendi qui' : 'Scendi qui: $dove',
    1 => dove == null ? 'Scendi alla prossima' : 'Scendi alla prossima: $dove',
    final m => '$scendi fra $m fermate',
  };
  final riga = arrivo == null ? null : 'arrivi alle ${_oraDi(arrivo)}';
  final sopra = 'CON I MEZZI · VERSO ${verso.toUpperCase()}';

  // La prossima fermata, nel tempo: dopo, si dice solo dove scendere.
  DateTime? prossima;
  if (fermate != null &&
      fatte != null &&
      fatte < fermate &&
      partenza != null &&
      arrivo != null) {
    final passo = arrivo.difference(partenza) * (1 / fermate);
    final quando = partenza.add(passo * (fatte + 1));
    if (quando.isAfter(adesso)) prossima = quando;
  }
  VistaInTasca base({
    required String titolo,
    required String? isola,
    int? fermata,
    DateTime? scade,
    VistaInTasca? poi,
  }) => VistaInTasca(
    tipo: TipoInTasca.mezzi,
    viaggioId: viaggioId,
    tappaId: tappaId,
    sopra: sopra,
    titolo: titolo,
    riga: riga,
    mezzo: linea.veicolo.name,
    linea: linea.linea,
    fermate: fermate,
    fermata: fermata,
    isola: isola,
    azioni: const [AzioneInTasca.passi],
    scade: scade,
    poi: poi,
  );

  final dopo = base(
    titolo: scendi,
    isola: arrivo == null ? null : _oraDi(arrivo),
  );
  return base(
    titolo: titolo,
    isola: switch (mancano) {
      null => arrivo == null ? null : _oraDi(arrivo),
      1 => '1 fermata',
      final m => '$m fermate',
    },
    fermata: fatte,
    scade: prossima,
    poi: prossima == null ? null : dopo,
  );
}

/// Quanto della strada da [a] a [b] è già fatto stando in [p], da 0 a 1.
double lungoIlSegmento(Coordinate p, Coordinate a, Coordinate b) {
  final kx = 111320 * cos(p.lat * pi / 180);
  const ky = 110540.0;
  final dx = (b.lon - a.lon) * kx, dy = (b.lat - a.lat) * ky;
  final px = (p.lon - a.lon) * kx, py = (p.lat - a.lat) * ky;
  final lunga = dx * dx + dy * dy;
  if (lunga == 0) return 1;
  return ((px * dx + py * dy) / lunga).clamp(0.0, 1.0);
}

/// `09:05`, come nell'app.
String _ora(Duration d) =>
    '${d.inHours.toString().padLeft(2, '0')}:'
    '${(d.inMinutes % 60).toString().padLeft(2, '0')}';

String _oraDi(DateTime d) => _ora(Duration(hours: d.hour, minutes: d.minute));

/// `25 min`, `1 h 10`.
String _minuti(Duration d) {
  final (ore, minuti) = (d.inHours, d.inMinutes % 60);
  if (ore == 0) return '$minuti min';
  if (minuti == 0) return '$ore h';
  return '$ore h ${minuti.toString().padLeft(2, '0')}';
}
