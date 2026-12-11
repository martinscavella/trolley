# 01 — Modello dati

Le entità, le loro regole, e cosa si sincronizza. È il capitolo da cui dipende ogni altro: una regola scritta qui vale ovunque, una regola scritta solo in una schermata è già persa.

Convenzione: ogni entità sincronizzata ha `id` (UUID generato dal client), `creato_da`, `creato_il`, `modificato_il`, `eliminato_il`. Si cancella marcando, mai togliendo la riga — altrimenti una cancellazione fatta offline non sa come propagarsi.

Le cose che possono trovarsi in due versioni — viaggio, tappa, spesa, voce di lista, nota — hanno anche `modificato_da`: chi ha scritto l'ultima versione, per dire «di Marco, salvata alle 18:42» davanti a un conflitto. Lo scrive il server da sé, a ogni inserimento e modifica, con l'accesso di chi scrive: nessuno lo dichiara a nome di un altro. Sul telefono non serve, e non c'è: si legge dal server quando le versioni sono due.

---

## Persone

### `utente`

| Campo | Note |
|---|---|
| `email` | Unica. Le tre strade d'accesso — email, Google, Apple — portano allo stesso utente |
| `data_nascita` | Obbligatoria. Non modificabile dall'utente |
| `telefono_verificato` | Necessario per la parte pubblica. Un numero, un account |
| `valuta_predefinita` | Iniziale: EUR |
| `profilo_pubblico_attivo` | Falso di default. Si accende e si spegne solo con `attiva_profilo_pubblico` e `spegni_profilo_pubblico` (5.1): il client non lo scrive |
| `condizioni_accettate`, `condizioni_accettate_il` | Quale versione delle condizioni d'uso ha accettato accendendo il profilo pubblico, e quando (`sito/condizioni.html`) |
| `sospeso_il`, `sospensione_motivo` | La sospensione decisa da chi modera, con il motivo che la persona legge. Toglie la parte pubblica, non i dati |
| `interno` | Account del team. **Escluso da ogni metrica** |
| `gusti` | Cosa piace in viaggio, per il profilo pubblico e la ricerca (5.3): una lista chiusa — `arte`, `cibo`, `storia`, `natura`, `panorami`, `shopping`, `vita_notturna` —, le voci dell'itinerario. Mai una voce che dica una religione, la salute, l'orientamento, la politica. Si scrive solo con `scegli_gusti`; gli altri non la leggono dalla tabella |

**Invarianti**
- Sotto i 16 anni non esiste un utente.
- Sotto i 18 anni `profilo_pubblico_attivo` non può essere vero, e i collegamenti non esistono.
- `profilo_pubblico_attivo` vero richiede `telefono_verificato` vero, le condizioni accettate e nessuna sospensione.
- `telefono_verificato` lo scrive solo `telefono_conferma`, chiamata dalla funzione `telefono` con la chiave di servizio ([ADR-011](adr/011-verifica-del-telefono.md)). Il numero non sta qui: sta in `privato.telefono`.
- I gusti, le scelte dei viaggi sul profilo e il conto delle ricerche li toglie un trigger quando si scrive `eliminato_il` (5.3).
- Chi chiude l'account (U.1) lascia una **lapide**: la riga resta, con `eliminato_il` e senza `nome` né `data_nascita`, perché partecipazioni, spese e tappe nei viaggi altrui puntano a lei. L'accesso invece si cancella: la riga non dipende più da `auth.users`. `eliminato_il` lo scrive solo `chiudi_account`.
- Gli eventi di misurazione non dipendono dalla riga: chiudendo l'account cambiano `utente_id`, tutti con lo stesso id nuovo.

---

## Il viaggio

### `viaggio`

| Campo | Note |
|---|---|
| `stato` | `idea` · `definito` · `in_corso` · `chiuso` · `archiviato`. *In corso* e *chiuso* li ricava l'app dalle date finché la chiusura (4.1) non li scrive: vedi [decisioni](../decisioni/prodotto.md) |
| `destinazione_citta`, `destinazione_paese` | Servono al mappamondo e alla verifica |
| `periodo_approssimativo` | Solo allo stato idea, e nei viaggi importati, dove dice quando è cominciato. Testo nella forma in cui si legge — `agosto 2027`, `estate 2027`, `inverno 2027–28` — scelto fra mesi e stagioni, perché l'app deve sapere quando passa. Un testo che non riconosce vale come nessun periodo |
| `data_inizio`, `data_fine` | Obbligatorie dallo stato definito in poi |
| `ora_arrivo`, `ora_partenza` | Definiscono la finestra del primo e dell'ultimo giorno |
| `creatore_id` | Uno solo, sempre presente |
| `importato` | Viaggio passato inserito come ricordo (fase 4.3). Nasce con `aggiungi_viaggio_passato` e non cambia più |
| `giorni_ricordati` | Solo per un viaggio importato: quanti giorni è durato, da 1 a 365, se la persona se lo ricorda |
| `budget_importo`, `budget_valuta` | Il budget del viaggio (06, regola 12), tutti e due o nessuno; allo stato idea è il budget di massima. Lo cambia chiunque partecipi, senza due versioni. Il budget di ciascuno non è qui: sta solo sul suo telefono (`impostazione`, `budget_personale:<viaggio>`) |
| `verificato`, `verifica_per_deroga` | `verificato`: verificato per almeno uno di chi partecipa, lo scrive solo `segna_verifica` (fase 4.1). `verifica_per_deroga` la scrive solo chi gestisce il progetto. Mai dichiarati dall'app |

**Invarianti**
1. `idea` ⇒ nessun giorno, nessuna tappa, nessuna spesa, nessun documento.
2. `definito` e oltre ⇒ `data_inizio`, `data_fine`, `ora_arrivo`, `ora_partenza` tutte presenti; per un viaggio importato no, ma deve dire quando, con il periodo o con le date.
3. Esiste sempre esattamente **un** creatore attivo. Se il creatore esce, deve prima passare il ruolo.
4. `importato` ⇒ `stato = chiuso` e `verificato = falso`, sempre.
5. `verifica_per_deroga` vero ⇒ escluso da ogni metrica.
6. Un viaggio nasce `idea` o `definito`; nasce `chiuso` solo se è importato. Gli altri stati si diventano dopo.

### `giorno`

Generato quando il viaggio diventa definito, uno per data.

I giorni li calcola l'app e **si scrivono insieme alle date, in una transazione**: `crea_viaggio`, `programma_viaggio`, `torna_idea`. Così un viaggio definito non resta mai senza giorni. Un giorno che esce dalle date — perché si spostano, o perché si torna a idea — **si marca, non si cancella**: se le date tornano a comprenderlo ritorna la stessa riga, con quello che vi è agganciato.

| Campo | Note |
|---|---|
| `data` | |
| `finestra_inizio`, `finestra_fine` | Primo giorno: da `ora_arrivo`. Ultimo: fino a `ora_partenza`. In mezzo: giornata intera |

La capienza di un giorno è `finestra_fine − finestra_inizio`. **Non tiene conto degli spostamenti fra una tappa e l'altra**: è una semplificazione dichiarata, non una svista.

### `tappa`

| Campo | Note |
|---|---|
| `giorno_id`, `ordine` | |
| `titolo`, `luogo_nome`, `lat`, `lon` | Senza coordinate la tappa esiste ma non compare sulla mappa |
| `place_id`, `coordinate_il` | Il posto cercato con Google ([ADR-014](adr/014-google-maps-platform.md)): il `place_id` si tiene per sempre, le coordinate al massimo 30 giorni da `coordinate_il`. Le rinnova la funzione `mappe` quando un telefono aggiorna la copia (`coordinate_da_rinnovare`, `rinnova_coordinate`), senza fare una versione nuova; se nessuno le rinnova, `privato.scadi_coordinate_google` le toglie di notte e il `place_id` resta (migrazione `rinnovo_coordinate`). Di un posto di Google non si tengono nome né indirizzo: `luogo_nome` resta per i posti di prima, da OpenStreetMap (migrazione `posto_da_google`) |
| `mezzo` | Come ci si arriva dalla tappa prima dello stesso giorno: `a_piedi`, `bici`, `mezzi`, `auto`, `monopattino`, `taxi`; vuoto è «Come ci vai?» (CR-07, [ADR-015](adr/015-i-tragitti.md); migrazione `mezzo_della_tappa`). Della tappa e non di una tabella dei tragitti: spostando la tappa la segue. I tempi non si tengono: la giornata li stima, Google li dice quando si apre il tragitto |
| `durata_stimata_min` | Precompilata, sempre modificabile |
| `ora_inizio` | Sul server resta facoltativo; l'app la scrive sempre, proposta (04, regola 19). Una tappa che non ce l'ha — da prima del 26 ottobre 2026, o incollata senza ora — si mette in fila da sola sulla linea del tempo (`dominio/orari.dart`) |
| `stato` | `da_fare` · `completata` · `saltata` |
| `marcata_il`, `marcata_durante_il_viaggio` | Il secondo è ciò che conta per la verifica |

**Invarianti**: la somma delle `durata_stimata_min` delle tappe di un giorno non supera la capienza di quel giorno; due tappe dello stesso giorno non si sovrappongono, e ognuna sta dentro la finestra del giorno (04, «Gli orari»). Sono le regole dell'app che **rifiutano** un inserimento, e le fa rispettare l'app: il server no. Una tappa arrivata senza rete che le rompe entra con `eccedente`, e la giornata la mostra in rosso.

### `partecipazione`

| Campo | Note |
|---|---|
| `viaggio_id`, `utente_id` | |
| `ruolo` | `creatore` · `partecipante` |
| `stato` | `invitato` · `attivo` · `uscito` · `rimosso` |
| `verificato` | Se il viaggio chiuso è verificato **per questa persona**; vuoto finché non si è chiuso per lei. Lo calcola il telefono (`dominio/verifica.dart`) e lo scrive `segna_verifica`, una volta: il server rifiuta un sì senza `sul_posto_il` o deroga (fase 4.1) |
| `sul_posto_il` | Quando il suo telefono l'ha trovato nella città o nel paese della meta, mentre il viaggio era in corso: una delle tre condizioni della verifica, **di ciascuno** (02, regola 9). Mai dove. La scrive solo `segna_sul_posto`, una volta (fase 3.4) |
| `invito_id` | Il link con cui è entrata, l'ultima volta: togliere la persona ritira quello, e quelli che ha creato lei (CR-12, 11 dicembre 2026). Vuoto per chi ha creato il viaggio e per chi è entrato prima: per loro, togliere ritira tutti i link |
| `tolto_il` | Quando è stata tolta. Rientra solo con un link creato dopo, da chi è responsabile adesso |

**Invarianti**
- Solo il creatore può portare un `attivo` a `rimosso`, e mai se stesso.
- Chi passa a `uscito` o `rimosso` **non perde i propri contributi**: spese, tappe e voci restano attribuite a lui, e i compagni ne vedono ancora il nome.
- Il creatore passa a `uscito` solo dopo aver passato il ruolo. Passarlo cambia anche `viaggio.creatore_id`; `viaggio.creato_da`, chi l'ha creato davvero, non cambia mai.
- La partecipazione non si scrive dall'app: la cambiano solo le funzioni del server, una per gesto — `accetta_invito`, `esci_dal_viaggio`, `rimuovi_partecipante`, `passa_il_ruolo`, `segna_sul_posto`, `segna_verifica`.
- Lo stato `chiuso` del viaggio lo scrive solo `chiudi_viaggio`, e non si toglie: prima della fine solo chi è responsabile, dal giorno dopo chiunque (fase 4.1).
- Nell'app il ruolo `creatore` si chiama «responsabile del viaggio» ([decisioni](../decisioni/prodotto.md)).

### `invito`

`viaggio_id`, `token`, `creato_da`, `eliminato_il`. Il token è un link, non una credenziale: chi lo riceve entra, e chi invita lo sa. Ogni invito è un link nuovo; quelli con `eliminato_il` vuoto sono gli **inviti in sospeso**, e qualunque partecipante può ritirarli.

**Invarianti**
- Rimuovere qualcuno ritira tutti gli inviti ancora validi del viaggio.
- Chi è `rimosso` rientra solo con un invito valido creato dal creatore attuale: per quanto detto sopra, è per forza uno creato dopo la rimozione. Chi è `uscito` rientra con qualunque invito valido.
- In un viaggio importato non si invita nessuno: è di chi l'ha aggiunto.

---

## Spese

### `spesa`

| Campo | Note |
|---|---|
| `importo`, `valuta` | L'importo nella valuta originale è **il dato vero**, e non cambia mai |
| `tasso_usato`, `tasso_al` | Il tasso applicato e quando è stato recuperato. Si conserva perché una conversione senza la sua data è una bugia |
| `pagante_id` | Qualcuno del viaggio, anche se ne è uscito |
| `data`, `descrizione` | |
| `rimborso` | Un rimborso che chiude un saldo: pagato da chi dà i soldi, tutto per chi li riceve. Il totale del viaggio lo lascia fuori |

### `spesa_quota`

`spesa_id`, `utente_id`, `quota`, nella valuta della spesa. In un viaggio con un solo partecipante non esistono quote: la spesa si registra e basta, e nessuna schermata parla di dividere. La quota è di qualcuno del viaggio, come il pagante. Spesa e quote si scrivono insieme o niente: `registra_spesa` (il gesto della coda, rimandabile senza duplicare) e `cambia_spesa` (con la versione della spesa, che vale anche per le sue quote). Che le quote facciano l'importo lo controlla l'app. Una spesa senza quote — registrata prima della divisione — vale in parti uguali fra chi era nel viaggio quando è stata registrata.

---

## Liste, documenti, ricordo

### `voce_lista`

`viaggio_id`, `testo` (al massimo 200 caratteri), `quantita` (da 1 a 99: cinque magliette sono una voce), `tipo` (`viaggio` · `personale`), `proprietario_id`, `assegnato_a`, `spuntata`, `lasciata_da`.

`lasciata_da` è chi la portava quando ha lasciato il viaggio: serve all'avviso delle voci tornate libere (05, casi limite). La scrive solo il server, e si vuota da sé quando qualcuno prende la voce.

**Invarianti**
- Una voce `personale` è visibile **solo** al suo proprietario. Non sincronizza verso gli altri partecipanti, nemmeno verso il creatore.
- Una voce `personale` non si assegna a nessuno; una del viaggio si assegna solo a chi **è nel viaggio adesso**. Chi esce o viene tolto lascia libere le voci che portava, nella stessa operazione (`esci_dal_viaggio`, `rimuovi_partecipante`).
- Di una voce si cambiano testo, quante, assegnatario e spunta, e la si toglie. Non cambiano mai proprietario, lista né viaggio: una voce del viaggio diventata personale sparirebbe agli altri senza che la loro copia lo sappia. **Spostarla** da una lista all'altra è toglierla e farne nascere una nuova nell'altra, insieme o niente (`sposta_voce`): chi aveva la vecchia la vede togliere.

### `nota`

`viaggio_id`, `testo` (fino a ventimila caratteri), `origine` (`incollata` · `scritta`), `creato_da`.

La risposta di un assistente incollata nell'app si salva qui **prima** di provare a leggerla, così resta anche quando non si capisce ([04](../prodotto/04-itinerario.md), regola 11). La vedono e la cambiano i partecipanti, come le tappe che ne nascono; non cambia mai viaggio né origine. Le note scritte a mano ([02](../prodotto/02-il-viaggio.md), regola 2) useranno la stessa tabella ([ADR-010](adr/010-itinerario-incollato.md)).

### `documento` — locale, mai sincronizzato

| Campo | Note |
|---|---|
| `viaggio_id`, `giorno_id` | Nessun giorno: serve per tutto il viaggio. Un giorno uscito dalle date vale come nessuno |
| `ora` | Opzionale, solo con un giorno |
| `nome` | Lo sceglie la persona; non entra mai in un evento |
| `percorso_locale` | **Relativo** alla cartella dell'app, mai assoluto |
| `formato` | `pdf` · `immagine` |
| `pagine` | Per un PDF |
| `sorgente` | `scansione` · `foto` · `file` |
| `proprietario_id`, `creato_il` | |

**Invariante**: nessun percorso di codice invia questa entità o il file a cui punta. Non ha `id` condiviso perché non esiste per nessun altro.

### `traguardo` e `luogo_visitato`

`traguardo`: `utente_id`, `tipo`, `viaggio_id`, `preso_il`. Uno per tipo e per persona, con il viaggio che l'ha dato. Assegnato solo da viaggi verificati per chi lo prende: lo scrive `prendi_traguardi`, e lo legge solo chi l'ha preso. Quali tipi esistono lo dice l'app (`dominio/traguardi.dart`, fase 4.1).
`luogo_visitato`: `utente_id`, `paese`, `citta`, `prima_volta_il`. Alimentato da **qualunque** viaggio chiuso, importati compresi — è il ricordo, non il merito.

---

## Configurazione

### `configurazione`

`chiave`, `valore` (JSON), `aggiornata_il`. Quello che deve cambiare senza un rilascio: `modelli_suggeriti`, l'elenco dei modelli da consigliare per l'itinerario ([ADR-010](adr/010-itinerario-incollato.md)); `tetto_mappe`, quante chiamate di ogni tipo per persona, viaggio e giorno ([ADR-006](adr/006-mappe-e-percorsi.md)); `parte_pubblica`, `"chiusa"`, `"aperta"` o `"chiusa_ai_nuovi"` (5.1: chiusa nell'ondata 1, chiusa ai nuovi quando le segnalazioni sono troppe; gli account interni la vedono sempre); `tetto_telefono`, i codici SMS e i tentativi al giorno ([ADR-011](adr/011-verifica-del-telefono.md)); `contatto_moderazione`, l'indirizzo che l'app mostra a chi segnala o è sospeso; `tetto_ricerca`, quante ricerche di viaggiatori al giorno per persona (5.3); `tetto_messaggi`, quanti messaggi al giorno per persona (5.4, 500). La legge chi ha un accesso, la scrive solo chi gestisce il progetto.

### `consumo_mappe` — solo sul server, nello schema privato

`utente_id`, `viaggio_id`, `giorno`, `riquadri`, `ricerche`, `percorsi`. Il conto del tetto delle mappe (U.2): lo scrive solo `consuma_mappe`, il client non lo legge. Si toglie dopo una settimana, e con il viaggio. Non ha copia sul telefono.

### `telefono` e `tentativo_telefono` — solo sul server, nello schema privato

`telefono`: `utente_id`, `numero` (unico, `+393471234567`), `verificato_il`. Un numero, un account: l'unicità la garantisce il database. Lo scrive solo `telefono_conferma`; la persona lo legge con `la_mia_parte_pubblica`, e chiudendo l'account si cancella.

`tentativo_telefono`: `giorno`, `utente_id`, `numero`, `invii`, `controlli`. Il conto del tetto della verifica; si toglie dopo una settimana.

### `fuori_dal_profilo` e `ricerca_viaggiatori` — solo sul server, nello schema privato

`fuori_dal_profilo`: `utente_id`, `viaggio_id`. I viaggi che una persona ha tolto dal suo profilo pubblico (5.3; 5.2, M3). Non lo leggono nemmeno i compagni di quel viaggio: si scrive con `mostra_sul_profilo`, si legge con `il_mio_profilo_pubblico`.

`ricerca_viaggiatori`: `utente_id`, `giorno`, `quante`. Il conto del tetto delle ricerche (`tetto_ricerca`, 60 al giorno): quante, mai che cosa. Si toglie dopo una settimana.

### `conversazione_tolta` — solo sul server, nello schema privato

`utente_id`, `altro_id`, `fino_al`. Fino a quando una persona non vede più la conversazione con un'altra: ha tolto il collegamento, o la conversazione rimasta (5.4, P6). I messaggi scritti prima di `fino_al` per lei non ci sono più; quelli che nessuno dei due vede più si cancellano.

---

## Parte pubblica

| Entità | Campi |
|---|---|
| `collegamento` | `id`, `da_utente` (chi ha chiesto per ultimo), `a_utente`, `stato` (`richiesto` · `accettato` · `rifiutato`), `messaggio` (quello della richiesta, al più 200 caratteri: solo finché è `richiesto`), `chiesto_il`, `risposto_il`. Uno per coppia, in qualunque verso. Si scrive con `chiedi_collegamento`, `rispondi`, `ritira_richiesta`, `togli_collegamento`; si legge con `i_miei_collegamenti` e nel `collegamento` di `profilo_pubblico` (5.4) |
| `messaggio` | `id` (nato sul telefono), `da_utente`, `a_utente`, `testo` (1–1000 caratteri; vuoto quando chi modera l'ha tolto), `scritto_il`, `letto_il` (solo per dire a chi riceve che cosa è da leggere), `tolto_il`. Non porta il collegamento: la conversazione è fra due persone, e sopravvive al collegamento tolto (P6). Si scrive con `scrivi`, solo fra collegati che si vedono; si legge con `conversazione` e `i_miei_messaggi` |
| `blocco` | `da_utente`, `a_utente`, `creato_il`. Effetto **bidirezionale** (`privato.si_bloccano`). Si scrive con `blocca` e `sblocca`, che toglie la riga; si legge solo chi si è bloccato (`persone_bloccate`), mai chi ci ha bloccato. Chiudendo l'account si tolgono quelli nei due versi |
| `segnalazione` | `id` (nato sul telefono), `da_utente`, `a_utente` (chi è segnalato), `tipo_oggetto` (`profilo` · `messaggio`), `oggetto_id`, `motivo` (`molestie` · `falso` · `inappropriato` · `minore` · `altro`), `nota`, `contenuto` (com'era quando è stato segnalato), `stato` (`ricevuta` · `gestita`), `esito` (`nessuna_azione` · `contenuto_rimosso` · `profilo_sospeso`), `nota_moderazione`, `misurata`, `creata_il`, `gestita_il`. Si scrive con `segnala`, si legge con `le_mie_segnalazioni` (senza il contenuto né la nota di chi modera); la gestisce lo schema `moderazione` ([moderazione](../sicurezza/moderazione.md)) |
| `presenza_citta` | `utente_id` (la chiave: una presenza alla volta, C7), `viaggio_id`, `citta`, `paese`, `attiva_fino` (l'ultimo giorno del viaggio). Mai coordinate, mai storico, nessun «da quando». Si accende con `accendi_presenza`, solo con `partecipazione.sul_posto_il` di quel viaggio (C1); si legge con `chi_ce_in_citta`, che non prende la città (C5), e `attiva_fino` lo legge solo la persona (C2). Si spegne con `spegni_presenza`, e da sola: i trigger la tolgono quando cambiano la meta o le date, il viaggio si chiude, la persona esce o spegne il profilo (C4); le scadute non si leggono e si cancellano ogni ora (5.5) |

**Invarianti**
- Un viaggio con stato diverso da `chiuso` non è raggiungibile da nessuna query della parte pubblica.
- `presenza_citta` si cancella alla fine del viaggio. Non si archivia: si cancella. Vale solo per un viaggio in corso con una città, e si vede solo fra chi l'ha accesa nella stessa città.
- Un `blocco` rende invisibili entrambi all'altro, in ricerca, profili e messaggi.
- Si segnala un profilo solo se è, o è stato, nella parte pubblica (ha accettato le condizioni d'uso): spegnerlo non fa sfuggire. Un messaggio si segnala solo se lo si è ricevuto, in una conversazione che si vede.
- Si scrive solo a un collegamento `accettato`, finché vi vedete. Una conversazione finita resta a chi non l'ha tolta, senza poter scrivere.

---

## Dove vive ogni entità

Il server è l'autorità. In locale c'è una **copia di lettura**, una **coda** per quattro gesti, e i documenti che non sono una copia di niente.

| Entità | Copia locale | Scrivibile offline |
|---|---|---|
| `utente`, `partecipazione` | ✅ | ❌ |
| `viaggio`, `giorno` | ✅ tutti i viaggi; i giorni di quelli non finiti, e dei finiti una volta aperti | ❌ |
| `tappa` | ✅ tutto il viaggio, come i giorni (fase 3.3: [02](02-sincronizzazione-e-offline.md)) | ✅ **aggiungere** e **marcare**. Modificare no |
| `spesa` | ✅ | ✅ **registrare**. Modificare no |
| `spesa_quota` | ✅ | ❌ |
| `voce_lista` tipo `viaggio` | ✅ | ✅ **spuntare**. Modificare il testo no |
| `voce_lista` tipo `personale` | ✅ | ✅ **spuntare** |
| `nota` | ✅ | ❌ |
| `documento` | **non è una copia: esiste solo qui** | ✅ sempre, per definizione |
| `tasso_cambio` (ultimo noto) | ✅ | — sola lettura |
| `configurazione` | ✅ | — sola lettura |
| `traguardo`, `luogo_visitato` | ✅ | ❌ |
| parte pubblica | ❌ richiede rete | ❌ |
| `evento` di misurazione | coda locale | ✅ accodato |

**La colonna che conta è la seconda.** Quattro gesti, tutti aggiunte o cambi di stato ripetibili: è la ragione per cui non serve nessuna macchina dei conflitti offline. Se in beta **H4** dicesse che le persone provano a fare offline cose che qui non si possono fare, questa colonna si allarga — e solo allora si paga il prezzo che oggi si è evitato.
