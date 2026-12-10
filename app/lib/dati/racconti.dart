/// «Raccontamelo» (CR-01; 09, regola 18; ADR-016): i luoghi vicini e le loro
/// schede, dalla funzione `racconti` del server, che parla con Wikipedia e
/// con il modello. Nessuna schermata parla con loro (CLAUDE.md, regola 5).
///
/// Una scheda aperta resta sul telefono, nelle impostazioni: si rilegge
/// anche senza rete. È nostra (scritta da un modello da Wikipedia, CC BY-SA),
/// non contenuto di Google.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../dominio/mappa.dart';
import '../dominio/mezzi_pubblici.dart' show arrotondataACento;
import '../dominio/racconti.dart';
import 'database.dart';
import 'errori.dart';

export '../dominio/racconti.dart' show LuogoDaRaccontare;

/// La scheda di un luogo (tela, 188).
class Racconto {
  const Racconto({
    required this.chiave,
    required this.titolo,
    required this.storia,
    required this.curiosita,
    this.guardare,
    required this.fonte,
    required this.scrittoIl,
  });

  final String chiave;

  /// Il titolo della voce di Wikipedia.
  final String titolo;
  final String storia;

  /// Tre curiosità, di solito.
  final List<String> curiosita;

  /// Cosa guardare stando lì; `null` se la voce non lo dice.
  final String? guardare;

  /// L'indirizzo della voce: la fonte.
  final String fonte;
  final DateTime scrittoIl;

  /// Tutto il testo, per «Ascolta».
  String get daLeggere => [
    titolo,
    storia,
    if (curiosita.isNotEmpty) 'Tre curiosità.',
    ...curiosita,
    if (guardare case final g?) 'Cosa guardare. $g',
  ].join('\n\n');

  Map<String, Object?> toJson() => {
    'chiave': chiave,
    'titolo': titolo,
    'storia': storia,
    'curiosita': curiosita,
    'guardare': guardare,
    'fonte': fonte,
    'scritto_il': scrittoIl.toUtc().toIso8601String(),
  };

  /// Dalla riga del server o dalla copia sul telefono; `null` se non torna.
  static Racconto? daJson(Object? json) {
    if (json is! Map) return null;
    final chiave = json['chiave'];
    final titolo = json['titolo'];
    final storia = json['storia'];
    final fonte = json['fonte'];
    final il = DateTime.tryParse('${json['scritto_il']}');
    if (chiave is! String || titolo is! String || storia is! String) {
      return null;
    }
    if (fonte is! String || il == null) return null;
    final curiosita = json['curiosita'];
    final guardare = json['guardare'];
    return Racconto(
      chiave: chiave,
      titolo: titolo,
      storia: storia,
      curiosita: [
        if (curiosita is List)
          for (final c in curiosita)
            if (c is String && c.trim().isNotEmpty) c.trim(),
      ],
      guardare: guardare is String && guardare.trim().isNotEmpty
          ? guardare.trim()
          : null,
      fonte: fonte,
      scrittoIl: il,
    );
  }
}

/// Perché si segnala una scheda (tela, 190).
enum MotivoSegnalazione {
  fattoSbagliato('fatto_sbagliato', 'Un fatto è sbagliato'),
  altroPosto('altro_posto', 'Non parla di questo posto'),
  altro('altro', 'Altro');

  const MotivoSegnalazione(this.codice, this.nome);

  final String codice;
  final String nome;
}

/// I racconti dei luoghi.
abstract interface class Racconti {
  /// Se il servizio c'è: senza, «Raccontamelo» non compare.
  bool get disponibili;

  /// Le voci di Wikipedia intorno a [intorno], che va al server arrotondato
  /// a circa 100 metri: il filtro dei 150 metri lo fa chi chiama
  /// (dominio/racconti.dart).
  Future<List<LuogoDaRaccontare>> vicini(Coordinate intorno);

  /// La scheda della voce [chiave]: quella già scritta, o una scritta ora
  /// ([nuova]). Una nuova si conta sul tetto della persona.
  Future<({Racconto racconto, bool nuova})> scheda(String chiave);

  /// «Segnala un errore» sulla scheda [chiave].
  Future<void> segnala(String chiave, MotivoSegnalazione motivo);
}

const _senzaRete = ErroreTrolley(
  'Senza rete la scheda non si scrive: riprova quando torna.',
  serveLaRete: true,
);
const _nonRisponde = ErroreTrolley(
  'Il racconto non arriva, adesso. Riprova fra poco.',
);
const _tetto = ErroreTrolley(
  'Per oggi le schede nuove sono finite: domani se ne scrivono altre. '
  'Quelle già scritte si aprono lo stesso.',
  codice: codiceTettoRacconti,
);

/// Il codice dell'errore al tetto delle schede nuove.
const codiceTettoRacconti = 'tetto_racconti';
const _nienteDaDire = ErroreTrolley(
  'Su questo posto Wikipedia non dice abbastanza per una scheda.',
);

class RaccontiAssenti implements Racconti {
  const RaccontiAssenti();

  @override
  bool get disponibili => false;

  @override
  Future<List<LuogoDaRaccontare>> vicini(Coordinate intorno) async => const [];

  @override
  Future<({Racconto racconto, bool nuova})> scheda(String chiave) =>
      Future.error(_nonRisponde);

  @override
  Future<void> segnala(String chiave, MotivoSegnalazione motivo) =>
      Future.error(_nonRisponde);
}

/// La funzione `racconti` del server.
class RaccontiDalServer implements Racconti {
  RaccontiDalServer({
    required this.indirizzo,
    required this.chiavePubblica,
    required this.accesso,
    http.Client? client,
  }) : _client = client ?? http.Client();

  /// `https://<progetto>.supabase.co/functions/v1/racconti`.
  final String indirizzo;
  final String chiavePubblica;
  final String? Function() accesso;
  final http.Client _client;

  @override
  bool get disponibili => indirizzo.isNotEmpty;

  Future<Map<String, dynamic>> _chiedi(
    String cosa,
    Map<String, Object> parametri, {
    Duration attesa = const Duration(seconds: 10),
  }) async {
    final http.Response risposta;
    try {
      risposta = await _client
          .post(
            Uri.parse('$indirizzo/$cosa'),
            headers: {
              'apikey': chiavePubblica,
              if (accesso() case final gettone?)
                'authorization': 'Bearer $gettone',
              'content-type': 'application/json',
            },
            body: jsonEncode({'parametri': parametri}),
          )
          .timeout(attesa);
    } on SocketException {
      throw _senzaRete;
    } on TimeoutException {
      throw _senzaRete;
    } on http.ClientException {
      throw _senzaRete;
    }
    if (risposta.statusCode == 429) throw _tetto;
    if (risposta.statusCode == 404) throw _nienteDaDire;
    if (risposta.statusCode != 200) throw _nonRisponde;
    final corpo = jsonDecode(utf8.decode(risposta.bodyBytes));
    if (corpo is! Map<String, dynamic>) throw _nonRisponde;
    return corpo;
  }

  @override
  Future<List<LuogoDaRaccontare>> vicini(Coordinate intorno) async {
    final qui = arrotondataACento(intorno);
    final json = await _chiedi('vicini', {'lat': qui.lat, 'lon': qui.lon});
    return luoghiDalServer(json);
  }

  @override
  Future<({Racconto racconto, bool nuova})> scheda(String chiave) async {
    // Scriverla prende qualche secondo.
    final json = await _chiedi('scheda', {
      'chiave': chiave,
    }, attesa: const Duration(seconds: 45));
    final racconto = Racconto.daJson(json['scheda']);
    if (racconto == null) throw _nonRisponde;
    return (racconto: racconto, nuova: json['nuova'] == true);
  }

  @override
  Future<void> segnala(String chiave, MotivoSegnalazione motivo) async {
    await _chiedi('segnala', {'chiave': chiave, 'motivo': motivo.codice});
  }
}

/// Le voci dalla risposta del server (`voci`).
List<LuogoDaRaccontare> luoghiDalServer(Map<String, dynamic> json) => [
  for (final v in (json['voci'] as List? ?? const []).whereType<Map>())
    if ((
          v['chiave'],
          v['titolo'],
          coordinate(
            (v['lat'] as num?)?.toDouble(),
            (v['lon'] as num?)?.toDouble(),
          ),
        )
        case (final String chiave, final String titolo, final posto?))
      LuogoDaRaccontare(chiave: chiave, titolo: titolo, posto: posto),
];

/// Le schede aperte, tenute sul telefono per rileggerle senza rete.
class RaccontiSulTelefono {
  RaccontiSulTelefono(this._db);

  final DatabaseLocale _db;

  static const _prefisso = 'racconto:';

  Future<Racconto?> letto(String chiave) async {
    final riga = await (_db.select(
      _db.impostazioni,
    )..where((i) => i.chiave.equals('$_prefisso$chiave'))).getSingleOrNull();
    if (riga == null) return null;
    try {
      return Racconto.daJson(jsonDecode(riga.valore));
    } catch (_) {
      return null;
    }
  }

  static const _dellaTappa = 'racconto_tappa:';

  /// Il luogo trovato per una tappa, se è ancora nel suo [posto]: così
  /// «Raccontamelo» c'è anche senza rete, per una scheda già aperta.
  Future<LuogoDaRaccontare?> luogoDellaTappa(
    String tappaId,
    Coordinate posto,
  ) async {
    final riga = await (_db.select(
      _db.impostazioni,
    )..where((i) => i.chiave.equals('$_dellaTappa$tappaId'))).getSingleOrNull();
    if (riga == null) return null;
    try {
      final j = jsonDecode(riga.valore) as Map<String, dynamic>;
      if (j['tappa_lat'] != posto.lat || j['tappa_lon'] != posto.lon) {
        return null;
      }
      final luogo = coordinate(
        (j['lat'] as num?)?.toDouble(),
        (j['lon'] as num?)?.toDouble(),
      );
      final chiave = j['chiave'];
      final titolo = j['titolo'];
      if (luogo == null || chiave is! String || titolo is! String) return null;
      return LuogoDaRaccontare(chiave: chiave, titolo: titolo, posto: luogo);
    } catch (_) {
      return null;
    }
  }

  Future<void> ricordaLuogo(
    String tappaId,
    Coordinate posto,
    LuogoDaRaccontare luogo,
  ) => _db
      .into(_db.impostazioni)
      .insertOnConflictUpdate(
        ImpostazioniCompanion.insert(
          chiave: '$_dellaTappa$tappaId',
          valore: jsonEncode({
            'tappa_lat': posto.lat,
            'tappa_lon': posto.lon,
            'chiave': luogo.chiave,
            'titolo': luogo.titolo,
            'lat': luogo.posto.lat,
            'lon': luogo.posto.lon,
          }),
        ),
      );

  Future<void> ricorda(Racconto racconto) => _db
      .into(_db.impostazioni)
      .insertOnConflictUpdate(
        ImpostazioniCompanion.insert(
          chiave: '$_prefisso${racconto.chiave}',
          valore: jsonEncode(racconto.toJson()),
        ),
      );
}
