/// Gli orari delle tappe (CR-03, passo 2; 08, regola 10; tela, 185–186):
/// per le tappe da fare dei prossimi sette giorni con un posto di Google, il
/// telefono chiede a Google gli orari della settimana, al massimo una volta
/// al giorno per tappa, e dice sulla tappa se a quell'ora trova chiuso. Non
/// blocca niente.
///
/// Gli orari di Google non si tengono (ADR-014): restano in memoria, per il
/// giorno, finché l'app è aperta. Sul telefono si tiene solo il verdetto
/// sulla nostra tappa — chiusa, e perché, o no —, con l'ora, la durata e il
/// posto a cui vale: se la tappa cambia, non vale più e si richiede.
library;

import 'dart:convert';

import 'package:drift/drift.dart';

import '../dominio/apertura.dart';
import '../dominio/calendario.dart';
import '../dominio/orari.dart';
import '../dominio/stato_viaggio.dart';
import '../dominio/tappe.dart';
import '../misurazione/misurazione.dart';
import 'database.dart';
import 'lettura.dart';
import 'mappe.dart';

/// Per quanti giorni, da oggi compreso, si guardano gli orari.
const giorniDegliOrari = 7;

/// La firma di una tappa per il verdetto: dove e quando. Se cambia, il
/// verdetto non vale più.
String firmaOrari({
  required String placeId,
  required DateTime data,
  required Duration inizio,
  required Duration durata,
}) => '$placeId|${scriviData(data)}|${inizio.inMinutes}|${durata.inMinutes}';

/// Il verdetto su una tappa: [chiusura] `null` vuol dire aperto, o non si
/// sa.
typedef VerdettoOrari = ({String firma, DateTime il, Chiusura? chiusura});

class OrariDelleTappe {
  OrariDelleTappe(
    this._db, {
    required this.mappe,
    this.misurazione,
    DateTime Function()? orologio,
  }) : _orologio = orologio ?? DateTime.now;

  final DatabaseLocale _db;
  final Mappe mappe;
  final Misurazione? misurazione;
  final DateTime Function() _orologio;

  static const _prefisso = 'orari:';

  /// Gli orari chiesti oggi, per posto: solo in memoria.
  final _chiesti = <String, ({DateTime il, SchedaPosto scheda})>{};

  /// Gli orari del posto [placeId] chiesti oggi, se ci sono: per le
  /// proposte nel dettaglio della tappa, senza richiederli.
  SchedaPosto? orariDi(String placeId) {
    final c = _chiesti[placeId];
    return c != null && c.il == soloData(_orologio()) ? c.scheda : null;
  }

  /// I verdetti sulle tappe, per tappa. Quello di una tappa vale finché la
  /// sua firma ([firmaOrari]) è la stessa.
  Stream<Map<String, VerdettoOrari>> osserva() =>
      (_db.select(
        _db.impostazioni,
      )..where((i) => i.chiave.like('$_prefisso%'))).watch().map(
        (righe) => {
          for (final r in righe)
            r.chiave.substring(_prefisso.length): ?_leggi(r.valore),
        },
      );

  static VerdettoOrari? _leggi(String valore) {
    try {
      final j = jsonDecode(valore) as Map<String, dynamic>;
      final il = leggiData(j['il'] as String?);
      final firma = j['firma'] as String?;
      if (il == null || firma == null) return null;
      return (
        firma: firma,
        il: il,
        chiusura: Chiusura.daCodice(j['chiusura'] as String?),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _scrivi(String tappaId, VerdettoOrari v) => _db
      .into(_db.impostazioni)
      .insertOnConflictUpdate(
        ImpostazioniCompanion.insert(
          chiave: '$_prefisso$tappaId',
          valore: jsonEncode({
            'firma': v.firma,
            'il': scriviData(v.il),
            'chiusura': v.chiusura?.codice,
          }),
        ),
      );

  /// Gli orari di un posto arrivati da un'altra parte (la scheda nel
  /// dettaglio di una tappa): si ricordano per oggi, e si rifanno i
  /// verdetti delle tappe in quel posto, così la giornata dice subito il
  /// vero.
  Future<void> ricorda(SchedaPosto scheda, {required String viaggioId}) async {
    _chiesti[scheda.id] = (il: soloData(_orologio()), scheda: scheda);
    await controlla([viaggioId], chiedi: false);
  }

  /// Le tappe da guardare: da fare, con un posto di Google, nei giorni da
  /// oggi ai prossimi [giorniDegliOrari], dei viaggi definiti o in corso.
  Future<
    List<
      ({
        String viaggioId,
        Tappa tappa,
        DateTime data,
        Duration inizio,
        String firma,
      })
    >
  >
  _daGuardare(Iterable<String> viaggi) async {
    final adesso = _orologio();
    final oggi = soloData(adesso);
    final fine = oggi.add(const Duration(days: giorniDegliOrari - 1));
    final ids = viaggi.toSet();
    if (ids.isEmpty) return const [];
    final aperti = [
      for (final v in await (_db.select(
        _db.viaggi,
      )..where((v) => v.id.isIn(ids))).get())
        if (v.statoA(adesso) case StatoViaggio.definito || StatoViaggio.inCorso)
          v.id,
    ];
    if (aperti.isEmpty) return const [];
    final giorni = await (_db.select(
      _db.giorni,
    )..where((g) => g.viaggioId.isIn(aperti))).get();
    final tappe =
        await (_db.select(_db.tappe)
              ..where((t) => t.viaggioId.isIn(aperti))
              ..orderBy([(t) => OrderingTerm(expression: t.ordine)]))
            .get();
    return [
      for (final g in giorni)
        if (g.finestra.data case final data
            when !data.isBefore(oggi) && !data.isAfter(fine))
          for (final c in tappeDelGiorno(g, tappe))
            if (c.tappa.placeId case final placeId?
                when c.tappa.statoTappa == StatoTappa.daFare)
              (
                viaggioId: g.viaggioId,
                tappa: c.tappa,
                data: data,
                inizio: c.inizio,
                firma: firmaOrari(
                  placeId: placeId,
                  data: data,
                  inizio: c.inizio,
                  durata: c.durata,
                ),
              ),
    ];
  }

  /// Guarda le tappe dei [viaggi] (quando la copia arriva). Una tappa che
  /// ha già il verdetto di oggi, con la stessa firma, non si richiede. Gli
  /// orari si chiedono una volta per posto; senza rete, o al tetto, ci si
  /// ferma e si riproverà. Con [chiedi] falso si usano solo gli orari già
  /// in memoria.
  Future<void> controlla(Iterable<String> viaggi, {bool chiedi = true}) async {
    final oggi = soloData(_orologio());
    // Una lettura sola, non lo stream: si chiude subito anche dove il tempo
    // è finto.
    final verdetti = {
      for (final r in await (_db.select(
        _db.impostazioni,
      )..where((i) => i.chiave.like('$_prefisso%'))).get())
        r.chiave.substring(_prefisso.length): ?_leggi(r.valore),
    };
    final daGuardare = await _daGuardare(viaggi);
    final perViaggio = <String, ({int chiesti, int chiuse})>{};
    var fermo = !chiedi || !mappe.disponibili;
    for (final t in daGuardare) {
      final prima = verdetti[t.tappa.id];
      final placeId = t.tappa.placeId!;
      var scheda = orariDi(placeId);
      if (scheda == null) {
        if (prima != null && prima.il == oggi && prima.firma == t.firma) {
          continue;
        }
        if (fermo) continue;
        try {
          scheda = await mappe.orari(placeId, viaggioId: t.viaggioId);
          _chiesti[placeId] = (il: oggi, scheda: scheda);
        } catch (_) {
          // Senza rete, o al tetto: le altre aspettano il prossimo giro.
          fermo = true;
          continue;
        }
        final n = perViaggio[t.viaggioId] ?? (chiesti: 0, chiuse: 0);
        perViaggio[t.viaggioId] = (chiesti: n.chiesti + 1, chiuse: n.chiuse);
      }
      final chiusura = chiusuraDellaTappa(
        orari: scheda.orari,
        data: t.data,
        inizio: t.inizio,
        durata: t.tappa.durata,
        chiusoPerSempre: scheda.chiusoPerSempre,
        chiusoPerOra: scheda.chiusoPerOra,
      );
      if (prima?.firma == t.firma &&
          prima?.il == oggi &&
          prima?.chiusura == chiusura) {
        continue;
      }
      await _scrivi(t.tappa.id, (firma: t.firma, il: oggi, chiusura: chiusura));
      if (chiusura != null) {
        final n = perViaggio[t.viaggioId] ?? (chiesti: 0, chiuse: 0);
        perViaggio[t.viaggioId] = (chiesti: n.chiesti, chiuse: n.chiuse + 1);
      }
    }
    // I verdetti vecchi di una settimana non servono più.
    final vecchi = [
      for (final MapEntry(:key, :value) in verdetti.entries)
        if (oggi.difference(value.il).inDays >= giorniDegliOrari) key,
    ];
    if (vecchi.isNotEmpty) {
      await (_db.delete(_db.impostazioni)..where(
            (i) => i.chiave.isIn([for (final id in vecchi) '$_prefisso$id']),
          ))
          .go();
    }
    // Si conta solo quando si è chiesto a Google: quanti posti, e quante
    // tappe trovano chiuso.
    for (final MapEntry(key: viaggioId, value: n) in perViaggio.entries) {
      if (n.chiesti == 0) continue;
      await misurazione?.registra(Eventi.orariControllati, {
        'viaggio_id': viaggioId,
        'posti': n.chiesti,
        'chiuse': n.chiuse,
      });
    }
  }
}

/// Se la tappa [tappa], al suo posto [collocata] del giorno [data], trova
/// chiuso secondo il verdetto di oggi o dei giorni scorsi; `null` se è
/// aperto, se non si sa, o se il verdetto non vale più perché la tappa è
/// cambiata. Solo le tappe da fare.
Chiusura? chiusuraDi(
  Tappa tappa,
  Map<String, VerdettoOrari> verdetti, {
  required DateTime data,
  required Collocata<Tappa> collocata,
}) {
  final placeId = tappa.placeId;
  if (placeId == null || tappa.statoTappa != StatoTappa.daFare) return null;
  final v = verdetti[tappa.id];
  if (v == null) return null;
  final firma = firmaOrari(
    placeId: placeId,
    data: data,
    inizio: collocata.inizio,
    durata: collocata.durata,
  );
  return v.firma == firma ? v.chiusura : null;
}
