/// Misurazione (07-misurazione.md): l'unica verifica rimasta delle ipotesi.
///
/// Regole che questo file fa rispettare:
/// - gli eventi si scrivono in locale e partono a lotti quando c'è rete, con
///   l'orario in cui sono avvenuti;
/// - sono idempotenti: l'id nasce qui, e un lotto che riparte non duplica;
/// - se la persona ha rifiutato, **non si scrivono affatto**.
///
/// Azioni, mai contenuti: nelle proprietà non vanno testi, nomi di documenti,
/// coordinate. Chi aggiunge un evento lo aggiunge anche alla tabella di 07.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../dati/database.dart';

/// I nomi degli eventi, uno per riga della tabella di 07-misurazione.md.
abstract final class Eventi {
  static const invitoCreato = 'invito_creato';
  static const installazioneDaInvito = 'installazione_da_invito';
  static const viaggioCorrettoAperto = 'viaggio_corretto_aperto';
  static const viaggioCreato = 'viaggio_creato';
  static const ideaDefinita = 'idea_definita';
  static const primoElementoAggiunto = 'primo_elemento_aggiunto';
  static const funzioneUsataNelViaggio = 'funzione_usata_nel_viaggio';
  static const primoContributoInvitato = 'primo_contributo_invitato';
  static const tappaMarcata = 'tappa_marcata';
  static const aperturaSenzaRete = 'apertura_senza_rete';
  static const promptEsportato = 'prompt_esportato';
  static const incollatoRiuscito = 'incollato_riuscito';
  static const incollatoNonInterpretato = 'incollato_non_interpretato';
  static const conflittoMostrato = 'conflitto_mostrato';
  static const conflittoRisolto = 'conflitto_risolto';
  static const consumoMappe = 'consumo_mappe';
  static const viaggioPreparato = 'viaggio_preparato';
  static const permessoPosizione = 'permesso_posizione';
  static const viaggioChiuso = 'viaggio_chiuso';
  static const passaportoCompilato = 'passaporto_compilato';
  static const datiEsportati = 'dati_esportati';

  /// Lo scrive il server, in chiudi_account: dopo, il telefono non ha più
  /// nessuno a nome di cui mandarlo.
  static const accountChiuso = 'account_chiuso';

  // La parte pubblica e la sua sicurezza (5.1).
  static const telefonoVerificato = 'telefono_verificato';
  static const profiloPubblicoAttivato = 'profilo_pubblico_attivato';
  static const profiloPubblicoSpento = 'profilo_pubblico_spento';

  /// `da`: `segnalazione` (con «Blocca anche»), `profilo` (5.3),
  /// `messaggio` (5.4).
  static const personaBloccata = 'persona_bloccata';
  static const personaSbloccata = 'persona_sbloccata';

  /// La ricerca (5.3): `criteri` — `meta`, `gusti` o `entrambi`, mai quali
  /// — e `risultati`, quanti. Quante ricerche finiscono vuote dice se la
  /// community è abbastanza fitta da trovarsi (H7).
  static const viaggiatoriCercati = 'viaggiatori_cercati';

  /// I collegamenti (5.4): chi chiede, e chi accetta — anche chiedendo a chi
  /// aveva già chiesto. `compagni`: se l'altro è, o è stato, in un viaggio
  /// con chi chiede o accetta (lo sa la copia sul telefono). Mai chi: H7
  /// conta i collegamenti fra chi non si conosceva.
  static const collegamentoRichiesto = 'collegamento_richiesto';
  static const collegamentoAccettato = 'collegamento_accettato';

  /// Chi c'è in città (5.5): accenderla, con quanti altri c'erano in quel
  /// momento (H7: se la community è abbastanza fitta da incontrarsi), e
  /// spegnerla a mano. Mai la città, mai il viaggio, mai chi (C5).
  static const presenzaAttivata = 'presenza_attivata';
  static const presenzaSpenta = 'presenza_spenta';

  /// I promemoria (14): che cosa si risponde al permesso — `esito`
  /// `concesso`, `negato` o `non_ora`, e `da` `viaggio` o `impostazioni` —;
  /// quali tipi si spengono e si riaccendono (`tipo`, `accesa`); quante
  /// arrivano e quante si toccano, per `tipo`. Mai che cosa dicevano.
  static const permessoNotifiche = 'permesso_notifiche';
  static const notificaImpostata = 'notifica_impostata';
  static const notificaArrivata = 'notifica_arrivata';
  static const notificaAperta = 'notifica_aperta';

  /// Le scrive il server, in segnala e quando chi modera la gestisce: le ore
  /// fra le due sono quelle vere (07, sostenibilità della moderazione).
  static const segnalazioneRicevuta = 'segnalazione_ricevuta';
  static const segnalazioneGestita = 'segnalazione_gestita';

  /// Una tappa che non sta dove la si voleva (04, «Gli orari»): perché, e che
  /// cosa si è scelto. Se la regola fa rinunciare ad aggiungere, H2 lo deve
  /// sapere.
  static const tappaNonEntrata = 'tappa_non_entrata';

  /// Un viaggio eliminato da chi ci era rimasto solo (02, regola 13): H2 e H5
  /// devono poter togliere i viaggi creati e poi buttati.
  static const viaggioEliminato = 'viaggio_eliminato';

  /// Un budget messo, cambiato o tolto, del viaggio o di sé (06, regole
  /// 12–17), e in che stato era il viaggio: H5. Mai l'importo.
  static const budgetImpostato = 'budget_impostato';

  /// Una nota scritta a mano nel viaggio (tela, 139–140), e in che stato era
  /// il viaggio: dice se le note servono, e quando. Mai il testo.
  static const notaScritta = 'nota_scritta';

  /// Una tappa saltata, o da saltare, rimandata a più tardi oggi, a domani o
  /// a un altro giorno (04, regole 31–33): se le tappe saltate tornano nel
  /// programma o si perdono. Mai la tappa, mai l'ora.
  static const tappaRimandata = 'tappa_rimandata';

  /// Le coordinate di Google rinnovate aggiornando la copia (ADR-014):
  /// quante tappe, e quanti posti Google non ha saputo dire. Si pagano: è il
  /// numero che dice quanto costa tenere le coordinate. Mai quali tappe, mai
  /// dove.
  static const coordinateRinnovate = 'coordinate_rinnovate';

  /// Un tragitto sistemato dal suo foglio (CR-07; 04, regole 34–36): il
  /// mezzo scelto, o la tappa dopo spostata per arrivarci; da dove, e se
  /// prima ci si stava. Dice se i mezzi si scelgono, e se l'avviso serve.
  /// Mai le tappe, mai dove.
  static const tragittoSistemato = 'tragitto_sistemato';
  static const partitoDaAdesso = 'partito_da_adesso';
  static const vistaMappaScelta = 'vista_mappa_scelta';
  static const quiVicinoCercato = 'qui_vicino_cercato';
  static const localeVicinoScelto = 'locale_vicino_scelto';

  /// Gli orari delle tappe dei prossimi sette giorni chiesti a Google, e
  /// quante trovano chiuso (CR-03, passo 2).
  static const orariControllati = 'orari_controllati';

  /// Una tappa chiusa a quell'ora spostata con una proposta (CR-03, passo 2).
  static const tappaSpostataQuandoAperta = 'tappa_spostata_quando_aperta';

  /// «Raccontamelo» (CR-01): da dove, e com'è andata — letto dal telefono,
  /// già scritto, scritto ora, fermato dal tetto, senza rete, non riuscito.
  static const raccontoAperto = 'racconto_aperto';
  static const raccontoAscoltato = 'racconto_ascoltato';
  static const raccontoSegnalato = 'racconto_segnalato';

  /// Quando «Sei vicino al …» si vede in «Adesso»: una volta per luogo.
  static const raccontoProposto = 'racconto_proposto';
  static const percorsoCoiMezzi = 'percorso_coi_mezzi';
  static const tragittoChiesto = 'tragitto_chiesto';
  static const appDelMezzoAperta = 'app_del_mezzo_aperta';
  static const passiDeiMezziAperti = 'passi_dei_mezzi_aperti';

  /// Il viaggio raccontato (CR-08): da dove si apre, fin dove lo si guarda,
  /// le foto scelte (quante, mai quali), la condivisione e il permesso alle
  /// foto.
  static const raccontoViaggioAperto = 'racconto_viaggio_aperto';
  static const raccontoViaggioVisto = 'racconto_viaggio_visto';
  static const momentiScelti = 'momenti_scelti';
  static const raccontoViaggioCondiviso = 'racconto_viaggio_condiviso';
  static const permessoFoto = 'permesso_foto';

  /// Fuori dall'app (tela, 203–210).
  static const giornataInTascaAvviata = 'giornata_in_tasca_avviata';
  static const giornataInTascaImpostata = 'giornata_in_tasca_impostata';
  static const toccatoDaFuori = 'toccato_da_fuori';
}

class Misurazione {
  Misurazione(this._db, this._supabase, {required this.versioneApp});

  final DatabaseLocale _db;
  final SupabaseClient _supabase;
  final String versioneApp;

  /// Come in Archivio: `rest`, perché applica le opzioni del client.
  PostgrestClient get _server => _supabase.rest;

  static const _chiaveAttiva = 'misurazione_attiva';
  static const _dimensioneLotto = 200;

  Future<bool> get attiva async {
    final riga = await (_db.select(
      _db.impostazioni,
    )..where((i) => i.chiave.equals(_chiaveAttiva))).getSingleOrNull();
    return riga?.valore != 'no';
  }

  /// Rifiutare non toglie nessuna funzione. Gli eventi non ancora partiti si
  /// buttano: la scelta vale anche per ciò che è successo prima di farla.
  Future<void> imposta({required bool attiva}) async {
    await _db.transaction(() async {
      await _db
          .into(_db.impostazioni)
          .insertOnConflictUpdate(
            ImpostazioniCompanion.insert(
              chiave: _chiaveAttiva,
              valore: attiva ? 'si' : 'no',
            ),
          );
      if (!attiva) await _db.delete(_db.eventiInAttesa).go();
    });
  }

  Future<void> registra(
    String nome, [
    Map<String, Object?> proprieta = const {},
  ]) async {
    if (!await attiva) return;
    await _db
        .into(_db.eventiInAttesa)
        .insert(
          EventiInAttesaCompanion.insert(
            id: const Uuid().v4(),
            nome: nome,
            proprieta: jsonEncode(proprieta),
            avvenutoIl: DateTime.now().toUtc(),
          ),
        );
  }

  /// Registra [nome] una volta sola per [chiave] su questo telefono: gli
  /// eventi "primo…" non devono contarsi due volte se la persona toglie e
  /// rimette.
  Future<void> registraUnaVolta(
    String chiave,
    String nome, [
    Map<String, Object?> proprieta = const {},
  ]) async {
    final segno = 'evento:$chiave';
    final gia = await (_db.select(
      _db.impostazioni,
    )..where((i) => i.chiave.equals(segno))).getSingleOrNull();
    if (gia != null) return;
    await _db
        .into(_db.impostazioni)
        .insert(
          ImpostazioniCompanion.insert(
            chiave: segno,
            valore: DateTime.now().toUtc().toIso8601String(),
          ),
        );
    await registra(nome, proprieta);
  }

  /// Manda quello che c'è in attesa. Senza rete o senza profilo non fa niente e
  /// riproverà la volta dopo: un evento che non parte oggi parte domani.
  Future<void> invia() async {
    if (_supabase.auth.currentUser == null) return;
    try {
      while (true) {
        final lotto =
            await (_db.select(_db.eventiInAttesa)
                  ..orderBy([(e) => OrderingTerm.asc(e.avvenutoIl)])
                  ..limit(_dimensioneLotto))
                .get();
        if (lotto.isEmpty) return;

        await _server
            .from('evento')
            .upsert(
              [
                for (final e in lotto)
                  {
                    'id': e.id,
                    'nome': e.nome,
                    'proprieta': jsonDecode(e.proprieta),
                    'avvenuto_il': e.avvenutoIl.toUtc().toIso8601String(),
                    'versione_app': versioneApp,
                  },
              ],
              onConflict: 'id',
              ignoreDuplicates: true,
            );

        await (_db.delete(
          _db.eventiInAttesa,
        )..where((e) => e.id.isIn(lotto.map((e) => e.id)))).go();
      }
    } on Object {
      // Rete assente o profilo non ancora creato: gli eventi restano in coda.
    }
  }
}
