# 06 — Privacy e conformità

Trolley tratta **documenti d'identità** e **dati che rivelano gli spostamenti di persone fisiche**, e mette in contatto **sconosciuti**. Sono le tre cose che alzano di più il profilo di rischio, e messe insieme non si compensano: questo capitolo non è una formalità di fine progetto.

> Le scelte qui descritte sono ragionate, non certificate. Prima di aprire fuori dal team vanno **confermate da un avvocato**: è il punto del progetto in cui quella spesa si ripaga da sola.

---

## Cosa si tratta, e dove sta

| Dato | Dove | Nota |
|---|---|---|
| Email, data di nascita | Server | Necessari per l'account e per l'età |
| Numero di telefono | Server, schema privato | Solo per chi attiva la parte pubblica. Lo verifica Twilio con un codice SMS, attraverso la nostra funzione `telefono` ([ADR-011](adr/011-verifica-del-telefono.md)); non lo legge nessun altro, e chiudendo l'account si cancella |
| Blocchi e segnalazioni | Server | Chi blocca chi lo sa solo chi blocca; chi segnala chi lo sa solo chi modera. La segnalazione conserva il contenuto segnalato com'era (5.1) |
| Collegamenti e messaggi | Server | Li leggono solo le due persone, dalle funzioni del server; chi modera solo un messaggio segnalato, nella sua fotografia. Non restano sul telefono (5.4) |
| Viaggi, tappe, spese, liste | Server | Rivelano dove una persona è stata e con chi |
| **Documenti d'identità e biglietti** | **Solo telefono** | Non esiste un endpoint che li accetti |
| **Foto del telefono, per i momenti del racconto** | **Solo telefono** | Con il permesso alle foto (chiesto solo da «Aggiungi le tue foto», CR-08) il telefono legge di ogni foto dei giorni del viaggio solo quando e dove è stata scattata, per proporre quelle vicino alle tappe, e ne mostra l'anteprima. Non le copia e non le manda: della scelta tiene solo gli identificativi del sistema, nelle impostazioni del telefono. L'immagine del racconto la condivide la persona, dal foglio del telefono, con dentro solo le foto che ha scelto |
| **Posizione durante la navigazione** | **Solo telefono** | Mentre la guida è accesa, dopo «Portami», il Navigation SDK la manda a Google dal telefono, precisa e di continuo (ADR-014); mai a noi. Si chiede «mentre si usa l'app»: la guida continua a schermo spento finché è accesa (iOS lo mostra), altrimenti mai in sottofondo. Le condizioni della guida di Google si accettano alla prima guida (per la revisione, 32) |
| Posizione per i mezzi e per «Qui vicino» | Passa dal server, non resta | Arrotondata a circa 100 m sul telefono e di nuovo nella funzione `mappe`, va a Google per un percorso coi mezzi pubblici (CR-07) o per i locali intorno (CR-03), e torna. Non si scrive nel database né nei registri: arriva nel corpo della richiesta |
| **Posizione per la verifica** | **Solo telefono** | Il confronto con la meta lo fa il telefono, con l'elenco delle destinazioni che ha dentro (ADR-005): nessun fornitore la vede. Al server arriva solo il sì, con il momento (`partecipazione.sul_posto_il`), una volta per viaggio. Si guarda solo mentre il viaggio è in corso, e solo finché non si è trovato il sì |
| **La giornata sullo schermo bloccato** | **Solo telefono** | La live activity di «Adesso» (CR-13, [ADR-017](adr/017-fuori-dall-app.md)) mostra a schermo bloccato titolo e ora della tappa, quanto manca, la fermata dove scendere: si vede senza sbloccare, e si spegne dal profilo. Un «Fatta» toccato da lì legge la posizione una volta, sul telefono, per il «sul posto», e il gesto aspetta nel gruppo dell'app finché l'app lo mette in coda. Niente passa da Apple: senza push la live activity la scrive solo il telefono |
| Presenza in città | Server | Ricavata dalla destinazione del viaggio, non dalla posizione rilevata; si accende solo con il «sul posto» del telefono, che usa per un fine nuovo un dato raccolto per la verifica (domanda C-2). Cancellata a fine viaggio, e prima se cambiano meta o date. Non resta sul telefono (5.5) |
| Eventi di misurazione | Server | Azioni, mai contenuti |

**La riga che vale più di tutte le altre**: l'architettura è fatta in modo che i dati più delicati non ci arrivino proprio. Non è una promessa di buona condotta, è un'assenza di strada.

---

## Età

- **16 anni** per l'account. Il GDPR fissa il consenso autonomo per i servizi online a 16, lasciando agli Stati la facoltà di scendere fino a 13 — l'Italia è a 14. Tenere 16 evita la logica per paese e non costa niente su un pubblico di adulti.
- **18 anni** per profilo pubblico, matching e messaggi.
- Data di nascita raccolta alla registrazione, **non modificabile dalla persona**.
- Dichiarazione, non verifica documentale: è la misura proporzionata.
- **Nessuna pubblicità profilata**, a nessuna età.

---

## Conservazione

| Dato | Per quanto |
|---|---|
| Viaggi, anche chiusi | **Finché la persona non li cancella.** Nessuna cancellazione automatica |
| Presenza in città | Fino alla fine del viaggio, poi cancellata. Le copie di sicurezza del database la terrebbero per il loro periodo: oggi il progetto è sul piano gratuito di Supabase, che non ne fa; sul piano Pro sono sette giorni, e va detto nell'informativa |
| Segnalazioni e contenuti segnalati | Il tempo necessario a gestirle, più il periodo utile a difendersi da una contestazione: il periodo è da fissare con l'avvocato, e manca il lavoro che le toglie. Chiudendo l'account le proprie restano, senza più diventare eventi a proprio nome |
| Numero di telefono | Finché c'è l'account; i tentativi di verifica una settimana |
| Messaggi | Finché uno dei due vede la conversazione: chi toglie il collegamento o la conversazione non la vede più, e quando non la vede più nessuno si cancella. Il messaggio di una richiesta rifiutata si cancella subito. Senza un limite di tempo: è la parte di P6 ancora aperta ([valutazione d'impatto](../legale/valutazione-impatto-parte-pubblica.md)) |
| Eventi di misurazione | Aggregati oltre un orizzonte breve: non servono a lungo nel dettaglio |
| Conto delle mappe per il tetto | Una settimana: serve solo a sapere se oggi si è sotto il tetto ([ADR-006](adr/006-mappe-e-percorsi.md)). Quante chiamate, mai dove né cosa |
| Account chiuso | Dati personali cancellati, e l'accesso con loro; i viaggi in cui si era da soli cancellati; i contributi nei viaggi altrui restano, attribuiti a un partecipante non più presente («Account chiuso»); così le conversazioni, che restano agli altri, tranne dove c'era un blocco. Gli eventi di misurazione restano sotto un id nuovo che non porta alla persona; quelli di un account interno si cancellano |

L'ultima riga va spiegata alla persona **prima** che chiuda l'account: le spese che ha pagato non si cancellano dai saldi altrui, perché sparire non estingue un debito.

---

## Diritti delle persone

- **Esportazione sempre gratuita**, in un formato leggibile da una macchina. È un diritto, non una funzione a pagamento: la reimportazione invece è un servizio e può essere premium. Dal profilo, «I tuoi dati»: un file JSON con il profilo, i viaggi come la persona li vede, i traguardi e gli eventi (U.1; [decisioni](../decisioni/prodotto.md)); dalla 5.4 anche i collegamenti e i messaggi che si vedono ancora.
- **Cancellazione dell'account** raggiungibile dall'app, non solo scrivendo a un indirizzo. Dallo stesso posto, dopo aver detto che cosa succede (`chiudi_account`).
- **Pagina leggibile su cosa si misura**, con la possibilità di rifiutare senza perdere funzioni: `sito/misurazione.html`, su `trolleyapp.vercel.app/misurazione`, aperta dal profilo (U.3).
- **Informativa** in `sito/privacy.html`, su `trolleyapp.vercel.app/privacy`: dall'accesso, prima di creare l'account, e dal profilo. In bozza, con le domande per l'avvocato in [per la revisione](../legale/per-la-revisione.md).
- **Condizioni d'uso della parte pubblica** in `sito/condizioni.html` (5.1): si accettano accendendo il profilo pubblico, e il server ricorda quale versione. Sono le regole che la moderazione fa rispettare, numerate.
- **Il motivo di una sospensione** lo legge la persona sospesa, nel suo profilo pubblico, con a chi scrivere se pensa che sia un errore.

---

## Le due valutazioni d'impatto

Due funzioni, per conto loro, chiedono di valutare formalmente l'impatto sulla protezione dei dati. Le bozze sono scritte (fase 5.2, 10 ottobre 2026), prima di costruire le funzioni perché potessero ancora cambiarle; vanno riviste dall'avvocato e firmate dal titolare **prima** della seconda ondata.

1. **[La parte pubblica fra sconosciuti](../legale/valutazione-impatto-parte-pubblica.md)** — profilo pubblico, ricerca, collegamenti, messaggi. Il rischio vero è sulle persone: molestie, una persona cercata apposta, un incontro andato male. Ne sono uscite le regole 2, 6 e 7 di [11](../prodotto/11-community.md): chi guarda si fa guardare, niente ricerca per nome, del viaggio solo la meta e quando, ogni viaggio si può nascondere, compare solo dopo la fine.
2. **[La presenza in città](../legale/valutazione-impatto-presenza-in-citta.md)** — il trattamento più delicato del prodotto, perché dice dove si trova adesso una persona. La meta dichiarata non bastava: la presenza si accende solo dopo il «sul posto» del telefono, e gli altri non sanno fino a quando si resta. La soglia di abitanti proposta non è stata adottata.

La conclusione delle due bozze: con le misure decise il rischio residuo è medio, non alto, e non serve la consultazione preventiva del Garante (art. 36). È la conclusione che l'avvocato deve confermare.

---

## Fornitori

Ogni servizio esterno è un responsabile del trattamento e va nell'informativa: mappe e percorsi, invio SMS (Twilio Verify, dalla 5.1: riceve solo il numero, dal nostro server), tassi di cambio, i racconti dei luoghi (CR-01, [ADR-016](adr/016-i-racconti-dei-luoghi.md): Wikipedia riceve dal nostro server la posizione arrotondata a circa 100 m, Anthropic solo il testo di una voce di Wikipedia; nessuno dei due sa chi chiede), e — se scelto — il servizio per il deep link differito.

Le mappe passano dal nostro server (U.2): il fornitore riceve le zone guardate, il testo cercato e i capi di un percorso, ma non l'indirizzo del telefono né chi chiede. Ricerche e percorsi viaggiano nel corpo delle richieste, fuori dai registri del server; le zone di mappa sono nell'indirizzo di ogni riquadro, e i registri delle funzioni di Supabase le tengono per il loro breve periodo.

Il fornitore dei modelli per la generazione dell'itinerario **non è nostro fornitore**: è la persona che porta il prompt sul proprio assistente, con il proprio account. È una delle ragioni per cui l'MVP funziona così.
