/// Quello che serve a più test: una rete comandabile, un server finto in
/// memoria, e il modo di montare una schermata con i suoi servizi.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:adaptive_platform_ui/adaptive_platform_ui.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthClientOptions, SupabaseClient;
import 'package:trolley/dati/voce.dart';
import 'package:trolley/dati/foto.dart';
import 'package:trolley/dati/in_tasca.dart';
import 'package:trolley/dominio/in_tasca.dart';
import 'package:trolley/dominio/racconto_viaggio.dart';
import 'package:trolley/dati/racconti.dart';
import 'package:trolley/aspetto/tema.dart';
import 'package:trolley/configurazione.dart';
import 'package:trolley/dati/acquisizione.dart';
import 'package:trolley/dati/archivio.dart';
import 'package:trolley/dati/confini.dart';
import 'package:trolley/dati/database.dart';
import 'package:trolley/dati/destinazioni.dart';
import 'package:trolley/dati/documenti.dart';
import 'package:trolley/dati/errori.dart';
import 'package:trolley/dati/guida.dart';
import 'package:trolley/dati/file_del_telefono.dart';
import 'package:trolley/dati/mappe.dart';
import 'package:trolley/dati/mappe_del_telefono.dart';
import 'package:trolley/dati/notifiche.dart';
import 'package:trolley/dati/pagine.dart';
import 'package:trolley/dati/parte_pubblica.dart';
import 'package:trolley/dati/posizione.dart';
import 'package:trolley/dati/promemoria.dart';
import 'package:trolley/dati/rete.dart';
import 'package:trolley/dati/telefono.dart';
import 'package:trolley/dominio/mappa.dart';
import 'package:trolley/dominio/mezzi_pubblici.dart';
import 'package:trolley/dominio/notifiche.dart';
import 'package:trolley/dominio/tragitti.dart';
import 'package:trolley/dominio/vicini.dart';
import 'package:trolley/invito/ingresso_da_invito.dart';
import 'package:trolley/misurazione/misurazione.dart';
import 'package:trolley/servizi.dart';

/// Una rete che si accende e si spegne dal test.
class ReteFinta implements Rete {
  ReteFinta({this._disponibile = true});

  bool _disponibile;
  final _cambi = StreamController<bool>.broadcast();

  @override
  bool get disponibile => _disponibile;

  set disponibile(bool valore) {
    if (valore == _disponibile) return;
    _disponibile = valore;
    _cambi.add(valore);
  }

  @override
  late final Stream<bool> cambi = _cambi.stream;

  @override
  void registraEsito({required bool raggiunto}) => disponibile = raggiunto;

  Future<void> chiudi() => _cambi.close();
}

/// Un ingresso da invito che si comanda dal test, al posto dei link veri.
class IngressoFinto implements IngressoDaInvito {
  final controllo = StreamController<String>.broadcast();

  @override
  Stream<String> get codici => controllo.stream;
}

const idDiProva = '11111111-1111-4111-8111-111111111111';
const _json = {'content-type': 'application/json; charset=utf-8'};
const _istante = '2026-09-30T20:45:18.123456+00:00';

/// Una riga di `viaggio` come la restituisce il server.
Map<String, Object?> rigaViaggio(
  String id, {
  String stato = 'idea',
  int versione = 1,
  String? citta = 'Porto',
  String? paese = 'PT',
  String? periodo,
  String? inizio,
  String? fine,
  String? arrivo,
  String? partenza,
  String creatoIl = _istante,
  bool importato = false,
  int? giorni,
}) => {
  'id': id,
  'stato': stato,
  'destinazione_citta': citta,
  'destinazione_paese': paese,
  'periodo_approssimativo': periodo,
  'data_inizio': inizio,
  'data_fine': fine,
  'ora_arrivo': arrivo ?? (inizio == null ? null : '10:00:00'),
  'ora_partenza': partenza ?? (inizio == null ? null : '18:00:00'),
  'creatore_id': idDiProva,
  'importato': importato,
  'giorni_ricordati': giorni,
  'verificato': false,
  'verifica_per_deroga': false,
  'creato_da': idDiProva,
  'creato_il': creatoIl,
  'modificato_il': creatoIl,
  'modificato_da': idDiProva,
  'eliminato_il': null,
  'versione': versione,
};

Map<String, Object?> rigaGiorno(
  String viaggio,
  String data,
  String inizio,
  String fine, {
  String? id,
}) => {
  'id': id ?? 'g-$viaggio-$data',
  'viaggio_id': viaggio,
  'data': data,
  'finestra_inizio': inizio,
  'finestra_fine': fine,
  'creato_da': idDiProva,
  'creato_il': _istante,
  'modificato_il': _istante,
  'eliminato_il': null,
  'versione': 1,
};

/// Una riga di `tappa` come la restituisce il server.
Map<String, Object?> rigaDiTappa(
  String id, {
  required String viaggio,
  required String giorno,
  int ordine = 1,
  String titolo = 'Livraria Lello',
  String? tipo = 'visita',
  int durata = 90,
  String? ora,
  String stato = 'da_fare',
  String creatoDa = idDiProva,
  int versione = 1,
  String? luogo,
  double? lat,
  double? lon,
  String? placeId,
  String? coordinateIl,
  String? mezzo,
}) => {
  'id': id,
  'viaggio_id': viaggio,
  'giorno_id': giorno,
  'ordine': ordine,
  'titolo': titolo,
  'luogo_nome': luogo,
  'lat': lat,
  'lon': lon,
  if (placeId != null) ...{
    'place_id': placeId,
    // Di oggi: le coordinate di Google scadono dopo 30 giorni.
    'coordinate_il': lat == null
        ? null
        : coordinateIl ?? DateTime.now().toUtc().toIso8601String(),
  },
  'mezzo': ?mezzo,
  'durata_stimata_min': durata,
  'ora_inizio': ora,
  'stato': stato,
  'marcata_il': null,
  'marcata_durante_il_viaggio': false,
  'eccedente': false,
  'tipo': tipo,
  'creato_da': creatoDa,
  'creato_il': _istante,
  'modificato_il': _istante,
  'modificato_da': creatoDa,
  'eliminato_il': null,
  'versione': versione,
};

/// Una riga di `spesa` come la restituisce il server.
Map<String, Object?> rigaDiSpesa(
  String id, {
  required String viaggio,
  String importo = '12.40',
  String valuta = 'EUR',
  required String data,
  String? descrizione = 'Pranzo',
  String pagante = idDiProva,
  String creatoDa = idDiProva,
  String creatoIl = _istante,
  int versione = 1,
}) => {
  'id': id,
  'viaggio_id': viaggio,
  'importo': num.parse(importo),
  'valuta': valuta,
  'tasso_usato': null,
  'tasso_al': null,
  'pagante_id': pagante,
  'data': data,
  'descrizione': descrizione,
  'rimborso': false,
  'creato_da': creatoDa,
  'creato_il': creatoIl,
  'modificato_il': creatoIl,
  'modificato_da': creatoDa,
  'eliminato_il': null,
  'versione': versione,
};

/// Una riga di `spesa_quota` come la restituisce il server.
Map<String, Object?> rigaDiQuota(
  String spesa, {
  required String viaggio,
  required String utente,
  required String quota,
}) => {
  'id': 'q-$spesa-$utente',
  'viaggio_id': viaggio,
  'spesa_id': spesa,
  'utente_id': utente,
  'quota': num.parse(quota),
  'creato_da': idDiProva,
  'creato_il': _istante,
  'modificato_il': _istante,
  'eliminato_il': null,
  'versione': 1,
};

/// Una riga di `voce_lista` come la restituisce il server.
Map<String, Object?> rigaDiVoce(
  String id, {
  required String viaggio,
  String testo = 'Passaporto',
  int quantita = 1,
  String tipo = 'personale',
  String proprietario = idDiProva,
  String? assegnatoA,
  String? lasciataDa,
  bool spuntata = false,
  String creatoDa = idDiProva,
  String creatoIl = _istante,
  int versione = 1,
}) => {
  'id': id,
  'viaggio_id': viaggio,
  'testo': testo,
  'quantita': quantita,
  'tipo': tipo,
  'proprietario_id': proprietario,
  'assegnato_a': assegnatoA,
  'lasciata_da': lasciataDa,
  'spuntata': spuntata,
  'creato_da': creatoDa,
  'creato_il': creatoIl,
  'modificato_il': creatoIl,
  'modificato_da': creatoDa,
  'eliminato_il': null,
  'versione': versione,
};

/// Una riga di `nota` come la restituisce il server.
Map<String, Object?> rigaDiNota(
  String id, {
  required String viaggio,
  String testo = 'GIORNO 1\n10:30 | Livraria Lello | visita | 60',
  String origine = 'incollata',
  String creatoDa = idDiProva,
  String creatoIl = _istante,
  int versione = 1,
}) => {
  'id': id,
  'viaggio_id': viaggio,
  'testo': testo,
  'origine': origine,
  'creato_da': creatoDa,
  'creato_il': creatoIl,
  'modificato_il': creatoIl,
  'modificato_da': creatoDa,
  'eliminato_il': null,
  'versione': versione,
};

/// Una riga di `tasso_cambio`: quanto vale un euro in [valuta].
Map<String, Object?> rigaTasso(String valuta, num perEuro, String del) => {
  'valuta': valuta,
  'per_euro': perEuro,
  'del': del,
};

/// Una riga di `partecipazione`: senza altro, chi è entrato ha creato il
/// viaggio.
Map<String, Object?> rigaPartecipazione(
  String viaggio, {
  String utente = idDiProva,
  String ruolo = 'creatore',
  String stato = 'attivo',
}) => {
  'id': utente == idDiProva ? 'p-$viaggio' : 'p-$viaggio-$utente',
  'sul_posto_il': null,
  'verificato': null,
  'viaggio_id': viaggio,
  'utente_id': utente,
  'ruolo': ruolo,
  'stato': stato,
  'creato_da': utente,
  'creato_il': _istante,
  'modificato_il': _istante,
  'eliminato_il': null,
  'versione': 1,
};

/// Il server in memoria: le tabelle del viaggio e le funzioni che l'app
/// chiama, con il controllo di versione. Le regole di accesso non ci sono:
/// quelle si provano in supabase/tests, sul server vero.
class ServerFinto {
  ServerFinto([this.rete]);

  /// Se c'è, e dice che la rete manca, il server non risponde: come quando
  /// il telefono è offline.
  final ReteFinta? rete;

  /// Gli eventi di misurazione arrivati dal telefono.
  final eventiArrivati = <Map<String, Object?>>[];
  final viaggi = <Map<String, Object?>>[];
  final giorni = <Map<String, Object?>>[];
  final partecipazioni = <Map<String, Object?>>[];
  final tappe = <Map<String, Object?>>[];
  final spese = <Map<String, Object?>>[];

  /// Le righe di `spesa_quota`: `id`, `viaggio_id`, `spesa_id`, `utente_id`,
  /// `quota`, `eliminato_il`, `versione`.
  final quote = <Map<String, Object?>>[];
  final voci = <Map<String, Object?>>[];
  final note = <Map<String, Object?>>[];
  final tassi = <Map<String, Object?>>[];

  /// I traguardi presi, come li restituisce il server: solo i propri.
  final traguardi = <Map<String, Object?>>[];

  /// I link d'invito: `token`, `viaggio_id`, `creato_da`, `creato_il`,
  /// `eliminato_il`.
  final inviti = <Map<String, Object?>>[];

  /// La configurazione, come la scrive chi gestisce il progetto.
  final configurazione = <Map<String, Object?>>[
    {
      'chiave': 'modelli_suggeriti',
      'valore': [
        'Claude Sonnet 5 o superiore',
        'il modello di punta di ChatGPT',
      ],
    },
  ];

  /// Il proprio profilo intero, come lo dà mio_profilo; `null` se non c'è.
  Map<String, Object?>? profilo;

  /// Gli altri: degli altri il server manda solo il nome.
  final utenti = <Map<String, Object?>>[];

  /// Se l'account è stato chiuso, con quale scelta sulla misurazione.
  bool? chiusoConMisurazione;

  /// La propria parte pubblica, come la dà la_mia_parte_pubblica (5.1).
  /// Si parte chiusa: nel profilo non c'è niente.
  Map<String, Object?> partePubblica = {
    'visibile': false,
    'accoglie': false,
    'maggiorenne': true,
    'telefono': null,
    'attivo': false,
    'sospeso_il': null,
    'sospensione_motivo': null,
    'condizioni': null,
  };

  /// La parte pubblica aperta, con o senza il numero già verificato.
  void apriPartePubblica({String? telefono}) => partePubblica
    ..['visibile'] = true
    ..['accoglie'] = true
    ..['telefono'] = telefono;

  /// Chi si è bloccato: `utente_id`, `nome`, `dal`.
  final bloccate = <Map<String, Object?>>[];

  /// Le segnalazioni mandate, come le riceve segnala.
  final segnalate = <Map<String, Object?>>[];

  /// Le proprie segnalazioni, come le restituisce le_mie_segnalazioni.
  final mieSegnalazioni = <Map<String, Object?>>[];

  /// La 5.3: i propri gusti, come li salva scegli_gusti.
  List<String> gusti = [];

  /// I propri viaggi che possono stare sul profilo, come tutti_i_viaggi di
  /// il_mio_profilo_pubblico: con `viaggio_id` e `sul_profilo`.
  final viaggiSulProfilo = <Map<String, Object?>>[];

  /// I profili degli altri che si vedono, come li manda profilo_pubblico.
  final profiliPubblici = <Map<String, Object?>>[];

  /// La 5.4: a che punto si è con ciascuno, per id: `stato` (`richiesto`,
  /// `accettato`, `rifiutato`), `da_me`, `messaggio`, `chiesto_il`,
  /// `risposto_il`.
  final collegamenti = <String, Map<String, Object?>>{};

  /// I messaggi come li vede chi usa il telefono: `id`, `con`, `mio`,
  /// `testo`, `scritto_il`, `tolto`, `letto`. Togliere una conversazione li
  /// toglie da qui: dall'altra parte non si guarda.
  final messaggi = <Map<String, Object?>>[];

  /// Chi ha chiuso l'account: nelle conversazioni non ha più un nome.
  final accountChiusi = <String>{};

  /// La 5.5: la propria presenza in città, come la dà chi_ce_in_citta, e i
  /// profili di chi altro l'ha accesa nella stessa città.
  Map<String, Object?>? presenza;
  final inCitta = <Map<String, Object?>>[];

  static const _listaGusti = [
    'arte',
    'cibo',
    'storia',
    'natura',
    'panorami',
    'shopping',
    'vita_notturna',
  ];
  final richieste = <http.Request>[];

  /// Percorsi con una risposta data dal test, che vince sulle altre.
  final percorsi = <String, Future<http.Response> Function(http.Request)>{};

  late final supabase = SupabaseClient(
    'http://localhost',
    'chiave-finta',
    httpClient: MockClient(_rispondi),
    authOptions: const AuthClientOptions(autoRefreshToken: false),
    postgrestOptions: opzioniDelServer,
  );

  List<http.Request> chiamate(String metodo, String percorso) => [
    for (final r in richieste)
      if (r.method == metodo && r.url.path == percorso) r,
  ];

  Future<http.Response> _rispondi(http.Request r) async {
    richieste.add(r);
    if (rete?.disponibile == false) {
      throw const SocketException('nessuna rete');
    }
    final chiave = '${r.method} ${r.url.path}';
    final data = await (percorsi[chiave]?.call(r) ?? _comeIlVero(r, chiave));
    // Il client di postgrest rilegge la richiesta dalla risposta.
    return http.Response(
      data.body,
      data.statusCode,
      headers: data.headers,
      request: r,
    );
  }

  Future<http.Response> _comeIlVero(http.Request r, String chiave) async {
    switch (chiave) {
      case 'GET /rest/v1/viaggio':
        // Chi è uscito o è stato tolto non legge più il viaggio.
        return risposta(
          _filtra([
            for (final v in viaggi)
              if (!partecipazioni.any(
                (p) =>
                    p['viaggio_id'] == v['id'] &&
                    p['utente_id'] == idDiProva &&
                    p['stato'] != 'attivo',
              ))
                v,
          ], r.url.queryParameters),
        );
      case 'GET /rest/v1/partecipazione':
        return risposta(_filtra(partecipazioni, r.url.queryParameters));
      case 'GET /rest/v1/invito':
        return risposta(_filtra(inviti, r.url.queryParameters));
      case 'PATCH /rest/v1/invito':
        final valori = _corpo(r);
        for (final i in _filtra(inviti, r.url.queryParameters)) {
          i.addAll(valori);
        }
        return http.Response('', 204);
      case 'POST /rest/v1/rpc/accetta_invito':
        final invito = inviti
            .where(
              (i) =>
                  i['token'] == _corpo(r)['p_token'] &&
                  i['eliminato_il'] == null,
            )
            .firstOrNull;
        if (invito == null) return _errore('TR404', 'invito non valido');
        final viaggio = invito['viaggio_id']! as String;
        final mia = _partecipazione(viaggio, idDiProva);
        // La partecipazione ricorda il link con cui si entra (CR-12).
        if (mia == null) {
          partecipazioni.add(
            rigaPartecipazione(viaggio, ruolo: 'partecipante')
              ..['invito_id'] = invito['id'],
          );
        } else if (mia['stato'] == 'rimosso') {
          return _errore('TR403', 'rimosso dal viaggio');
        } else {
          mia
            ..['stato'] = 'attivo'
            ..['invito_id'] = invito['id'];
        }
        return risposta(viaggio);
      case 'GET /rest/v1/traguardo':
        return risposta(traguardi);
      case 'POST /rest/v1/rpc/chiudi_viaggio':
        final id = _corpo(r)['p_viaggio'] as String;
        final mia = _partecipazione(id, idDiProva);
        final v = _viaggio(id);
        if (mia == null || mia['stato'] != 'attivo' || v == null) {
          return _errore('TR404', 'non partecipi');
        }
        if (v['stato'] == 'chiuso') return risposta(v);
        final oggi = DateTime.now().toUtc();
        final giorno = DateTime.utc(oggi.year, oggi.month, oggi.day);
        final inizio = DateTime.parse('${v['data_inizio']}');
        final fine = DateTime.parse('${v['data_fine']}');
        if (inizio.isAfter(giorno.add(const Duration(days: 1)))) {
          return _errore('TR422', 'il viaggio non è cominciato');
        }
        if (giorno.isBefore(fine) && mia['ruolo'] != 'creatore') {
          return _errore('TR403', 'solo chi è responsabile');
        }
        v
          ..['stato'] = 'chiuso'
          ..['versione'] = (v['versione']! as int) + 1;
        return risposta(v);
      case 'POST /rest/v1/rpc/segna_verifica':
        final id = _corpo(r)['p_viaggio'] as String;
        final mia = _partecipazione(id, idDiProva);
        final v = _viaggio(id);
        if (mia == null || mia['stato'] != 'attivo' || v == null) {
          return _errore('TR404', 'non partecipi');
        }
        if (v['stato'] != 'chiuso') return _errore('TR422', 'non è chiuso');
        if (mia['verificato'] != null) return risposta(mia);
        final verificato = _corpo(r)['p_verificato'] as bool;
        if (verificato &&
            (v['importato'] == true ||
                (mia['sul_posto_il'] == null &&
                    v['verifica_per_deroga'] != true))) {
          return _errore('TR403', 'non sul posto');
        }
        mia['verificato'] = verificato;
        if (verificato) v['verificato'] = true;
        return risposta(mia);
      case 'POST /rest/v1/rpc/prendi_traguardi':
        final id = _corpo(r)['p_viaggio'] as String;
        final mia = _partecipazione(id, idDiProva);
        if (mia == null || mia['verificato'] != true) {
          return _errore('TR403', 'non verificato');
        }
        for (final tipo in (_corpo(r)['p_tipi'] as List).cast<String>()) {
          if (traguardi.any((t) => t['tipo'] == tipo)) continue;
          traguardi.add({
            'id': 'tr-$tipo',
            'tipo': tipo,
            'viaggio_id': id,
            'preso_il': DateTime.now().toUtc().toIso8601String(),
          });
        }
        return risposta(traguardi);
      case 'POST /rest/v1/rpc/segna_sul_posto':
        final id = _corpo(r)['p_viaggio'];
        final mia = _partecipazione(id, idDiProva);
        if (mia == null || mia['stato'] != 'attivo') {
          return _errore('TR404', 'non partecipi');
        }
        final v = _viaggio(id as String);
        final oggi = DateTime.now().toUtc();
        final giorno = DateTime.utc(oggi.year, oggi.month, oggi.day);
        final inizio = DateTime.tryParse('${v?['data_inizio']}');
        final fine = DateTime.tryParse('${v?['data_fine']}');
        if (v == null ||
            v['importato'] == true ||
            inizio == null ||
            fine == null ||
            giorno.isBefore(inizio.subtract(const Duration(days: 1))) ||
            giorno.isAfter(fine.add(const Duration(days: 1)))) {
          return _errore('TR422', 'il viaggio non è in corso');
        }
        mia['sul_posto_il'] ??= oggi.toIso8601String();
        mia['versione'] = (mia['versione']! as int) + 1;
        return risposta(mia);
      case 'POST /rest/v1/rpc/esci_dal_viaggio':
        final mia = _partecipazione(_corpo(r)['p_viaggio'], idDiProva);
        if (mia == null || mia['stato'] != 'attivo') {
          return _errore('TR404', 'non partecipi');
        }
        if (mia['ruolo'] == 'creatore') {
          return _errore('TR412', 'prima passa il ruolo');
        }
        mia['stato'] = 'uscito';
        _liberaVoci(_corpo(r)['p_viaggio'], idDiProva);
        return http.Response('', 204);
      case 'POST /rest/v1/rpc/elimina_viaggio':
        final viaggio = _corpo(r)['p_viaggio'] as String;
        final mia = _partecipazione(viaggio, idDiProva);
        if (mia == null || mia['stato'] != 'attivo') {
          return _errore('TR404', 'non partecipi');
        }
        final altri = partecipazioni.where(
          (p) =>
              p['viaggio_id'] == viaggio &&
              p['utente_id'] != idDiProva &&
              p['stato'] == 'attivo',
        );
        if (altri.isNotEmpty) return _errore('TR413', 'non sei da solo');
        bool delViaggio(Map<String, Object?> riga) =>
            riga['viaggio_id'] == viaggio;
        viaggi.removeWhere((v) => v['id'] == viaggio);
        for (final elenco in [
          giorni,
          partecipazioni,
          tappe,
          spese,
          quote,
          voci,
          note,
          traguardi,
          inviti,
        ]) {
          elenco.removeWhere(delViaggio);
        }
        return http.Response('', 204);
      case 'POST /rest/v1/rpc/rimuovi_partecipante':
      case 'POST /rest/v1/rpc/passa_il_ruolo':
        final c = _corpo(r);
        final viaggio = c['p_viaggio'] as String;
        final mia = _partecipazione(viaggio, idDiProva);
        if (mia == null ||
            mia['ruolo'] != 'creatore' ||
            mia['stato'] != 'attivo') {
          return _errore('TR403', 'non responsabile');
        }
        final altra = _partecipazione(viaggio, c['p_utente'] ?? c['p_a']);
        if (altra == null ||
            altra['ruolo'] != 'partecipante' ||
            altra['stato'] != 'attivo') {
          return _errore('TR404', 'non partecipa');
        }
        if (chiave.endsWith('rimuovi_partecipante')) {
          altra['stato'] = 'rimosso';
          // Si ritirano il suo link e quelli che ha creato (CR-12); se non si
          // sa con quale è entrato, tutti.
          final suo = altra['invito_id'];
          for (final i in inviti) {
            if (i['viaggio_id'] == viaggio &&
                (suo == null ||
                    i['id'] == suo ||
                    i['creato_da'] == altra['utente_id'])) {
              i['eliminato_il'] ??= _istante;
            }
          }
          return risposta({
            ..._righe(viaggio),
            'voci': _liberaVoci(viaggio, altra['utente_id']),
          });
        } else {
          mia['ruolo'] = 'partecipante';
          altra['ruolo'] = 'creatore';
          _viaggio(viaggio)!
            ..['creatore_id'] = altra['utente_id']
            ..['versione'] = (_viaggio(viaggio)!['versione']! as int) + 1;
        }
        return risposta(_righe(viaggio));
      case 'GET /rest/v1/utente':
        return risposta(_filtra(utenti, r.url.queryParameters));
      case 'GET /rest/v1/giorno':
        return risposta(_filtra(giorni, r.url.queryParameters));
      case 'GET /rest/v1/tappa':
        return risposta(_filtra(tappe, r.url.queryParameters));
      case 'POST /rest/v1/tappa':
        // Come `upsert(ignoreDuplicates: true)`: rimandata, non si duplica.
        final ignora = (r.headers['prefer'] ?? r.headers['Prefer'] ?? '')
            .contains('ignore-duplicates');
        final corpo = jsonDecode(r.body);
        final scritte = <Map<String, Object?>>[];
        for (final c in (corpo is List ? corpo : [corpo]).cast<Map>()) {
          if (tappe.any((t) => t['id'] == c['id'])) {
            if (ignora) continue;
            return _errore('23505', 'tappa già presente');
          }
          final riga = {
            ...rigaDiTappa(
              c['id'] as String,
              viaggio: c['viaggio_id'] as String,
              giorno: c['giorno_id'] as String,
            ),
            ...c.cast<String, Object?>(),
          };
          tappe.add(riga);
          scritte.add(riga);
        }
        return risposta(scritte, 201);
      case 'PATCH /rest/v1/tappa':
        final trovate = _filtra(tappe, r.url.queryParameters);
        if (trovate.isEmpty) return risposta(const []);
        final valori = _corpo(r);
        // Più tappe insieme, senza versione: svuotare un giorno o il viaggio.
        if (trovate.length > 1 && !valori.containsKey('versione')) {
          for (final t in trovate) {
            t
              ..addAll(valori)
              ..['versione'] = (t['versione']! as int) + 1
              ..['modificato_da'] = idDiProva;
          }
          return risposta(trovate);
        }
        final tappa = trovate.single;
        if (valori.containsKey('versione') &&
            valori['versione'] != tappa['versione']) {
          return _errore('TR409', 'versione superata');
        }
        tappa
          ..addAll(valori)
          ..['versione'] = (tappa['versione']! as int) + 1
          ..['modificato_da'] = idDiProva;
        // Senza versione passa sempre, e il trigger la fa avanzare lo stesso.
        return risposta([tappa]);
      case 'GET /rest/v1/spesa':
        return risposta(_filtra(spese, r.url.queryParameters));
      case 'POST /rest/v1/spesa':
        final ignora = (r.headers['prefer'] ?? r.headers['Prefer'] ?? '')
            .contains('ignore-duplicates');
        final c = _corpo(r);
        if (spese.any((x) => x['id'] == c['id'])) {
          if (ignora) return risposta(const [], 201);
          return _errore('23505', 'spesa già presente');
        }
        final riga = {
          ...rigaDiSpesa(
            c['id'] as String,
            viaggio: c['viaggio_id'] as String,
            data: c['data'] as String,
          ),
          ...c,
          'importo': num.parse(c['importo'] as String),
          'creato_il': DateTime.now().toUtc().toIso8601String(),
        };
        spese.add(riga);
        return risposta([riga], 201);
      case 'PATCH /rest/v1/spesa':
        final trovate = _filtra(spese, r.url.queryParameters);
        if (trovate.isEmpty) return risposta(const []);
        final spesa = trovate.single;
        final valori = _corpo(r);
        if (valori.containsKey('versione') &&
            valori['versione'] != spesa['versione']) {
          return _errore('TR409', 'versione superata');
        }
        spesa
          ..addAll(valori)
          ..['versione'] = (spesa['versione']! as int) + 1
          ..['modificato_da'] = idDiProva;
        return risposta([spesa]);
      case 'GET /rest/v1/spesa_quota':
        return risposta(_filtra(quote, r.url.queryParameters));
      case 'POST /rest/v1/rpc/registra_spesa':
        // Come la funzione vera: spesa e quote insieme, e rimandata non si
        // duplica.
        final c = _corpo(r);
        final p = (c['p_spesa'] as Map).cast<String, Object?>();
        final id = p['id']! as String;
        if (!spese.any((x) => x['id'] == id)) {
          spese.add({
            ...rigaDiSpesa(
              id,
              viaggio: p['viaggio_id']! as String,
              data: p['data']! as String,
            ),
            ...p,
            'importo': num.parse(p['importo']! as String),
            'rimborso': p['rimborso'] == true,
            'creato_il': DateTime.now().toUtc().toIso8601String(),
          });
          for (final q in (c['p_quote'] as List? ?? const [])) {
            final quota = (q as Map).cast<String, Object?>();
            quote.add(
              rigaDiQuota(
                id,
                viaggio: p['viaggio_id']! as String,
                utente: quota['utente_id']! as String,
                quota: quota['quota']! as String,
              ),
            );
          }
        }
        return risposta(_righeDellaSpesa(id));
      case 'POST /rest/v1/rpc/cambia_spesa':
        final c = _corpo(r);
        final id = c['p_spesa']! as String;
        final spesa = spese.where((x) => x['id'] == id).firstOrNull;
        if (spesa == null) return _errore('TR404', 'spesa non trovata');
        if (spesa['versione'] != c['p_versione']) {
          return _errore('TR409', 'versione superata');
        }
        final valori = (c['p_valori'] as Map).cast<String, Object?>();
        spesa
          ..addAll(valori)
          ..['versione'] = (spesa['versione']! as int) + 1
          ..['modificato_da'] = idDiProva;
        if (valori['importo'] case final String importo) {
          spesa['importo'] = num.parse(importo);
        }
        if (c['p_quote'] case final List nuove) {
          final per = {
            for (final q in nuove.cast<Map>())
              q['utente_id'] as String: q['quota'] as String,
          };
          for (final q in quote.where((q) => q['spesa_id'] == id)) {
            final nuova = per.remove(q['utente_id']);
            q
              ..['quota'] = nuova == null ? q['quota'] : num.parse(nuova)
              ..['eliminato_il'] = nuova == null ? _istante : null;
          }
          for (final MapEntry(key: utente, value: quota) in per.entries) {
            quote.add(
              rigaDiQuota(
                id,
                viaggio: spesa['viaggio_id']! as String,
                utente: utente,
                quota: quota,
              ),
            );
          }
        }
        return risposta(_righeDellaSpesa(id));
      case 'GET /rest/v1/voce_lista':
        return risposta(_filtra(voci, r.url.queryParameters));
      case 'POST /rest/v1/voce_lista':
        final ignora = (r.headers['prefer'] ?? r.headers['Prefer'] ?? '')
            .contains('ignore-duplicates');
        final c = _corpo(r);
        if (voci.any((x) => x['id'] == c['id'])) {
          if (ignora) return risposta(const [], 201);
          return _errore('23505', 'voce già presente');
        }
        if (!_puoPortarla(c['viaggio_id'], c['assegnato_a'])) {
          return _errore('42501', 'assegnatario non nel viaggio');
        }
        final riga = {
          ...rigaDiVoce(c['id'] as String, viaggio: c['viaggio_id'] as String),
          ...c,
          'creato_il': DateTime.now().toUtc().toIso8601String(),
        };
        voci.add(riga);
        return risposta([riga], 201);
      case 'PATCH /rest/v1/voce_lista':
        final trovate = _filtra(voci, r.url.queryParameters);
        if (trovate.isEmpty) return risposta(const []);
        final voce = trovate.single;
        final valori = _corpo(r);
        if (valori.containsKey('versione') &&
            valori['versione'] != voce['versione']) {
          return _errore('TR409', 'versione superata');
        }
        if (!_puoPortarla(
          voce['viaggio_id'],
          valori.containsKey('assegnato_a')
              ? valori['assegnato_a']
              : voce['assegnato_a'],
        )) {
          return _errore('42501', 'assegnatario non nel viaggio');
        }
        voce
          ..addAll(valori)
          ..['versione'] = (voce['versione']! as int) + 1
          ..['modificato_da'] = idDiProva;
        // Come privato.voce_presa: presa da qualcuno, non è più tornata libera.
        if (voce['assegnato_a'] != null) voce['lasciata_da'] = null;
        return risposta([voce]);
      case 'POST /rest/v1/rpc/sposta_voce':
        final c = _corpo(r);
        final gia = voci.where((x) => x['id'] == c['p_nuova']).firstOrNull;
        final vecchia = voci.where((x) => x['id'] == c['p_voce']).firstOrNull;
        if (gia != null) return risposta({'vecchia': vecchia, 'nuova': gia});
        if (vecchia == null || vecchia['eliminato_il'] != null) {
          return _errore('TR404', 'voce non trovata');
        }
        if (vecchia['versione'] != c['p_versione']) {
          return _errore('TR409', 'versione superata');
        }
        vecchia
          ..['eliminato_il'] = DateTime.now().toUtc().toIso8601String()
          ..['versione'] = (vecchia['versione']! as int) + 1
          ..['modificato_da'] = idDiProva;
        final nelViaggio = vecchia['tipo'] == 'personale';
        final nuova = {
          ...rigaDiVoce(
            c['p_nuova'] as String,
            viaggio: vecchia['viaggio_id'] as String,
            testo: vecchia['testo'] as String,
            quantita: vecchia['quantita'] as int,
            tipo: nelViaggio ? 'viaggio' : 'personale',
            assegnatoA: nelViaggio ? idDiProva : null,
            spuntata: vecchia['spuntata'] as bool,
          ),
          'creato_il': DateTime.now().toUtc().toIso8601String(),
        };
        voci.add(nuova);
        return risposta({'vecchia': vecchia, 'nuova': nuova});
      case 'GET /rest/v1/nota':
        return risposta(_filtra(note, r.url.queryParameters));
      case 'POST /rest/v1/nota':
        final ignora = (r.headers['prefer'] ?? r.headers['Prefer'] ?? '')
            .contains('ignore-duplicates');
        final c = _corpo(r);
        if (note.any((x) => x['id'] == c['id'])) {
          if (ignora) return risposta(const [], 201);
          return _errore('23505', 'nota già presente');
        }
        final riga = {
          ...rigaDiNota(c['id'] as String, viaggio: c['viaggio_id'] as String),
          ...c,
          'creato_il': DateTime.now().toUtc().toIso8601String(),
        };
        note.add(riga);
        return risposta([riga], 201);
      case 'PATCH /rest/v1/nota':
        final trovate = _filtra(note, r.url.queryParameters);
        if (trovate.isEmpty) return risposta(const []);
        final nota = trovate.single;
        final valori = _corpo(r);
        if (valori.containsKey('versione') &&
            valori['versione'] != nota['versione']) {
          return _errore('TR409', 'versione superata');
        }
        nota
          ..addAll(valori)
          ..['versione'] = (nota['versione']! as int) + 1
          ..['modificato_da'] = idDiProva;
        return risposta([nota]);
      case 'GET /rest/v1/configurazione':
        return risposta(configurazione);
      case 'GET /rest/v1/tasso_cambio':
        return risposta(tassi);
      case 'POST /rest/v1/rpc/mio_profilo':
        return risposta([?profilo]);
      case 'PATCH /rest/v1/utente':
        final p = profilo;
        if (p == null) return risposta(const []);
        final valori = _corpo(r);
        if (valori['versione'] != p['versione']) {
          return _errore('TR409', 'versione superata');
        }
        p
          ..addAll(valori)
          ..['versione'] = (valori['versione']! as int) + 1;
        return risposta([
          {'id': p['id']},
        ]);
      case 'POST /rest/v1/rpc/ordina_tappe':
        final c = _corpo(r);
        final ordinate = <Map<String, Object?>>[];
        for (final (i, id) in (c['p_tappe'] as List).indexed) {
          final tappa = tappe
              .where(
                (t) =>
                    t['id'] == id &&
                    t['giorno_id'] == c['p_giorno'] &&
                    t['eliminato_il'] == null,
              )
              .firstOrNull;
          if (tappa == null) continue;
          tappa
            ..['ordine'] = i + 1
            ..['versione'] = (tappa['versione']! as int) + 1;
          ordinate.add(tappa);
        }
        return risposta(ordinate);
      case 'POST /rest/v1/rpc/crea_viaggio':
        final c = _corpo(r);
        final id = c['p_id'] as String;
        final conDate = c['p_data_inizio'] != null;
        viaggi.add(
          rigaViaggio(
            id,
            stato: conDate ? 'definito' : 'idea',
            citta: c['p_destinazione_citta'] as String?,
            paese: c['p_destinazione_paese'] as String?,
            periodo: conDate ? null : c['p_periodo'] as String?,
            inizio: c['p_data_inizio'] as String?,
            fine: c['p_data_fine'] as String?,
            arrivo: c['p_ora_arrivo'] as String?,
            partenza: c['p_ora_partenza'] as String?,
            creatoIl: DateTime.now().toUtc().toIso8601String(),
          ),
        );
        partecipazioni.add(rigaPartecipazione(id));
        _applicaGiorni(id, c['p_giorni'] as List);
        return risposta(_righe(id));
      case 'POST /rest/v1/rpc/aggiungi_viaggio_passato':
        final c = _corpo(r);
        final id = c['p_id'] as String;
        viaggi.add(
          rigaViaggio(
            id,
            stato: 'chiuso',
            citta: c['p_destinazione_citta'] as String?,
            paese: c['p_destinazione_paese'] as String?,
            periodo: c['p_periodo'] as String?,
            importato: true,
            giorni: c['p_giorni'] as int?,
            creatoIl: DateTime.now().toUtc().toIso8601String(),
          ),
        );
        partecipazioni.add(rigaPartecipazione(id));
        return risposta(_righe(id));
      case 'POST /rest/v1/rpc/programma_viaggio':
        final c = _corpo(r);
        final id = c['p_viaggio'] as String;
        final viaggio = _viaggio(id);
        if (viaggio == null) return _errore('TR404', 'viaggio non trovato');
        if (viaggio['versione'] != c['p_versione']) {
          return _errore('TR409', 'versione superata');
        }
        viaggio
          ..['stato'] =
              viaggio['stato'] == 'idea' || viaggio['stato'] == 'archiviato'
              ? 'definito'
              : viaggio['stato']
          ..['periodo_approssimativo'] = null
          ..['data_inizio'] = c['p_data_inizio']
          ..['data_fine'] = c['p_data_fine']
          ..['ora_arrivo'] = c['p_ora_arrivo']
          ..['ora_partenza'] = c['p_ora_partenza']
          ..['versione'] = (viaggio['versione']! as int) + 1;
        _applicaGiorni(id, c['p_giorni'] as List);
        return risposta(_righe(id));
      case 'POST /rest/v1/rpc/torna_idea':
        final c = _corpo(r);
        final id = c['p_viaggio'] as String;
        final viaggio = _viaggio(id);
        if (viaggio == null || viaggio['stato'] != 'definito') {
          return _errore('TR404', 'viaggio non trovato');
        }
        if (viaggio['versione'] != c['p_versione']) {
          return _errore('TR409', 'versione superata');
        }
        viaggio
          ..['stato'] = 'idea'
          ..['periodo_approssimativo'] = c['p_periodo']
          ..['data_inizio'] = null
          ..['data_fine'] = null
          ..['ora_arrivo'] = null
          ..['ora_partenza'] = null
          ..['versione'] = (viaggio['versione']! as int) + 1;
        _applicaGiorni(id, const []);
        return risposta(_righe(id));
      case 'PATCH /rest/v1/viaggio':
        final filtri = r.url.queryParameters;
        final id = filtri['id']!.replaceFirst('eq.', '');
        final stato = filtri['stato']?.replaceFirst('eq.', '');
        final viaggio = _viaggio(id);
        if (viaggio == null || (stato != null && viaggio['stato'] != stato)) {
          return risposta(const []);
        }
        final valori = _corpo(r);
        // Come aggiorna_riga: senza la versione si scrive su quella che c'è.
        if (valori.containsKey('versione') &&
            valori['versione'] != viaggio['versione']) {
          return _errore('TR409', 'versione superata');
        }
        viaggio
          ..addAll(valori)
          ..['versione'] = (viaggio['versione']! as int) + 1
          ..['modificato_da'] = idDiProva;
        return risposta([viaggio]);
      case 'POST /rest/v1/invito':
        final token = 'ABCD${2345 + inviti.length}';
        inviti.add({
          'id': _corpo(r)['id'],
          'token': token,
          'viaggio_id': _corpo(r)['viaggio_id'],
          'creato_da': idDiProva,
          'creato_il': DateTime.now().toUtc().toIso8601String(),
          'eliminato_il': null,
        });
        // L'app lo chiede con `.single()`: un oggetto, non un elenco.
        return risposta({'token': token}, 201);
      case 'POST /rest/v1/evento':
        eventiArrivati.addAll([
          for (final e in jsonDecode(r.body) as List)
            (e as Map).cast<String, Object?>(),
        ]);
        return http.Response('', 201);
      case 'POST /rest/v1/rpc/i_miei_dati':
        // Come il vero, in piccolo: il profilo, i viaggi che si leggono con
        // dentro chi c'è e le spese, i traguardi.
        return risposta({
          'formato': 'trolley.dati',
          'versione': 1,
          'profilo': profilo,
          'viaggi': [
            for (final v in viaggi)
              if (_partecipazione(v['id'], idDiProva)?['stato'] == 'attivo')
                {
                  'viaggio': v,
                  'partecipazioni': [
                    for (final p in partecipazioni)
                      if (p['viaggio_id'] == v['id']) p,
                  ],
                  'spese': [
                    for (final s in spese)
                      if (s['viaggio_id'] == v['id']) s,
                  ],
                },
          ],
          'traguardi': traguardi,
          'eventi': const <Object?>[],
        });
      case 'POST /rest/v1/rpc/chiudi_account':
        chiusoConMisurazione = _corpo(r)['p_misurazione'] as bool;
        profilo = null;
        return http.Response('', 204);
      case 'POST /rest/v1/rpc/la_mia_parte_pubblica':
        return risposta(profilo == null ? null : partePubblica);
      case 'POST /rest/v1/rpc/attiva_profilo_pubblico':
        if (partePubblica['sospeso_il'] != null) {
          return _errore('TR424', 'il profilo pubblico è sospeso');
        }
        if (partePubblica['accoglie'] != true) {
          return _errore('TR423', 'la parte pubblica non accoglie');
        }
        if (partePubblica['telefono'] == null) {
          return _errore('TR403', 'serve il numero di telefono verificato');
        }
        partePubblica
          ..['attivo'] = true
          ..['condizioni'] = _corpo(r)['p_condizioni'];
        return http.Response('', 204);
      case 'POST /rest/v1/rpc/spegni_profilo_pubblico':
        partePubblica['attivo'] = false;
        return http.Response('', 204);
      case 'POST /rest/v1/rpc/persone_bloccate':
        return risposta(bloccate);
      case 'POST /rest/v1/rpc/blocca':
        final chi = _corpo(r)['p_utente'];
        if (!bloccate.any((b) => b['utente_id'] == chi)) {
          bloccate.insert(0, {
            'utente_id': chi,
            'nome': _nomeDi(chi),
            'dal': DateTime.now().toUtc().toIso8601String(),
          });
        }
        return http.Response('', 204);
      case 'POST /rest/v1/rpc/sblocca':
        bloccate.removeWhere((b) => b['utente_id'] == _corpo(r)['p_utente']);
        return http.Response('', 204);
      case 'POST /rest/v1/rpc/segnala':
        final corpo = _corpo(r);
        if (segnalate.any((x) => x['p_id'] == corpo['p_id'])) {
          return http.Response('', 204);
        }
        segnalate.add(corpo);
        // Di un messaggio si segnala, e si blocca, chi l'ha scritto (5.4).
        final segnalato = corpo['p_tipo'] == 'messaggio'
            ? messaggi.firstWhere(
                (m) => m['id'] == corpo['p_oggetto'],
                orElse: () => {},
              )['con']
            : corpo['p_oggetto'];
        mieSegnalazioni.insert(0, {
          'id': corpo['p_id'],
          'tipo_oggetto': corpo['p_tipo'],
          'nome': _nomeDi(segnalato),
          'motivo': corpo['p_motivo'],
          'stato': 'ricevuta',
          'esito': null,
          'creata_il': DateTime.now().toUtc().toIso8601String(),
          'gestita_il': null,
        });
        if (corpo['p_blocca'] == true &&
            !bloccate.any((b) => b['utente_id'] == segnalato)) {
          bloccate.insert(0, {
            'utente_id': segnalato,
            'nome': _nomeDi(segnalato),
            'dal': DateTime.now().toUtc().toIso8601String(),
          });
        }
        return http.Response('', 204);
      case 'POST /rest/v1/rpc/le_mie_segnalazioni':
        return risposta(mieSegnalazioni);
      // ── La 5.3: profilo pubblico e ricerca ──
      case 'POST /rest/v1/rpc/il_mio_profilo_pubblico':
        final io = profilo;
        if (io == null) return risposta(null);
        return risposta({
          'id': io['id'],
          'nome': io['nome'],
          'dal': '${DateTime.now().year}-03-01',
          'gusti': gusti,
          'traguardi': traguardi.length,
          'viaggi': [
            for (final v in viaggiSulProfilo)
              if (v['sul_profilo'] == true)
                {...v}
                  ..remove('viaggio_id')
                  ..remove('sul_profilo'),
          ],
          'attivo': partePubblica['attivo'],
          'tutti_i_viaggi': viaggiSulProfilo,
        });
      case 'POST /rest/v1/rpc/profilo_pubblico':
        final chi = _corpo(r)['p_utente'];
        final trovato = profiliPubblici.where((p) => p['id'] == chi);
        // Chi ha il profilo spento non vede nessuno, e un blocco non si
        // distingue da un profilo spento: non c'è.
        if (partePubblica['attivo'] != true ||
            trovato.isEmpty ||
            bloccate.any((b) => b['utente_id'] == chi)) {
          return _errore('TR404', 'profilo non trovato');
        }
        return risposta({
          ...trovato.first,
          'collegamento': _collegamentoPer(chi as String),
        });
      case 'POST /rest/v1/rpc/cerca_viaggiatori':
        if (partePubblica['attivo'] != true) {
          return _errore('TR403', 'serve il profilo pubblico acceso');
        }
        final corpo = _corpo(r);
        final paese = corpo['p_paese'] as String?;
        final citta = (corpo['p_citta'] as String?)?.toLowerCase();
        final cercati = (corpo['p_gusti'] as List).cast<String>();
        if (paese == null && cercati.isEmpty) {
          return _errore('22023', 'serve una meta o un gusto');
        }
        return risposta([
          for (final p in profiliPubblici)
            if (!bloccate.any((b) => b['utente_id'] == p['id']) &&
                (cercati.isEmpty ||
                    (p['gusti'] as List).any(cercati.contains)) &&
                (paese == null ||
                    (p['viaggi'] as List).cast<Map<String, Object?>>().any(
                      (v) =>
                          v['paese'] == paese &&
                          (citta == null ||
                              (v['citta'] as String?)?.toLowerCase() == citta),
                    )))
              p,
        ]);
      case 'POST /rest/v1/rpc/scegli_gusti':
        final scelti = (_corpo(r)['p_gusti'] as List).cast<String>();
        gusti = [
          for (final g in _listaGusti)
            if (scelti.contains(g)) g,
        ];
        return risposta(gusti);
      case 'POST /rest/v1/rpc/mostra_sul_profilo':
        final corpo = _corpo(r);
        final viaggio = viaggiSulProfilo.where(
          (v) => v['viaggio_id'] == corpo['p_viaggio'],
        );
        if (viaggio.isEmpty) return _errore('TR404', 'non partecipi');
        viaggio.first['sul_profilo'] = corpo['p_mostra'];
        return http.Response('', 204);
      // ── La 5.4: collegamenti e messaggi ──
      case 'POST /rest/v1/rpc/chiedi_collegamento':
        final corpo = _corpo(r);
        final chi = corpo['p_utente'] as String;
        if (!_siVede(chi)) return _errore('TR404', 'profilo non trovato');
        final c = collegamenti[chi];
        final adesso = DateTime.now().toUtc().toIso8601String();
        if (c != null &&
            (c['stato'] == 'accettato' ||
                (c['stato'] == 'richiesto' && c['da_me'] == true))) {
          return risposta('nessun_cambio');
        }
        if (c != null && c['stato'] == 'richiesto') {
          _accetta(chi);
          return risposta('accettato');
        }
        collegamenti[chi] = {
          'stato': 'richiesto',
          'da_me': true,
          'messaggio': corpo['p_messaggio'],
          'chiesto_il': adesso,
          'risposto_il': null,
        };
        return risposta('richiesto');
      case 'POST /rest/v1/rpc/rispondi':
        final corpo = _corpo(r);
        final chi = corpo['p_utente'] as String;
        final c = collegamenti[chi];
        if (c == null ||
            c['stato'] != 'richiesto' ||
            c['da_me'] == true ||
            !_siVede(chi)) {
          return _errore('TR404', 'nessuna richiesta da questa persona');
        }
        if (corpo['p_accetta'] == true) {
          _accetta(chi);
        } else {
          c
            ..['stato'] = 'rifiutato'
            ..['messaggio'] = null
            ..['risposto_il'] = DateTime.now().toUtc().toIso8601String();
        }
        return http.Response('', 204);
      case 'POST /rest/v1/rpc/ritira_richiesta':
        final chi = _corpo(r)['p_utente'];
        collegamenti.removeWhere(
          (id, c) =>
              id == chi && c['da_me'] == true && c['stato'] != 'accettato',
        );
        return http.Response('', 204);
      case 'POST /rest/v1/rpc/togli_collegamento':
        final chi = _corpo(r)['p_utente'];
        if (collegamenti[chi]?['stato'] != 'accettato') {
          return _errore('TR404', 'non siete collegati');
        }
        collegamenti.remove(chi);
        messaggi.removeWhere((m) => m['con'] == chi);
        return http.Response('', 204);
      case 'POST /rest/v1/rpc/togli_conversazione':
        final chi = _corpo(r)['p_utente'];
        messaggi.removeWhere((m) => m['con'] == chi);
        return http.Response('', 204);
      case 'POST /rest/v1/rpc/i_miei_collegamenti':
        final visibili = {
          for (final e in collegamenti.entries)
            if (_siVede(e.key)) e.key: e.value,
        };
        return risposta({
          'ricevute': [
            for (final e in visibili.entries)
              if (e.value['stato'] == 'richiesto' && e.value['da_me'] != true)
                {
                  'utente_id': e.key,
                  'nome': _nomeDi(e.key),
                  'messaggio': e.value['messaggio'],
                  'chiesto_il': e.value['chiesto_il'],
                  'profilo': profiliPubblici
                      .where((p) => p['id'] == e.key)
                      .firstOrNull,
                },
          ],
          'inviate': [
            for (final e in visibili.entries)
              if (e.value['stato'] != 'accettato' && e.value['da_me'] == true)
                {
                  'utente_id': e.key,
                  'nome': _nomeDi(e.key),
                  'stato': e.value['stato'],
                  'chiesto_il': e.value['chiesto_il'],
                },
          ],
          'collegati': [
            for (final e in visibili.entries)
              if (e.value['stato'] == 'accettato')
                {
                  'utente_id': e.key,
                  'nome': _nomeDi(e.key),
                  'dal': e.value['risposto_il'],
                },
          ],
        });
      case 'POST /rest/v1/rpc/i_miei_messaggi':
        final altri = {
          ...collegamenti.keys.where(
            (id) => collegamenti[id]!['stato'] == 'accettato',
          ),
          ...messaggi.map((m) => m['con']! as String),
        };
        final righe = [
          for (final altro in altri)
            if (_conversazione(altro) case final stato?)
              _rigaConversazione(altro, stato),
        ];
        String quando(Map<String, Object?> r) =>
            (r['ultimo'] as Map?)?['scritto_il'] as String? ??
            r['dal'] as String? ??
            '';
        righe.sort((a, b) => quando(b).compareTo(quando(a)));
        return risposta(righe);
      case 'POST /rest/v1/rpc/conversazione':
        final corpo = _corpo(r);
        final chi = corpo['p_utente'] as String;
        final stato = _conversazione(chi);
        if (stato == null) {
          return _errore('TR404', 'conversazione non trovata');
        }
        final dopo = corpo['p_dopo'] as String?;
        final suoi = _messaggiCon(chi);
        for (final m in suoi) {
          if (m['mio'] != true) m['letto'] = true;
        }
        return risposta({
          'utente_id': chi,
          'nome': accountChiusi.contains(chi) ? null : _nomeDi(chi),
          'collegati': stato == 'collegati',
          'dal': collegamenti[chi]?['risposto_il'],
          'messaggi': [
            for (final m in suoi)
              if (dopo == null ||
                  DateTime.parse(m['scritto_il']! as String)
                      .isAfter(DateTime.parse(dopo)))
                _messaggioPer(m),
          ],
        });
      // ── La 5.5: chi c'è in città ──
      case 'POST /rest/v1/rpc/accendi_presenza':
        final id = _corpo(r)['p_viaggio'];
        if (partePubblica['attivo'] != true) {
          return _errore('TR403', 'serve il profilo pubblico acceso');
        }
        final viaggio = _viaggio(id as String);
        final mia = _partecipazione(id, idDiProva);
        if (viaggio == null || mia == null || mia['stato'] != 'attivo') {
          return _errore('TR404', 'non partecipi a questo viaggio');
        }
        if (mia['sul_posto_il'] == null) {
          return _errore('TR425', 'non ancora sul posto');
        }
        presenza = {
          'viaggio_id': id,
          'citta': viaggio['destinazione_citta'],
          'paese': viaggio['destinazione_paese'],
          'fino': viaggio['data_fine'],
        };
        return risposta(presenza);
      case 'POST /rest/v1/rpc/spegni_presenza':
        presenza = null;
        return http.Response('', 204);
      case 'POST /rest/v1/rpc/chi_ce_in_citta':
        return risposta({
          'mia': presenza,
          'altri': [
            if (presenza != null)
              for (final p in inCitta)
                if (!bloccate.any((b) => b['utente_id'] == p['id']))
                  {...p, 'collegamento': _collegamentoPer(p['id']! as String)},
          ],
        });
      case 'POST /rest/v1/rpc/scrivi':
        final corpo = _corpo(r);
        final chi = corpo['p_utente'] as String;
        final gia = messaggi.where((m) => m['id'] == corpo['p_id']);
        if (gia.isNotEmpty) return risposta(_messaggioPer(gia.first));
        if (_conversazione(chi) != 'collegati') {
          return _errore('TR404', 'non siete collegati');
        }
        final m = {
          'id': corpo['p_id'],
          'con': chi,
          'mio': true,
          'testo': corpo['p_testo'],
          'scritto_il': DateTime.now().toUtc().toIso8601String(),
          'tolto': false,
          'letto': true,
        };
        messaggi.add(m);
        return risposta(_messaggioPer(m));
    }
    return risposta(const []);
  }

  /// Come privato.vede_il_profilo: il proprio profilo acceso, il suo nella
  /// parte pubblica, nessun blocco.
  bool _siVede(String chi) =>
      partePubblica['attivo'] == true &&
      profiliPubblici.any((p) => p['id'] == chi) &&
      !bloccate.any((b) => b['utente_id'] == chi);

  /// Come privato.conversazione_per: `collegati`, `finita`, o `null`.
  String? _conversazione(String chi) {
    if (collegamenti[chi]?['stato'] == 'accettato') {
      return _siVede(chi) ? 'collegati' : null;
    }
    if (partePubblica['attivo'] != true ||
        bloccate.any((b) => b['utente_id'] == chi) ||
        !messaggi.any((m) => m['con'] == chi)) {
      return null;
    }
    return 'finita';
  }

  List<Map<String, Object?>> _messaggiCon(String chi) =>
      [
        for (final m in messaggi)
          if (m['con'] == chi) m,
      ]..sort(
        (a, b) =>
            (a['scritto_il']! as String).compareTo(b['scritto_il']! as String),
      );

  Map<String, Object?> _rigaConversazione(String chi, String stato) {
    final suoi = _messaggiCon(chi);
    return {
      'utente_id': chi,
      'nome': accountChiusi.contains(chi) ? null : _nomeDi(chi),
      'collegati': stato == 'collegati',
      'dal': collegamenti[chi]?['risposto_il'],
      'ultimo': suoi.isEmpty ? null : _messaggioPer(suoi.last),
      'da_leggere': suoi
          .where((m) => m['mio'] != true && m['letto'] != true)
          .length,
    };
  }

  static Map<String, Object?> _messaggioPer(Map<String, Object?> m) => {
    'id': m['id'],
    'mio': m['mio'],
    'testo': m['tolto'] == true ? null : m['testo'],
    'scritto_il': m['scritto_il'],
    'tolto': m['tolto'] == true,
  };

  /// Come privato.accetta: la richiesta diventa il primo messaggio.
  void _accetta(String chi) {
    final c = collegamenti[chi]!;
    if (c['messaggio'] != null) {
      messaggi.add({
        'id': 'richiesta-$chi',
        'con': chi,
        'mio': c['da_me'] == true,
        'testo': c['messaggio'],
        'scritto_il': c['chiesto_il'],
        'tolto': false,
        'letto': c['da_me'] == true,
      });
    }
    c
      ..['stato'] = 'accettato'
      ..['messaggio'] = null
      ..['risposto_il'] = DateTime.now().toUtc().toIso8601String();
  }

  /// Lo stato con [chi] come lo dice profilo_pubblico (5.4).
  Map<String, Object?>? _collegamentoPer(String chi) {
    final c = collegamenti[chi];
    if (c == null) return null;
    return switch ((c['stato'], c['da_me'] == true)) {
      ('accettato', _) => {'stato': 'collegati', 'dal': c['risposto_il']},
      ('richiesto', true) => {'stato': 'inviata', 'dal': c['chiesto_il']},
      ('richiesto', false) => {
        'stato': 'ricevuta',
        'dal': c['chiesto_il'],
        'messaggio': c['messaggio'],
      },
      ('rifiutato', true) => {'stato': 'non_accettata', 'dal': c['chiesto_il']},
      _ => null,
    };
  }

  /// I filtri di PostgREST che l'app usa: `eq`, `neq`, `is.null`, `in`.
  static List<Map<String, Object?>> _filtra(
    List<Map<String, Object?>> righe,
    Map<String, String> filtri,
  ) => [
    for (final riga in righe)
      if (filtri.entries.every((f) => _passa(riga, f.key, f.value))) riga,
  ];

  static bool _passa(Map<String, Object?> riga, String colonna, String filtro) {
    if (!riga.containsKey(colonna)) return true;
    final valore = riga[colonna];
    if (filtro == 'is.null') return valore == null;
    if (filtro.startsWith('eq.')) return '$valore' == filtro.substring(3);
    if (filtro.startsWith('neq.')) return '$valore' != filtro.substring(4);
    if (filtro.startsWith('in.(')) {
      return filtro
          .substring(4, filtro.length - 1)
          .split(',')
          .map((v) => v.replaceAll('"', ''))
          .contains('$valore');
    }
    return true;
  }

  Map<String, Object?> _righeDellaSpesa(String id) => {
    'spesa': spese.where((x) => x['id'] == id).firstOrNull,
    'quote': [
      for (final q in quote)
        if (q['spesa_id'] == id && q['eliminato_il'] == null) q,
    ],
  };

  Map<String, Object?>? _viaggio(String id) =>
      viaggi.where((v) => v['id'] == id).firstOrNull;

  /// Come le regole di accesso della 2.4: una voce la porta nessuno, o
  /// qualcuno che è nel viaggio adesso.
  bool _puoPortarla(Object? viaggio, Object? utente) =>
      utente == null || _partecipazione(viaggio, utente)?['stato'] == 'attivo';

  /// Come privato.libera_voci: le voci che [utente] portava tornano libere,
  /// e si sa chi le portava.
  List<Map<String, Object?>> _liberaVoci(Object? viaggio, Object? utente) => [
    for (final v in voci)
      if (v['viaggio_id'] == viaggio && v['assegnato_a'] == utente)
        v
          ..['lasciata_da'] = utente
          ..['assegnato_a'] = null
          ..['versione'] = (v['versione']! as int) + 1,
  ];

  Map<String, Object?>? _partecipazione(Object? viaggio, Object? utente) =>
      partecipazioni
          .where((p) => p['viaggio_id'] == viaggio && p['utente_id'] == utente)
          .firstOrNull;

  /// Come privato.applica_giorni: i giorni che escono si marcano, quelli
  /// che tornano riprendono la loro riga.
  void _applicaGiorni(String viaggio, List<dynamic> nuovi) {
    final date = {for (final n in nuovi) (n as Map)['data']};
    for (final g in giorni.where((g) => g['viaggio_id'] == viaggio)) {
      if (!date.contains(g['data'])) g['eliminato_il'] ??= _istante;
    }
    for (final n in nuovi.cast<Map<String, dynamic>>()) {
      final esistente = giorni
          .where((g) => g['viaggio_id'] == viaggio && g['data'] == n['data'])
          .firstOrNull;
      if (esistente == null) {
        giorni.add(
          rigaGiorno(viaggio, n['data'], n['inizio'], n['fine'], id: n['id']),
        );
      } else {
        esistente
          ..['finestra_inizio'] = n['inizio']
          ..['finestra_fine'] = n['fine']
          ..['eliminato_il'] = null;
      }
    }
  }

  Map<String, Object?> _righe(String viaggio) => {
    'viaggio': _viaggio(viaggio),
    'giorni': [
      for (final g in giorni)
        if (g['viaggio_id'] == viaggio && g['eliminato_il'] == null) g,
    ]..sort((a, b) => (a['data']! as String).compareTo(b['data']! as String)),
    'partecipazioni': [
      for (final p in partecipazioni)
        if (p['viaggio_id'] == viaggio) p,
    ],
  };

  static Map<String, dynamic> _corpo(http.Request r) =>
      jsonDecode(r.body) as Map<String, dynamic>;

  String _nomeDi(Object? id) =>
      utenti.firstWhere((u) => u['id'] == id, orElse: () => {})['nome']
          as String? ??
      profiliPubblici.firstWhere((p) => p['id'] == id, orElse: () => {})['nome']
          as String? ??
      '';

  static http.Response _errore(String codice, String messaggio) => risposta({
    'code': codice,
    'message': messaggio,
    'details': null,
    'hint': null,
  }, 400);
}

http.Response risposta(Object? corpo, [int stato = 200]) =>
    http.Response(jsonEncode(corpo), stato, headers: _json);

Map<String, dynamic> corpoDi(http.Request r) =>
    jsonDecode(r.body) as Map<String, dynamic>;

/// Il telefono finto per i documenti: protegge come gli si dice, conta le
/// pagine, "comprime" copiando, e disegna ogni pagina come un pixel bianco.
class TelefonoFinto implements FileDelTelefono {
  /// Come resta un file protetto: si cambia per provare il rifiuto.
  StatoFile stato = const StatoFile(protezione: 'completa', nelBackup: true);
  final protetti = <String>[];
  final compressi = <String>[];
  int pagineDeiPdf = 2;

  /// Lanciato contando le pagine: un PDF con la password, per esempio.
  ErroreTrolley? erroreDelPdf;

  /// Comprimere trova il disco pieno.
  bool discoPieno = false;
  bool codiceDiSblocco = true;

  @override
  Future<StatoFile> proteggi(String percorso) async {
    protetti.add(percorso);
    return stato;
  }

  @override
  Future<int> pagine(String percorso) async {
    if (erroreDelPdf case final errore?) throw errore;
    return pagineDeiPdf;
  }

  @override
  Future<Uint8List> pagina(
    String percorso, {
    required int indice,
    required int larghezza,
  }) async => pixelBianco;

  @override
  Future<void> comprimi({
    required String da,
    required String a,
    int lato = 2800,
    double qualita = 0.85,
  }) async {
    if (discoPieno) {
      // Come lo dice il sistema: a metà file.
      await File(a).writeAsString('meta');
      throw FileSystemException(
        'No space left on device',
        a,
        const OSError('No space left on device', 28),
      );
    }
    compressi.add(da);
    await File(da).copy(a);
  }

  @override
  Future<bool> haCodiceDiSblocco() async => codiceDiSblocco;
}

/// Un PNG di un pixel bianco: quello che "disegna" il telefono finto.
final pixelBianco = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4//8/AAX+Av4N70a4AAAAAElFTkSuQmCC',
);

/// Un'acquisizione finta: invece di aprire la fotocamera o i selettori crea
/// un file nella sua cartella, come farebbe il sistema.
class AcquisizioneFinta implements Acquisizione {
  AcquisizioneFinta(this.cartella);

  final Directory cartella;

  /// Il nome del file che arriva da ciascuna sorgente; `null` per una persona
  /// che ci ripensa.
  final nomi = <Sorgente, String?>{
    Sorgente.scansione: 'DOCUMENT_SCAN_20261003-101500.pdf',
    Sorgente.foto: 'IMG_0042.HEIC',
    Sorgente.file: 'Carta imbarco.pdf',
  };
  final chieste = <Sorgente>[];
  int pulizie = 0;

  @override
  Future<FileAcquisito?> acquisisci(Sorgente sorgente) async {
    chieste.add(sorgente);
    final nome = nomi[sorgente];
    if (nome == null) return null;
    final file = File('${cartella.path}/$nome');
    await file.writeAsString('contenuto di $nome');
    return FileAcquisito(
      percorso: file.path,
      sorgente: sorgente,
      nome: sorgente == Sorgente.scansione ? null : nome,
    );
  }

  @override
  Future<void> pulisci() async => pulizie++;
}

/// Un fornitore di mappe finto: nessuna rete, le risposte le dà il test.
class MappeFinte implements Mappe {
  @override
  bool disponibili = true;

  /// Quello che trova ogni ricerca.
  final luoghi = <Luogo>[];

  /// Dove sta ogni posto, per il suo id.
  final posti = <String, Coordinate>{};

  /// Un posto che le ricerche trovano: il suo id è `p-1`, `p-2`, …
  Luogo aggiungi(
    String nome, {
    String? indirizzo,
    required Coordinate posto,
    TipoLuogo tipo = TipoLuogo.posto,
  }) {
    final id = 'p-${luoghi.length + 1}';
    final luogo = Luogo(id: id, nome: nome, indirizzo: indirizzo, tipo: tipo);
    luoghi.add(luogo);
    posti[id] = posto;
    return luogo;
  }

  /// Le sessioni delle ricerche, e dei posti chiesti, in ordine.
  final sessioni = <String?>[];

  /// I posti chiesti, in ordine, con la loro sessione.
  final postiChiesti = <({String id, String? sessione})>[];

  /// L'indirizzo che dà ogni posto chiesto.
  String? indirizzoDelPosto = 'Via finta 1, Città';

  /// Le schede chieste, in ordine; e quella che dà ognuna.
  final schedeChieste = <String>[];
  SchedaPosto Function(String id)? schedaDelPosto;

  /// I testi cercati, in ordine.
  final cercati = <String>[];

  /// Vicino a dove si è cercato.
  final vicino = <Coordinate?>[];

  /// Le guide che il server ha lasciato partire, per viaggio.
  final guide = <String>[];

  /// Per quali viaggi si è chiesto, in ordine.
  final viaggi = <String>[];

  /// Il tetto di oggi è raggiunto: ricerche e guide si fermano.
  bool tetto = false;

  var _consumo = const ConsumoMappe();

  @override
  ConsumoMappe get consumo => _consumo;

  /// Quante volte la mappa si è inquadrata, e su quali punti.
  final inquadrature = <List<Coordinate>>[];

  /// Dove l'ultima mappa disegnata mette il logo di Google.
  EdgeInsets? zonaDelLogo;

  /// Le linee dell'ultima mappa disegnata.
  var linee = <LineaMappa>[];

  /// I segni dell'ultima mappa.
  var segni = <SegnoMappa>[];

  @override
  Widget mappa(
    BuildContext context, {
    required String viaggioId,
    required List<SegnoMappa> segni,
    List<LineaMappa> linee = const [],
    required Coordinate centro,
    required double zoom,
    EdgeInsets margini = EdgeInsets.zero,
    EdgeInsets? zonaDelLogo,
    bool interattiva = true,
    required void Function(ControlloMappa controllo) onPronta,
    VoidCallback? onTocca,
  }) {
    this.zonaDelLogo = zonaDelLogo;
    this.linee = linee;
    this.segni = segni;
    return _MappaFinta(
      segni: segni,
      onPronta: () => onPronta(_ControlloFinto(inquadrature)),
      onTocca: onTocca,
    );
  }

  @override
  String get attribuzioneRicerca => 'Google Maps';

  ErroreTrolley _fermato(String messaggio) {
    _consumo = ConsumoMappe(
      ricerche: _consumo.ricerche,
      dettagli: _consumo.dettagli,
      schede: _consumo.schede,
      destinazioni: _consumo.destinazioni,
      mezzi: _consumo.mezzi,
      tragitti: _consumo.tragitti,
      fermati: _consumo.fermati + 1,
    );
    return ErroreTrolley(messaggio, codice: CodiciServer.tettoMappe);
  }

  @override
  Future<List<Luogo>> cerca(
    String testo, {
    required String viaggioId,
    Coordinate? vicinoA,
    String? sessione,
  }) async {
    viaggi.add(viaggioId);
    if (tetto) {
      throw _fermato('Per oggi, in questo viaggio, le ricerche sono finite.');
    }
    cercati.add(testo);
    vicino.add(vicinoA);
    sessioni.add(sessione);
    _consumo = ConsumoMappe(
      ricerche: _consumo.ricerche + 1,
      dettagli: _consumo.dettagli,
      schede: _consumo.schede,
      destinazioni: _consumo.destinazioni,
      mezzi: _consumo.mezzi,
      tragitti: _consumo.tragitti,
      fermati: _consumo.fermati,
    );
    return [
      for (final l in luoghi)
        if (l.nome.toLowerCase().contains(testo.trim().toLowerCase())) l,
    ];
  }

  @override
  Future<PostoTrovato> posto(
    String id, {
    required String viaggioId,
    String? sessione,
  }) async {
    viaggi.add(viaggioId);
    if (tetto) {
      throw _fermato('Per oggi, in questo viaggio, le ricerche sono finite.');
    }
    postiChiesti.add((id: id, sessione: sessione));
    _consumo = ConsumoMappe(
      ricerche: _consumo.ricerche,
      dettagli: _consumo.dettagli + 1,
      schede: _consumo.schede,
      destinazioni: _consumo.destinazioni,
      mezzi: _consumo.mezzi,
      tragitti: _consumo.tragitti,
      fermati: _consumo.fermati,
    );
    final posto = posti[id];
    if (posto == null) throw const ErroreTrolley('La mappa non risponde.');
    return PostoTrovato(id: id, posto: posto, indirizzo: indirizzoDelPosto);
  }

  @override
  Future<SchedaPosto> scheda(String id, {required String viaggioId}) async {
    viaggi.add(viaggioId);
    if (tetto) {
      throw _fermato('Per oggi, in questo viaggio, le ricerche sono finite.');
    }
    schedeChieste.add(id);
    _consumo = ConsumoMappe(
      ricerche: _consumo.ricerche,
      dettagli: _consumo.dettagli,
      schede: _consumo.schede + 1,
      destinazioni: _consumo.destinazioni,
      mezzi: _consumo.mezzi,
      tragitti: _consumo.tragitti,
      fermati: _consumo.fermati,
    );
    return schedaDelPosto?.call(id) ??
        SchedaPosto(id: id, indirizzo: indirizzoDelPosto);
  }

  /// Gli orari chiesti per le tappe, in ordine (CR-03, passo 2); e quelli
  /// che dà ogni posto: senza, Google non li sa.
  final orariChiesti = <String>[];
  final orariDelPosto = <String, SchedaPosto>{};

  @override
  Future<SchedaPosto> orari(String id, {required String viaggioId}) async {
    viaggi.add(viaggioId);
    if (tetto) {
      throw _fermato('Per oggi, in questo viaggio, le ricerche sono finite.');
    }
    orariChiesti.add(id);
    return orariDelPosto[id] ?? SchedaPosto(id: id);
  }

  /// I locali che trova «Qui vicino», per ogni scelta (CR-03).
  final locali = <CategoriaVicini, List<LocaleVicino>>{};

  /// Le ricerche di «Qui vicino»: intorno a dove, e che cosa.
  final viciniChiesti = <({Coordinate intorno, CategoriaVicini categoria})>[];

  @override
  Future<List<LocaleVicino>> vicini({
    required String viaggioId,
    required Coordinate intorno,
    CategoriaVicini categoria = CategoriaVicini.tutto,
  }) async {
    viaggi.add(viaggioId);
    if (tetto) {
      throw _fermato('Per oggi, in questo viaggio, le ricerche sono finite.');
    }
    viciniChiesti.add((intorno: intorno, categoria: categoria));
    _consumo = ConsumoMappe(
      ricerche: _consumo.ricerche,
      dettagli: _consumo.dettagli,
      schede: _consumo.schede,
      destinazioni: _consumo.destinazioni,
      mezzi: _consumo.mezzi,
      tragitti: _consumo.tragitti,
      vicini: _consumo.vicini + 1,
      fermati: _consumo.fermati,
    );
    return locali[categoria] ?? const [];
  }

  /// Il percorso con i mezzi che dà [mezzi]; `null`: Google non ne trova.
  PercorsoMezzi? percorsoMezzi;

  /// I percorsi con i mezzi chiesti: da dove, verso dove.
  final mezziChiesti =
      <({String viaggioId, Coordinate da, Coordinate a, String? placeId})>[];

  @override
  Future<PercorsoMezzi?> mezzi({
    required String viaggioId,
    required Coordinate da,
    required Coordinate a,
    String? placeId,
  }) async {
    if (tetto) {
      throw _fermato('Per oggi, in questo viaggio, le guide sono finite.');
    }
    mezziChiesti.add((viaggioId: viaggioId, da: da, a: a, placeId: placeId));
    _consumo = ConsumoMappe(
      ricerche: _consumo.ricerche,
      dettagli: _consumo.dettagli,
      schede: _consumo.schede,
      destinazioni: _consumo.destinazioni,
      mezzi: _consumo.mezzi + 1,
      tragitti: _consumo.tragitti,
      fermati: _consumo.fermati,
    );
    return percorsoMezzi;
  }

  /// Il tempo che dà [tragitto]; `null`: Google non trova una strada.
  TempoDiGoogle? tempoDiGoogle;

  /// I tragitti chiesti, con il mezzo.
  final tragittiChiesti =
      <({Coordinate da, Coordinate a, String? placeIdA, Mezzo mezzo})>[];

  @override
  Future<TempoDiGoogle?> tragitto({
    required String viaggioId,
    required Coordinate da,
    required Coordinate a,
    String? placeIdDa,
    String? placeIdA,
    required Mezzo mezzo,
  }) async {
    if (tetto) {
      throw _fermato('Per oggi, in questo viaggio, le guide sono finite.');
    }
    tragittiChiesti.add((da: da, a: a, placeIdA: placeIdA, mezzo: mezzo));
    _consumo = ConsumoMappe(
      ricerche: _consumo.ricerche,
      dettagli: _consumo.dettagli,
      schede: _consumo.schede,
      destinazioni: _consumo.destinazioni,
      mezzi: _consumo.mezzi,
      tragitti: _consumo.tragitti + 1,
      fermati: _consumo.fermati,
    );
    return tempoDiGoogle;
  }

  @override
  Future<void> guidaConsentita({required String viaggioId}) async {
    viaggi.add(viaggioId);
    if (tetto) {
      throw _fermato('Per oggi, in questo viaggio, le guide sono finite.');
    }
    guide.add(viaggioId);
    _consumo = ConsumoMappe(
      ricerche: _consumo.ricerche,
      dettagli: _consumo.dettagli,
      schede: _consumo.schede,
      destinazioni: _consumo.destinazioni + 1,
      mezzi: _consumo.mezzi,
      tragitti: _consumo.tragitti,
      fermati: _consumo.fermati,
    );
  }

  /// I rinnovi chiesti, in ordine: per quale viaggio, con quanti giorni.
  final rinnovi = <({String viaggioId, int giorni})>[];

  /// Quello che risponde il server a ogni rinnovo; senza, niente da
  /// rinnovare. Può lanciare, come senza rete.
  RinnovoCoordinate Function(String viaggioId, int giorni)? rinnovo;

  @override
  Future<RinnovoCoordinate> rinnovaCoordinate({
    required String viaggioId,
    int giorni = giorniPerRinnovare,
  }) async {
    rinnovi.add((viaggioId: viaggioId, giorni: giorni));
    return rinnovo?.call(viaggioId, giorni) ?? const RinnovoCoordinate();
  }
}

/// La guida comandata dal test: la vista è un riquadro vuoto, e il test
/// dice come risponde, quanto manca e quando si arriva.
class GuidaFinta implements Guida {
  @override
  bool disponibile = true;

  /// Come risponde a [prepara], e a [parti].
  EsitoGuida preparata = EsitoGuida.ok;
  EsitoGuida partenza = EsitoGuida.ok;

  /// Le destinazioni chieste, in ordine.
  final partite =
      <({String titolo, Coordinate posto, String? placeId, Mezzo mezzo})>[];
  int preparazioni = 0;
  int fermate = 0;

  /// I segni dell'ultima vista.
  var segni = <SegnoMappa>[];

  final _rimasto = StreamController<Rimasto>.broadcast();
  final _arrivo = StreamController<void>.broadcast();
  final _indicazioni = StreamController<Indicazione>.broadcast();

  /// La voce: accesa, finché il test non la spegne dal pulsante.
  bool voceAccesa = true;

  /// Dove la schermata dice alla vista che è il telefono, e dove punta.
  Coordinate? qui;
  double? verso;

  /// La mappa in 3D: come la vista è partita, e poi dal pulsante.
  bool inclinata = true;

  @override
  Future<void> voce({required bool accesa}) async => voceAccesa = accesa;

  /// Quante volte la mappa è tornata a seguire la persona, a comando.
  int seguimi = 0;
  void Function(bool segue)? _onSegue;

  /// La persona ha spostato la mappa col dito: non la segue più.
  void spostaLaMappa() => _onSegue?.call(false);

  /// La svolta che viene.
  void indica(Indicazione i) => _indicazioni.add(i);

  /// Mancano [metri] e [tempo].
  void manca(double metri, Duration tempo) =>
      _rimasto.add(Rimasto(metri: metri, tempo: tempo));

  /// Si è arrivati.
  void arriva() => _arrivo.add(null);

  @override
  Future<EsitoGuida> prepara() async {
    preparazioni++;
    return preparata;
  }

  @override
  Widget vista({
    required List<SegnoMappa> segni,
    required Coordinate centro,
    EdgeInsets margini = EdgeInsets.zero,
    bool inclinata = true,
    Coordinate? qui,
    double? verso,
    required void Function(ControlloGuida controllo) onPronta,
    void Function(bool segue)? onSegue,
  }) {
    this.segni = segni;
    this.qui = qui;
    this.verso = verso;
    this.inclinata = inclinata;
    _onSegue = onSegue;
    return _VistaFinta(onPronta: () => onPronta(_ControlloGuidaFinto(this)));
  }

  @override
  Future<EsitoGuida> parti({
    required String titolo,
    required Coordinate posto,
    String? placeId,
    Mezzo mezzo = Mezzo.aPiedi,
  }) async {
    partite.add((titolo: titolo, posto: posto, placeId: placeId, mezzo: mezzo));
    return partenza;
  }

  @override
  Stream<Rimasto> get rimasto => _rimasto.stream;

  @override
  Stream<void> get arrivo => _arrivo.stream;

  @override
  Stream<Indicazione> get indicazioni => _indicazioni.stream;

  @override
  Future<void> ferma() async => fermate++;
}

class _ControlloGuidaFinto implements ControlloGuida {
  _ControlloGuidaFinto(this._guida);

  final GuidaFinta _guida;

  @override
  Future<void> seguimi() async {
    _guida.seguimi++;
    _guida._onSegue?.call(true);
  }

  @override
  Future<void> inclina({required bool inclinata}) async =>
      _guida.inclinata = inclinata;
}

class _VistaFinta extends StatefulWidget {
  const _VistaFinta({required this.onPronta});

  final VoidCallback onPronta;

  @override
  State<_VistaFinta> createState() => _VistaFintaState();
}

class _VistaFintaState extends State<_VistaFinta> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.onPronta());
  }

  @override
  Widget build(BuildContext context) =>
      const SizedBox.expand(key: Key('vista-della-guida'));
}

/// La posizione del telefono comandata dal test.
class PosizioneFinta implements Posizione {
  PosizioneFinta({this.stato = PermessoPosizione.concesso});

  PermessoPosizione stato;

  /// Che cosa risponde la persona quando glielo si chiede.
  PermessoPosizione risposta = PermessoPosizione.concesso;
  int richieste = 0;
  final _posizioni = StreamController<Coordinate>.broadcast();

  /// Il telefono si è spostato in [p].
  void vai(Coordinate p) => _posizioni.add(p);

  final _direzioni = StreamController<double>.broadcast();

  /// Il telefono si è girato verso [gradi].
  void gira(double gradi) => _direzioni.add(gradi);

  @override
  Stream<double> direzione() => _direzioni.stream;

  /// Dove dice di essere quando glielo si chiede una volta: `null`, non lo sa.
  Coordinate? dove;

  /// Quante volte si sono aperte le impostazioni.
  int impostazioniAperte = 0;

  /// Quante volte gliel'hanno chiesto.
  int volteQui = 0;

  @override
  Future<Coordinate?> qui() async {
    volteQui++;
    return stato == PermessoPosizione.concesso ? dove : null;
  }

  @override
  Future<bool> apriImpostazioni() async {
    impostazioniAperte++;
    return true;
  }

  bool get seguita => _posizioni.hasListener;

  @override
  Future<PermessoPosizione> permesso() async => stato;

  @override
  Future<PermessoPosizione> chiedi() async {
    if (stato != PermessoPosizione.daChiedere) return stato;
    richieste++;
    return stato = risposta;
  }

  @override
  Stream<Coordinate> segui() => _posizioni.stream;

  final _daLontano = StreamController<Coordinate>.broadcast();

  /// Il telefono si è spostato di almeno 300 metri, in [p].
  void spostati(Coordinate p) => _daLontano.add(p);

  bool get seguitaDaLontano => _daLontano.hasListener;

  @override
  Stream<Coordinate> seguiDaLontano() => _daLontano.stream;

  Future<void> chiudi() => _posizioni.close();
}

/// Le Mappe del telefono finte: si ricorda dove l'hanno mandata.
class MappeDelTelefonoFinte implements MappeDelTelefono {
  /// Le app che il telefono finto ha, e quelle aperte.
  final app = <AppDelMezzo>[];
  final appAperte = <AppDelMezzo>[];

  @override
  Future<List<AppDelMezzo>> appPer(Mezzo mezzo) async => [
    for (final a in app)
      if (appDeiMezzi[mezzo]?.contains(a) ?? false) a,
  ];

  @override
  Future<bool> apri(AppDelMezzo app) async {
    appAperte.add(app);
    return true;
  }

  final aperte =
      <
        ({
          String nome,
          Coordinate? posto,
          String? indirizzo,
          String? placeId,
          bool conGoogle,
          Mezzo mezzo,
        })
      >[];

  @override
  Future<bool> portami({
    required String nome,
    Coordinate? posto,
    String? indirizzo,
    String? placeId,
    bool conGoogle = false,
    Mezzo mezzo = Mezzo.aPiedi,
  }) async {
    aperte.add((
      nome: nome,
      posto: posto,
      indirizzo: indirizzo,
      placeId: placeId,
      conGoogle: conGoogle,
      mezzo: mezzo,
    ));
    return true;
  }
}

/// Le notifiche del telefono per finta: si ricordano che cosa hanno
/// programmato, e il test decide che cosa risponde la persona al permesso.
class NotificheFinte implements Notifiche {
  NotificheFinte({this.attive = false});

  /// Se il telefono le lascia arrivare.
  bool attive;

  /// Che cosa risponde la persona la prima volta che glielo si chiede.
  bool risposta = true;
  int richieste = 0;
  bool _chieste = false;
  int impostazioniAperte = 0;
  List<Notifica> programmate = const [];
  int programmazioni = 0;
  final _toccate = StreamController<DovePorta>.broadcast();

  /// La persona tocca una notifica.
  void tocca(DovePorta dove) => _toccate.add(dove);

  @override
  Future<void> avvia() async {}

  @override
  Future<bool> accese() async => attive;

  @override
  Future<bool> chiedi() async {
    richieste++;
    if (!_chieste) {
      _chieste = true;
      attive = risposta;
    }
    return attive;
  }

  @override
  Future<void> programma(List<Notifica> notifiche) async {
    programmazioni++;
    programmate = [...notifiche];
  }

  @override
  Stream<DovePorta> get toccate => _toccate.stream;

  @override
  Future<void> apriImpostazioni() async => impostazioniAperte++;

  Future<void> chiudi() => _toccate.close();
}

/// Tutto quello che serve a una schermata per funzionare in un test: il
/// database in memoria, il server finto, la rete comandabile.
class Ambiente {
  // Nei test dei widget i flussi osservati si chiudono subito, invece che con
  // un timer che il test troverebbe ancora in sospeso.
  Ambiente()
    : db = DatabaseLocale(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );

  final DatabaseLocale db;
  final rete = ReteFinta();
  late final server = ServerFinto(rete);
  final ingresso = IngressoFinto();
  late final archivio = Archivio(
    db,
    server.supabase,
    rete: rete,
    mappe: mappe,
    misurazione: misurazione,
  );
  late final misurazione = Misurazione(
    db,
    server.supabase,
    versioneApp: 'prova',
  );

  /// La cartella dell'app per i documenti, e quella dove "arrivano" i file.
  late final cartella = Directory.systemTemp.createTempSync('trolley-prova');
  final telefono = TelefonoFinto();
  late final documenti = CartellaDocumenti(
    db,
    telefono: telefono,
    cartellaApp: () async => Directory('${cartella.path}/app')..createSync(),
    io: () => server.supabase.auth.currentUser?.id ?? idDiProva,
  );
  late final acquisizione = AcquisizioneFinta(
    Directory('${cartella.path}/arrivi')..createSync(),
  );

  final mappe = MappeFinte();
  final guida = GuidaFinta();
  final racconti = RaccontiFinti();
  final voce = VoceFinta();
  final foto = FotoFinte();
  final posizione = PosizioneFinta();
  final mappeDelTelefono = MappeDelTelefonoFinte();
  final pagine = PagineFinte();
  late final partePubblica = PartePubblica(
    server.supabase,
    rete: rete,
    ricorda: archivio.ricordaCommunity,
  );
  late final verifica = VerificaFinta(server);
  final tasca = TelefonoInTascaFinto();
  late final fuori = FuoriDallApp(
    db,
    telefono: tasca,
    misurazione: misurazione,
  );
  final notifiche = NotificheFinte();
  late final promemoria = Promemoria(
    db,
    notifiche: notifiche,
    misurazione: misurazione,
    io: () => server.supabase.auth.currentUser?.id,
    attesa: Duration.zero,
  );

  Widget servizi(Widget figlio) => Servizi(
    db: db,
    supabase: server.supabase,
    archivio: archivio,
    misurazione: misurazione,
    ingresso: ingresso,
    rete: rete,
    documenti: documenti,
    acquisizione: acquisizione,
    mappe: mappe,
    guida: guida,
    posizione: posizione,
    mappeDelTelefono: mappeDelTelefono,
    pagine: pagine,
    partePubblica: partePubblica,
    telefono: verifica,
    promemoria: promemoria,
    fuori: fuori,
    racconti: racconti,
    voce: voce,
    foto: foto,
    child: figlio,
  );

  /// L'elenco vero delle destinazioni, letto dal file.
  static final elenco = ElencoDestinazioni.daTesto(
    File('assets/destinazioni.tsv').readAsStringSync(),
  );

  /// I confini veri dei paesi, letti dal file.
  static final confini = Confini.daByte(
    ByteData.sublistView(File('assets/confini.bin').readAsBytesSync()),
  );

  /// Monta [schermata] come la mostrerebbe l'app, con "Riduci movimento":
  /// senza animazioni infinite, e con la prova che si legge anche così.
  Future<void> monta(WidgetTester tester, Widget schermata) async {
    tester.view
      ..physicalSize = const Size(1170, 2532)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    // Il cursore di un campo col fuoco lampeggia per sempre: il test non si
    // assesterebbe mai.
    EditableText.debugDeterministicCursor = true;
    ElencoDestinazioni.usa(elenco);
    Confini.usa(confini);
    addTearDown(() => EditableText.debugDeterministicCursor = false);
    await tester.pumpWidget(
      servizi(
        AdaptiveApp(
          title: 'Trolley',
          themeMode: ThemeMode.light,
          materialLightTheme: temaMaterialChiaro,
          materialDarkTheme: temaMaterialScuro,
          cupertinoLightTheme: temaCupertinoChiaro,
          cupertinoDarkTheme: temaCupertinoScuro,
          locale: const Locale('it'),
          supportedLocales: const [Locale('it')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: schermata,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Entra come [idDiProva], col suo profilo nella copia e sul server: chi
  /// registra una spesa ne è il pagante, e serve sapere chi è.
  /// Nei test dei widget va passato il [tester], perché si parla col server.
  Future<void> accedi({WidgetTester? tester, String valuta = 'EUR'}) async {
    server.profilo = {
      'id': idDiProva,
      'nome': 'Giulia',
      'data_nascita': '1995-04-02',
      'valuta_predefinita': valuta,
      'telefono_verificato': false,
      'profilo_pubblico_attivo': false,
      'interno': false,
      'eliminato_il': null,
      'versione': 1,
    };
    Future<void> entra() async {
      await server.supabase.auth.recoverSession(
        jsonEncode({
          'access_token': 'token-finto',
          'token_type': 'bearer',
          'expires_in': 3600,
          'expires_at':
              DateTime.now()
                  .add(const Duration(days: 1))
                  .millisecondsSinceEpoch ~/
              1000,
          'refresh_token': 'rinnovo-finto',
          'user': {
            'id': idDiProva,
            'aud': 'authenticated',
            'app_metadata': <String, Object?>{},
            'user_metadata': <String, Object?>{},
            'created_at': _istante,
          },
        }),
      );
      await archivio.scaricaProfilo();
    }

    await (tester == null ? entra() : tester.runAsync(entra));
  }

  /// Gli eventi di misurazione in attesa, per nome.
  Future<List<EventoInAttesa>> eventi(WidgetTester tester) async =>
      (await tester.runAsync(() => db.select(db.eventiInAttesa).get()))!;

  Future<void> chiudi() async {
    await rete.chiudi();
    await posizione.chiudi();
    await promemoria.ferma();
    await notifiche.chiudi();
    await ingresso.controllo.close();
    await db.close();
    if (cartella.existsSync()) cartella.deleteSync(recursive: true);
  }
}

/// La verifica del telefono per finta (5.1): il codice giusto è sempre
/// `123456`; con la rete spenta dice che serve. Un numero verificato finisce
/// nella parte pubblica del server finto, come farebbe la funzione `telefono`.
class VerificaFinta implements VerificaDelTelefono {
  VerificaFinta(this.server);

  final ServerFinto server;
  static const codiceGiusto = '123456';

  /// A quali numeri si è mandato un codice.
  final mandati = <String>[];

  /// Il no da dare al prossimo invio, se il test lo vuole.
  ErroreTrolley? rifiuto;

  void _rete() {
    if (server.rete?.disponibile == false) {
      throw const ErroreTrolley(
        'Serve la connessione. Riprova quando sei online.',
        serveLaRete: true,
      );
    }
  }

  @override
  Future<bool> mandaCodice(String numero) async {
    _rete();
    if (rifiuto case final no?) throw no;
    if (server.partePubblica['telefono'] == numero) return false;
    mandati.add(numero);
    return true;
  }

  @override
  Future<void> verifica(String numero, String codice) async {
    _rete();
    if (codice != codiceGiusto) {
      throw const ErroreTrolley(
        'Il codice non è giusto. Controllalo, o chiedine un altro.',
        codice: CodiciTelefono.sbagliato,
      );
    }
    server.partePubblica['telefono'] = numero;
  }
}

/// Le pagine del sito, aperte per finta: si ricordano quali.
class PagineFinte implements PagineDelSito {
  final aperte = <PaginaDelSito>[];

  @override
  Future<bool> apri(PaginaDelSito pagina) async {
    aperte.add(pagina);
    return true;
  }

  final indirizziAperti = <Uri>[];

  @override
  Future<bool> apriIndirizzo(Uri indirizzo) async {
    indirizziAperti.add(indirizzo);
    return true;
  }
}

/// La mappa finta: i segni in fila al centro, toccabili come sulla mappa
/// vera, e un fondo che, toccato, è la mappa toccata.
class _MappaFinta extends StatefulWidget {
  const _MappaFinta({
    required this.segni,
    required this.onPronta,
    this.onTocca,
  });

  final List<SegnoMappa> segni;
  final VoidCallback onPronta;
  final VoidCallback? onTocca;

  @override
  State<_MappaFinta> createState() => _MappaFintaState();
}

class _MappaFintaState extends State<_MappaFinta> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onPronta();
    });
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: widget.onTocca,
    child: Center(
      child: Wrap(
        children: [
          for (final s in widget.segni)
            KeyedSubtree(
              key: ValueKey(s.id),
              child: SizedBox.square(dimension: s.lato, child: s.disegno),
            ),
        ],
      ),
    ),
  );
}

class _ControlloFinto implements ControlloMappa {
  _ControlloFinto(this._inquadrature);

  final List<List<Coordinate>> _inquadrature;

  @override
  Future<void> inquadra(
    List<Coordinate> punti, {
    double zoomMassimo = 16,
  }) async => _inquadrature.add(punti);

  @override
  Future<void> vai(Coordinate posto, double zoom) async =>
      _inquadrature.add([posto]);
}

/// I racconti dei luoghi senza server (CR-01): le voci e le schede che si
/// danno, e quello che si è chiesto.
class RaccontiFinti implements Racconti {
  @override
  bool disponibili = true;

  /// Le voci che ci sono intorno, dovunque si chieda.
  final luoghi = <LuogoDaRaccontare>[];

  /// Le schede già scritte sul server, per chiave.
  final scritte = <String, Racconto>{};

  /// Quelle che si scrivono quando le si chiede, per chiave.
  final daScrivere = <String, Racconto>{};

  /// Al tetto delle schede nuove.
  bool tetto = false;

  final viciniChiesti = <Coordinate>[];
  final schedeChieste = <String>[];
  final segnalazioni = <(String, MotivoSegnalazione)>[];

  @override
  Future<List<LuogoDaRaccontare>> vicini(Coordinate intorno) async {
    viciniChiesti.add(intorno);
    return luoghi;
  }

  @override
  Future<({Racconto racconto, bool nuova})> scheda(String chiave) async {
    schedeChieste.add(chiave);
    if (scritte[chiave] case final r?) return (racconto: r, nuova: false);
    if (tetto) {
      throw const ErroreTrolley(
        'Per oggi le schede nuove sono finite: domani se ne scrivono altre. '
        'Quelle già scritte si aprono lo stesso.',
        codice: codiceTettoRacconti,
      );
    }
    final r = daScrivere[chiave];
    if (r == null) {
      throw const ErroreTrolley(
        'Su questo posto Wikipedia non dice abbastanza per una scheda.',
      );
    }
    scritte[chiave] = r;
    return (racconto: r, nuova: true);
  }

  @override
  Future<void> segnala(String chiave, MotivoSegnalazione motivo) async {
    segnalazioni.add((chiave, motivo));
  }
}

/// La voce senza altoparlante: dice che cosa ha letto, e legge finché non la
/// si ferma o non si chiama [finisci].
/// Le foto del telefono, finte: il permesso si sceglie, e le anteprime sono
/// un pixel. Conta che cosa si è chiesto.
/// Il telefono della giornata in tasca, finto: tiene quello che si è
/// mostrato, e i gesti fatti dallo schermo bloccato si mettono a mano.
class TelefonoInTascaFinto implements TelefonoInTasca {
  bool puo = true;
  final mostrate = <VistaInTasca?>[];
  final luoghi = <String?>[];
  final gesti = <GestoDaFuori>[];
  final _arrivati = StreamController<void>.broadcast();
  final _tocchi = StreamController<ToccoDaFuori>.broadcast();

  /// L'ultima vista mostrata; `null` se è chiusa o non c'è mai stata.
  VistaInTasca? get ultima => mostrate.lastOrNull;

  /// Un gesto fatto dallo schermo bloccato: il telefono lo dice all'app.
  void gesto(GestoDaFuori g) {
    gesti.add(g);
    _arrivati.add(null);
  }

  /// Un pulsante fuori dall'app che la apre.
  void tocca(ToccoDaFuori t) => _tocchi.add(t);

  @override
  Future<bool> disponibile() async => puo;

  @override
  Future<bool> mostra(VistaInTasca? vista, {String? luogo}) async {
    final nuova = vista != null && ultima == null;
    mostrate.add(vista);
    luoghi.add(luogo);
    return nuova;
  }

  @override
  Future<List<GestoDaFuori>> prendiIGesti() async {
    final presi = [...gesti];
    gesti.clear();
    return presi;
  }

  @override
  Stream<void> get gestiArrivati => _arrivati.stream;

  @override
  Stream<ToccoDaFuori> get tocchi => _tocchi.stream;
}

class FotoFinte implements FotoDelTelefono {
  PermessoFoto stato = PermessoFoto.nonChiesto;

  /// Che cosa risponde il telefono quando si chiede il permesso.
  PermessoFoto risposta = PermessoFoto.tutte;
  final foto = <FotoDelViaggio>[];
  final chieste = <String>[];

  /// Un PNG di un pixel.
  static final pixel = Uint8List.fromList(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
    ),
  );

  @override
  Future<PermessoFoto> permesso() async => stato;

  @override
  Future<PermessoFoto> chiediPermesso() async {
    chieste.add('permesso');
    return stato = risposta;
  }

  @override
  Future<List<FotoDelViaggio>> scattateFra(DateTime a, DateTime b) async {
    chieste.add('scattate');
    return stato == PermessoFoto.tutte || stato == PermessoFoto.alcune
        ? List.of(foto)
        : const [];
  }

  @override
  Future<Uint8List?> anteprima(String id, {int lato = 600}) async =>
      foto.any((f) => f.id == id) ? pixel : null;
}

class VoceFinta implements Voce {
  final letti = <String>[];
  Completer<void>? _lettura;

  bool get legge => _lettura != null;

  @override
  Future<void> leggi(String testo) {
    finisci();
    letti.add(testo);
    _lettura = Completer<void>();
    return _lettura!.future;
  }

  void finisci() {
    _lettura?.complete();
    _lettura = null;
  }

  @override
  Future<void> ferma() async => finisci();
}
