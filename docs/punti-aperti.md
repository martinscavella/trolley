# Punti aperti

Quello che non è ancora chiuso, e per ciascuna cosa **che cosa la chiude**.

Le decisioni già prese non stanno qui: stanno in [Decisioni di prodotto](decisioni/prodotto.md). Le domande a cui era possibile rispondere subito sono state chiuse e riportate lì — questo documento tiene solo ciò che richiede lavoro o misure.

Due sezioni:

- **A fare** — non sono domande, sono cose da costruire o da stimare.
- **Da misurare** — la risposta arriva dai numeri della beta, e qui è scritto quali.

---

## A fare

### Prerequisiti operativi — prima della Fase 0

Cose fuori dal codice senza le quali la [Fase 0](piano-di-costruzione.md) non si chiude.

| Voce | Perché blocca | Stato |
|---|---|---|
| **Iscrizione all'Apple Developer Program** | Senza, niente link universali, accesso con Apple e TestFlight: il deep link differito non si può provare su un'installazione vera. Serve anche per far provare l'app al team | Rimandata di proposito: si va avanti con l'account gratuito finché si prova da soli |
| **Dominio per i link d'invito** | Ospita il file di associazione per iOS e la pagina che rimanda allo store. Cambiarlo dopo rompe i link già inviati: meglio un dominio neutro, indipendente dal nome definitivo | Provvisorio: `trolleyapp.vercel.app`. Il dominio proprio va preso prima di mandare inviti fuori dal team |
| **Progetto Supabase**, region UE | Il server dei dati | ✅ `trolley-db`, eu-west-1 |
| **Strumenti locali**: Flutter, Supabase CLI, CocoaPods | Il minimo per compilare l'app | ✅ |
| **Conferma email in Supabase** | Il link di conferma deve tornare nell'app: `trolley://accesso` va tra gli URL consentiti (Authentication → URL Configuration) | Da fare |
| **Accesso con Google** | Credenziali OAuth di Google configurate in Supabase | Da fare |
| **Data dell'ondata 1** | "Sei mesi alla beta" va ancorato a una data scritta, altrimenti non si vede quando slitta | Da fissare |
| **Protezione dalle password compromesse** (Supabase Auth) | Con l'accesso via email è la difesa più economica contro le password già rubate altrove. La segnala il controllo di sicurezza di Supabase | Da attivare (Authentication → Policies) |
| ~~**Funzione `public.rls_auto_enable()`**~~ | Capito il 16 ottobre 2026: è la funzione del trigger di eventi `ensure_rls` di Supabase, che accende da solo le regole di accesso su ogni tabella nuova in `public`, e si tiene. Non si può chiamare a mano; la migrazione `rls_automatica` le toglie comunque l'esecuzione per `anon` e `authenticated`, provata su PGlite (20 su 20, due mutanti presi) | ✅ Applicata: il 26 ottobre 2026 né `anon` né `authenticated` possono eseguirla |
| **Revisione legale** ([06](tecnico/06-privacy-e-conformita.md)) | Le scelte su dati, età, conservazione e chiusura dell'account sono ragionate, non certificate: vanno confermate prima di aprire fuori dal team. Le domande sono in [per la revisione](legale/per-la-revisione.md), con l'informativa in bozza (U.3) | Prima dell'ondata 1 |

### Rimasto fuori dalla 1.1

La fase 1.1 (stati idea e definito, giorni, capienza) è costruita. Restano, ciascuno con la sua fase:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**Notifica "è ancora un'idea?"**~~ | Fatta il 16 ottobre 2026: «Idee che scadono», alle 10 del giorno in cui compare il sollecito, al massimo una al giorno | ✅ Notifiche, prima parte |
| ~~**Chiusura del viaggio**~~ | Fatta nella 4.1: chiusura, verifica, traguardi, riepilogo | ✅ Fase 4.1 |

### Rimasto fuori dalla 1.2

La fase 1.2 (tappe: durata, ordine, stato, la coda per aggiungerle e segnarle senza rete) è costruita. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**Promemoria di fine giornata**~~ sulle tappe non segnate (04, regola 18) | Fatto il 16 ottobre 2026: «Tappe da segnare», alle 21 | ✅ Notifiche, prima parte |
| ~~**Copia delle tappe solo di oggi e domani**~~ (01, "Dove vive ogni entità") | Deciso nella 3.3: i viaggi non finiti stanno interi, perché pesano pochi byte e le schermate leggono dalla copia; è selettivo che cosa si riscarica e quando ([02](tecnico/02-sincronizzazione-e-offline.md), [decisioni](decisioni/prodotto.md)) | ✅ Fase 3.3 |
| **Togliere il segno di eccedente** da una tappa | Il segno resta sulla riga; la giornata lo mostra solo finché sfora davvero, quindi sistemata la giornata sparisce dalla vista | Se servirà a qualcosa |
| **Spostare una tappa trascinandola in un altro giorno** | Oggi si sposta dal foglio della tappa, scegliendo il giorno; trascinare vale dentro la giornata | Se la beta lo chiede |
| ~~**La capienza di una giornata intera è di 24 ore**~~ | Superato il 26 ottobre 2026 dagli orari (04, regole 19–30): la giornata è una linea del tempo dalle 0 alle 24, ogni tappa ha la sua ora e non si sovrappone, e quello che morde è lo spazio libero dove la si vuole, non la somma | ✅ Gli orari |

### Rimasto fuori dalla 1.3

La fase 1.3 (documenti sul telefono: scansione, foto, file; elenco con oggi in cima; a un tocco dal viaggio in corso) è costruita, solo iOS. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| **Android: provare i documenti su un telefono** | Il canale in Kotlin è scritto e compilato il 25 novembre 2026 ([ADR-008](tecnico/adr/008-documenti-sul-telefono.md)), dentro il primo APK (`flutter build apk --release`, firmato con la chiave di debug), ma nessun telefono Android l'ha mai aperto. Da provare: la cifratura letta come `dopo_il_primo_sblocco`, un PDF girato di 90°, una foto HEIC e una girata, un PDF con la password, il disco pieno, e che il passaggio a un telefono nuovo porti i documenti e il backup su Google no. Mancano anche le prove sul telefono come `ios/RunnerTests` | Con il primo telefono Android |
| **Android: dove scrive lo scanner** | Le regole di backup dello scanner (`cunning_document_scanner`) dicono che su Android le scansioni a metà passano da `external/Pictures`, la memoria esterna dell'app: le nostre regole le tengono fuori dal backup e dal passaggio, ma va visto sul telefono che restino lì solo il tempo della scansione e che non finiscano nella galleria (03, regola 4) | Con il primo telefono Android |
| **Android: la chiave per firmare** | Il primo APK è firmato con la chiave di debug: si installa a mano, ma non va sul Play Store e non si aggiorna con un APK firmato diversamente | Prima del Play Store, o prima di darlo a più persone |
| **Android 11 e prima: i documenti non passano al telefono nuovo** | Fino ad Android 11 la stessa regola vale per il backup su Google e per il passaggio da telefono a telefono, quindi tenerli fuori dal primo li tiene fuori anche dal secondo. Il testo del foglio dice «arriva solo se ci copi i dati», che lì non è vero | Se la beta ha telefoni con Android 11 o prima |
| **Android: niente protezione a telefono bloccato** | Su Android un documento si legge dal primo sblocco dopo l'accensione, come la classe predefinita di iOS, non la `complete` che usiamo lì. Per averla servirebbe cifrare ogni file con una chiave del Keystore che vuole il telefono sbloccato: ma quella chiave non passa al telefono nuovo, e i documenti si perderebbero cambiando telefono (ADR-008) | Se la valutazione d'impatto o la beta lo chiedono |
| ~~**Schermata di chiusura account**~~ | Fatta con U.1: chiudere l'account cancella i propri documenti dal telefono, e la schermata lo dice prima con quanti sono (tela, 101) | ✅ U.1 |
| ~~**Rimuovere un viaggio dal telefono**~~ | Fatto nella 2.1: uscendo da un viaggio i propri documenti si cancellano, dopo una conferma che li conta. Se invece il viaggio sparisce perché ti tolgono, i documenti restano e l'elenco dei viaggi lo dice, con «Guardali» ed «Eliminali» | ✅ Fase 2.1 |
| ~~**Il documento di adesso**~~ | Fatto nella 3.1: «Adesso» mostra il primo documento di oggi con l'ora non passata da più di un'ora, o quello di oggi senza ora; con la giornata libera, quello di domani | ✅ Fase 3.1 |
| **Luminosità al massimo** mostrando un codice a barre | Comodo al gate; non chiesto dai documenti | Se la beta lo chiede |
| **Rivedere sulla tela le schermate 10–14** | Disegnate e costruite insieme il 3 ottobre 2026; l'utente non le ha ancora viste | Prima di chiudere la 1.3 |

### Rimasto fuori dalla 1.4

La fase 1.4 (spese: valuta predefinita, tasso di cambio, ultimo valore noto offline; registrare anche senza rete) è costruita. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**Budget di massima allo stato idea**~~ (06, regola 1) | Fatto il 26 ottobre 2026, con il budget del viaggio e quello di ciascuno (06, regole 12–17) | ✅ Il budget |
| **Statistiche aggregate delle spese** (06, regola 11) | Funzione premium individuale | Fase 6 |
| **Rivedere sulla tela le schermate 15–18** | Disegnate e costruite insieme il 3 ottobre 2026; l'utente non le ha ancora viste | Prima di chiudere la 1.4 |
| ~~**La migrazione `spese_e_tassi` non è nell'elenco delle versioni del server**~~ | È stata applicata dall'editor SQL di Supabase, che non la registra: lo schema c'è, la riga in `supabase_migrations.schema_migrations` no. Il file porta la versione `20261003090000` | ✅ Registrata il 26 ottobre 2026, con le altre applicate dall'editor SQL |

### Rimasto fuori dalla 1.5

La fase 1.5 (cose da portare: la propria lista, anche nelle idee, spuntabile senza rete) è costruita. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**Due persone cambiano il testo della stessa voce**~~ | Fatto nella 2.2: si vedono le due versioni, e per le voci si possono tenere tutte e due | ✅ Fase 2.2 |
| **Aggiungere una voce senza rete** | Non è uno dei quattro gesti: senza rete il campo si spegne e lo dice. Si allarga solo se H4 lo chiede | Se H4 lo chiede |
| ~~**Notifica prima della partenza con le cose non spuntate**~~ (14-notifiche) | Fatta il 16 ottobre 2026: «Prima di partire», due giorni prima alle 18, solo se manca qualcosa | ✅ Notifiche, prima parte |
| **Liste suggerite e modelli da riusare** (05, cosa resta fuori) | Fuori dal perimetro | Da decidere |
| **Rivedere sulla tela le schermate 19–23** | Disegnate e costruite insieme il 3 ottobre 2026; l'utente non le ha ancora viste | Prima di chiudere la 1.5 |
| ~~**La migrazione `cose_da_portare` non è nell'elenco delle versioni del server**~~ | Applicata il 3 ottobre 2026 dall'editor SQL di Supabase, che non la registra: lo schema c'è e le 9 prove di `supabase/tests/liste.sql` passano, la riga in `supabase_migrations.schema_migrations` no. Il file porta la versione `20261003170049` | ✅ Registrata il 26 ottobre 2026, con le altre applicate dall'editor SQL |

### Rimasto fuori dalla 1.6

La fase 1.6 (l'itinerario con un assistente: richiesta da copiare, risposta incollata, anteprima con la capienza, nota sempre salvata) è costruita. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**Scrivere una nota a mano** (02, regola 2)~~ | La tabella c'è (`origine = 'scritta'`); manca la schermata. Nella 1.6 le note nascono solo dalle risposte incollate | ✅ 1° novembre 2026 (02, regola 14) |
| ~~**Cambiare il testo di una nota**~~ | Il server lo permette, con la versione; l'app per ora la legge, la copia e la elimina | ✅ Le scritte a mano, 1° novembre 2026; le incollate restano com'erano |
| **Tempi di spostamento e orari che si accavallano** | L'anteprima somma le durate come la capienza (04, cosa resta fuori); due tappe proposte alla stessa ora entrano tutte e due | Se la beta lo chiede |
| **Leggere la risposta senza rete** | La nota va salvata prima di leggere, e salvare richiede la rete. Chi incolla di solito è appena stato sull'assistente, quindi online | Se H4 lo chiede |
| **La generazione nativa** | Dipende dalla regola asimmetrica: si costruisce se `prompt_esportato` e `incollato_riuscito` dicono che il giro viene fatto | Dopo la beta |
| **Rivedere sulla tela le schermate 24–28** | Disegnate e costruite insieme il 3 ottobre 2026; l'utente non le ha ancora viste | Prima di chiudere la 1.6 |
| ~~**La migrazione `itinerario_incollato` non è nell'elenco delle versioni del server**~~ | Applicata dall'editor SQL di Supabase, che non la registra: lo schema c'è e le 6 prove di `supabase/tests/note.sql` passano (verificato il 4 ottobre 2026), la riga in `supabase_migrations.schema_migrations` no. Il file porta la versione `20261003174945` | ✅ Registrata il 26 ottobre 2026, con le altre applicate dall'editor SQL |

### Rimasto fuori dalla 2.1

La fase 2.1 (chi c'è, inviti e inviti in sospeso, togliere qualcuno e passare il ruolo, uscire, il primo minuto di chi entra da un invito, il viaggio lasciato che non sparisce in silenzio) è costruita. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**La migrazione `partecipanti` non è nell'elenco delle versioni del server**~~ | Applicata il 4 ottobre 2026 dall'editor SQL di Supabase, che non la registra: le funzioni ci sono e le 9 prove di `supabase/tests/partecipanti.sql` passano, la riga in `supabase_migrations.schema_migrations` no. Il file porta la versione `20261004093000` | ✅ Registrata il 26 ottobre 2026, con le altre applicate dall'editor SQL |
| ~~**Eliminare un viaggio**~~ | Fatto il 26 ottobre 2026: lo elimina chi ci è rimasto da solo, con tutto quello che contiene (02, regola 13) | ✅ Eliminare un viaggio |
| **Avvisare chi viene tolto** | Oggi lo scopre aprendo l'app: l'elenco dei viaggi lo dice. Una notifica è dell'insieme delle notifiche ([14](prodotto/14-notifiche.md)) | Con le notifiche dal server |
| **`primo_contributo_invitato` guarda il ruolo di adesso** | Dopo un passaggio di ruolo chi ha creato il viaggio risulta partecipante: se non aveva mai aggiunto niente, il suo primo contributo conterebbe come quello di un invitato. Il caso è raro (chi crea un viaggio di solito ci mette qualcosa), e distinguerlo vorrebbe un campo in più sulla partecipazione | Se i numeri di H3 lo mostrano |
| **Rivedere sulla tela le schermate 29–33** | Disegnate e costruite insieme il 4 ottobre 2026; l'utente non le ha ancora viste | Prima di chiudere la 2.1 |

### Rimasto fuori dalla 2.2

La fase 2.2 (due versioni della stessa cosa: tappa, spesa, voce, date del viaggio; chi e quando; tienila, tieni l'altra, tutte e due per le voci; una cosa tolta) è costruita. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**La migrazione `chi_ha_scritto` non è nell'elenco delle versioni del server**~~ | Applicata il 4 ottobre 2026 dall'editor SQL di Supabase, che non la registra: colonne e trigger ci sono, le righe di prima hanno preso l'autore, e le 7 prove di `supabase/tests/conflitti.sql` passano; la riga in `supabase_migrations.schema_migrations` no. Il file porta la versione `20261004150000` | ✅ Registrata il 26 ottobre 2026, con le altre applicate dall'editor SQL |
| **La notifica «Due versioni»** per chi esce prima di scegliere | Oggi chiudendo si torna al foglio, con quello che si era scritto; chiudendo anche il foglio la propria versione si perde, come per ogni foglio lasciato a metà. La notifica è dell'insieme delle notifiche ([14](prodotto/14-notifiche.md)) | Con le notifiche dal server |
| ~~**«Tienile tutte e due» per le note**~~ | Le note oggi non si riscrivono: non possono trovarsi in due versioni | ✅ Con le note scritte a mano, 1° novembre 2026 |
| **Rivedere sulla tela le schermate 34–36 e 88** | 34–36 disegnate prima, 88 (una tolta) disegnata e costruita il 4 ottobre 2026 | Prima di chiudere la 2.2 |

### Rimasto fuori dalla 2.3

La fase 2.3 (chi ha pagato e per chi, importi diversi, la propria parte, i saldi con il giro più corto, «Li ho ricevuti», la stessa spesa registrata due volte, il saldo nel dialogo di chi si toglie) è costruita. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**La migrazione `divisione_spese` non è nell'elenco delle versioni del server**~~ | Applicata il 4 ottobre 2026 dall'editor SQL di Supabase, che non la registra: `rimborso`, le regole sulle quote, `registra_spesa` e `cambia_spesa` ci sono, e le 10 prove di `supabase/tests/divisione.sql` passano; la riga in `supabase_migrations.schema_migrations` no. Il file porta la versione `20261004170000` | ✅ Registrata il 26 ottobre 2026, con le altre applicate dall'editor SQL |
| **Un rimborso in una valuta diversa da quella di chi lo vede** | «Li ho ricevuti» registra il rimborso nella valuta di chi lo riceve. Chi vede le spese in un'altra valuta lo converte con il suo tasso: il saldo si chiude esatto per chi riceve, al centesimo di cambio per gli altri | Se la beta lo mostra |
| **«Sono due spese» vale solo su quel telefono** | È una risposta all'avviso, non un dato del viaggio. Sull'altro telefono della stessa persona l'avviso torna una volta | Se dà fastidio |
| ~~**Il foglio della spesa dice «Salva», la tela «Registra»**~~ | Allineato alla tela il 16 ottobre 2026: una spesa nuova si registra, una che c'era si salva, come già nel foglio degli importi diversi | ✅ |
| **Rivedere sulla tela le schermate 37–41 e 89** | 37–41 disegnate prima, 89 (saldi visti da chi dà, rimborsi già fatti) disegnata e costruita il 4 ottobre 2026 | Prima di chiudere la 2.3 |

### Rimasto fuori dalla 2.4

La fase 2.4 (la lista del viaggio e la propria, chi porta cosa, spostare una voce fra le due, le voci che tornano libere quando chi le portava lascia il viaggio) è costruita. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**La migrazione `lista_del_viaggio` va applicata**~~ | Applicata dall'editor SQL e provata il 4 ottobre 2026 (`supabase/tests/lista_del_viaggio.sql`, tutte «ok»). La versione `20261004200000` non è registrata in `schema_migrations`, come le altre applicate a mano | ✅ |
| **Il foglio della voce ha quante ed «Elimina la voce»**, che il disegno 43 non mostra | Il foglio è quello della 1.5 (tela, 21) con «Chi la porta?» e lo spostamento: la tela li dice nella nota, non nel disegno | Da decidere con la tela |
| **«Ho capito» sulle voci tornate libere vale su quel telefono** | È la risposta a un avviso, come «Sono due spese». L'avviso sparisce comunque appena qualcuno prende quelle voci | Se dà fastidio |
| **Chi porta una voce assegnata da un altro non lo sa** | Se Marco scrive che la crema la porta Sara, Sara lo vede solo aprendo la lista. Dirglielo è delle notifiche ([14](prodotto/14-notifiche.md)) | Con le notifiche dal server |
| **Una voce presa su un altro telefono non chiude il benvenuto qui** | La copia sa chi porta una voce, non chi l'ha scelto: Sara a cui Marco ha dato la crema non ha ancora contribuito. Il benvenuto si chiude al prossimo contributo, o con la × | Se dà fastidio |
| **Rivedere sulla tela le schermate 42–44** | Disegnate prima, costruite il 4 ottobre 2026 | Prima di chiudere la 2.4 |

### Rimasto fuori dalla 3.1

La fase 3.1 (la schermata «Adesso»: la tappa di adesso con «Fatta» e «Salta», cosa viene dopo, il documento di questo momento, la spesa con un tocco, oggi e domani, la giornata libera, senza rete, due viaggi in corso) è costruita. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**Il promemoria di fine giornata**~~ (09, regola 11) | Fatto il 16 ottobre 2026, una volta per giorno | ✅ Notifiche, prima parte |
| **Due cose che la tela non disegna** | Il pulsante in alto che apre tutto il viaggio (la tela 45 non ha un'uscita verso il viaggio) e «Per oggi è tutto», quando le tappe di oggi sono tutte segnate (fatto nella forma della giornata libera, 47) | Da disegnare sulla tela |
| **«Adesso» si apre da solo solo all'avvio** | Chi lascia l'app aperta da ieri e la riprende la ritrova dov'era; il viaggio che comincia oggi si apre al prossimo avvio | Se la beta lo chiede |
| **Rivedere sulla tela le schermate 45–49** | Disegnate prima, costruite il 4 ottobre 2026 | Prima di chiudere la 3.1 |

### Rimasto fuori dalla 3.2

La fase 3.2 (la mappa del giorno e del viaggio, la navigazione a piedi con l'arrivo da segnare, gli indirizzi senza rete, «Dove?» cercato) è costruita, con Geoapify ([ADR-006](tecnico/adr/006-mappe-e-percorsi.md)). Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**Il tetto per persona e per viaggio** (ADR-006, regola 1)~~ | Costruito con U.2: sul server, per persona, viaggio e giorno | ✅ |
| ~~**La chiave di Geoapify sta nell'app**~~ | Con U.2 sta solo sul server: le restrizioni di Geoapify (IP, referrer, origin) su un telefono non proteggono niente | ✅ |
| **I posti di un'idea sulla mappa** (08, casi limite) | «La mappa mostra i posti dell'elenco idee»: l'elenco dei posti di un'idea (02, regola 2) non esiste ancora. Oggi «Mappa» non apre le idee | Con i posti delle idee |
| **Le tappe incollate prima del 5 ottobre non hanno un posto** | Dal 5 ottobre la richiesta all'assistente chiede anche le coordinate; le tappe incollate prima (i viaggi di prova a Copenaghen e Londra) si cercano a mano in «Dove?», che parte già cercando, oppure si svuota il giorno e si incolla di nuovo. Cercarle tutte insieme costerebbe una ricerca per tappa | Se la beta lo chiede |
| **Quanto sono giuste le coordinate dell'assistente** | Per i posti famosi di solito sì; per un ristorante piccolo possono essere a qualche centinaio di metri, o inventate. Si scartano solo quelle a più di 150 km dal viaggio. Da guardare sulle prime risposte vere: se sbagliano spesso, si passano dalla ricerca di Geoapify prima di salvarle | Alle prime risposte incollate |
| **Lo schermo acceso durante la navigazione** | iOS lo spegne dopo il tempo impostato; tenerlo acceso chiede un pacchetto in più | Se la beta lo chiede |
| **I mezzi e l'auto** | La navigazione è a piedi; per il resto c'è «Apri in Mappe» | Se la beta lo chiede |
| **Rivedere sulla tela le schermate 57–61** | Disegnate il 5 ottobre 2026 dopo la prova sul telefono (la scelta del viaggio nella mappa, con il pulsante «Indietro»; svuotare un giorno e il viaggio; le tappe doppie nell'anteprima) e costruite lo stesso giorno | Prima di chiudere la 3.2 |
| **Rivedere sulla tela le schermate 50–56** | Disegnate prima (la 56 il 4 ottobre 2026, insieme alla costruzione), costruite il 4 ottobre 2026 | Prima di chiudere la 3.2 |
| **Provare la mappa sull'iPhone con la chiave vera** | Le risposte di Geoapify sono verificate dal vivo il 5 ottobre 2026 (ricerca, percorso, riquadri; due registrate in `app/test/dati/risposte/`); installata sull'iPhone il 5 ottobre 2026 (mappa e riquadri veri, centrata sulla meta); manca la prova camminando, con «Portami» fino a una tappa. L'8 ottobre 2026 «Portami» restava a cercare dove si era, finché un'altra app non accendeva il GPS: iOS metteva in pausa la posizione a telefono fermo prima della prima lettura (`pauseLocationUpdatesAutomatically`). Ora non va mai in pausa, e si parte dalla posizione che il telefono sa già se è di meno di un minuto. Lo stesso giorno: con una tappa sola la mappa nasceva a zoom 13 e saltava sulla tappa appena pronta, e restava grigia finché non la si muoveva; ora nasce già inquadrata. Tutte e due provate sull'iPhone l'8 ottobre 2026 | Al primo giro a piedi |

### Rimasto fuori dalla 3.3

La fase 3.3 (la copia che riscarica solo quello che serve, «Prima di partire» con il giro di controllo, «Preparalo per l'uso senza rete», le tappe senza posto da sistemare) è costruita, senza migrazioni. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**La notifica poco prima della partenza**~~ con quello che manca (14-notifiche) | Fatta il 16 ottobre 2026; toccandola si apre Prima di partire | ✅ Notifiche, prima parte |
| **«Prima di partire» solo da due giorni prima** | Chi parte per un posto senza rete fra una settimana prepara il viaggio comunque: la copia è già intera, e aprendolo si aggiorna. Il giro di controllo prima non si vede | Se la beta lo chiede |
| **Le mappe scaricabili** | La preparazione scarica i dati, non i riquadri: senza rete la mappa non c'è, restano gli indirizzi da aprire nelle Mappe del telefono (08, regola 6; ADR-006) | Se H4 lo chiede |
| **I viaggi finiti fra un'apertura e l'altra** | Non si riscaricano all'apertura dell'app: un rimborso registrato da un altro dopo il ritorno si vede aprendo il viaggio, o le spese da lì | Se dà fastidio |
| **Rivedere sulla tela le schermate 56, 57 e 90–92** | Disegnate (56 e 57 il 4 ottobre, 90–92 il 5 ottobre 2026) e costruite il 5 ottobre 2026 | Prima di chiudere la 3.3 |
| **Provare la preparazione sull'iPhone** | Le prove girano sul server finto; manca il giro vero, due giorni prima di un viaggio, con la rete e poi in modalità aereo | Al primo viaggio vero |

### Rimasto fuori dalla 3.4

La fase 3.4 (le regole della verifica, «sul posto» confrontato sul telefono e mandato come sì, il permesso di posizione con le schermate 58 e 59) è costruita. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**Applicare la migrazione `sul_posto`**~~ | Applicata dall'editor SQL e provata il 6 ottobre 2026 (`supabase/tests/sul_posto.sql`, tutte «ok»). La versione `20261006090000` non è registrata in `schema_migrations`, come le altre applicate a mano | ✅ |
| ~~**Scrivere `viaggio.verificato`, e i traguardi**~~ | Fatto nella 4.1, con la verifica di ciascuno | ✅ Fase 4.1 |
| ~~**La deroga nella copia locale**~~ | Fatto nella 4.1: `verifica_per_deroga` è nella copia | ✅ Fase 4.1 |
| **Vicino a un confine il paese può sbagliare** | Il paese di un punto è quello della città più vicina dell'elenco: a Ginevra si può risultare in Francia. Per le mete-città conta la distanza, non il paese | Se la beta lo mostra |
| **50 km dal centro** | Abbastanza per la periferia e l'aeroporto; poco per un parco nazionale scritto come città | Se la beta lo mostra |
| **Rivedere sulla tela le schermate 58 e 59** | Disegnate il 4 ottobre 2026, costruite il 6 ottobre: la domanda «quando chiederla» è decisa (decisioni) | Prima di chiudere la 3.4 |
| **Provare sul telefono, in viaggio** | Le prove girano sul server e sulla posizione finti | Al primo viaggio vero |

### Rimasto fuori dalla 4.1

La fase 4.1 (la chiusura da sola e a mano, la verifica scritta per ciascuno, il riepilogo, i traguardi) è costruita. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**Applicare la migrazione `chiusura`**~~ | Applicata dall'editor SQL e provata il 6 ottobre 2026 (`supabase/tests/chiusura.sql`, tutte «ok»). La versione `20261006120000` non è registrata in `schema_migrations`, come le altre applicate a mano | ✅ |
| ~~**«Guarda il passaporto»** nel riepilogo (tela, 60 e 61)~~ | Costruito con la 4.2 | ✅ |
| ~~**Il promemoria a un anno**~~ («un anno fa eri a Lisbona», 10, regola 9) | Fatto il 16 ottobre 2026: un anno dopo l'ultimo giorno, porta al riepilogo | ✅ Notifiche, prima parte |
| **Quali traguardi** | La prima serie è quella della tela (decisioni). Si rivede con i numeri: se quasi nessuno li prende, la leva è aiutare a segnare le tappe | Dopo la fase interna |
| **Un viaggio chiuso per sbaglio** | Non si riapre: chi è responsabile lo chiude solo dopo una conferma che dice cosa succede | Se capita |
| **Rivedere sulla tela le schermate 60–63, 93 e 94** | 60–63 disegnate il 4 ottobre, 93 e 94 il 6 ottobre 2026, costruite il 6 ottobre | Prima di chiudere la 4.1 |

### Rimasto fuori dalla 4.2

La fase 4.2 (il profilo con i suoi numeri, il passaporto, il mappamondo con i confini veri) è costruita, senza migrazioni. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**Il gesto del grattare** (tela, 66, nota)~~ | Deciso dall'utente e costruito il 6 ottobre 2026: un paese nuovo si gratta col dito (tela, 95–97; decisioni) | ✅ |
| **Grattare su due telefoni** | Che cosa si è grattato si ricorda sul telefono: chi ha due telefoni gratta lo stesso paese su entrambi, nel mese in cui resta da grattare | Se capita |
| **Avvicinare il globo**, e le città come punti | Il globo è grande quanto lo schermo e i confini sono semplificati per quella grandezza (ADR-005): avvicinandolo servirebbero confini più fini | Se la beta lo chiede |
| ~~**«Aggiungi un viaggio passato»** nel passaporto (tela, 65 e 67)~~ | Costruito con la 4.3 | ✅ |
| ~~**La parte pubblica e le notifiche nel profilo**~~ (tela, 64) | La parte pubblica con la 5.3; «Notifiche», sotto la valuta, il 16 ottobre 2026 | ✅ |
| **Una città con due nomi** | Il mappamondo conta le città per nome: «Cracovia» e «Kraków» scritte a mano sarebbero due. Dall'elenco si sceglie sempre lo stesso nome | Se capita |
| **Rivedere sulla tela le schermate 64–66 e 95–97** | 64–66 disegnate il 4 ottobre, 95–97 il 6 ottobre, costruite il 6 ottobre 2026 | Prima di chiudere la 4.2 |

### Rimasto fuori dalla 4.3

La fase 4.3 (i viaggi passati: aggiungerli, cambiarli, toglierli; il biglietto tratteggiato con il timbro «importato») è costruita. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**Applicare la migrazione `viaggi_passati`**~~ | Applicata dall'editor SQL e provata l'8 ottobre 2026 (`supabase/tests/viaggi_passati.sql`, tutte «ok»). La versione `20261006150000` non è registrata in `schema_migrations`, come le altre applicate a mano | ✅ |
| **Un viaggio passato fatto insieme** | È di chi lo aggiunge: ognuno aggiunge il suo, e non ci si invita nessuno | Se la beta lo chiede |
| **I numeri del profilo pubblico** | In parte con la 5.3: i traguardi vengono solo dai viaggi verificati, e sul profilo un viaggio aggiunto a mano è il biglietto bianco tratteggiato; il numero «viaggi» però li conta insieme | Se la beta lo chiede |
| **Rimettere dentro un archivio scaricato** | È la reimportazione, premium (modello di business): un'altra cosa rispetto ad aggiungere un viaggio a mano | Fase 6 |
| **Rivedere sulla tela le schermate 67 e 98** | 67 disegnata il 4 ottobre, 98 il 6 ottobre, costruite il 6 ottobre 2026 | Prima di chiudere la 4.3 |

### Rimasto fuori da U.1

U.1 (i tuoi dati e chiudere l'account: scaricarli in un file JSON, chiudere l'account dall'app con la lapide, il ruolo che passa e gli eventi che cambiano id) è costruita. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**Applicare la migrazione `chiusura_account`**~~ | Applicata dall'editor SQL e provata l'8 ottobre 2026 (`supabase/tests/chiusura_account.sql`, tutte «ok»). La versione `20261006180000` non è registrata in `schema_migrations`, come le altre applicate a mano | ✅ |
| **Revocare il token di Apple chiudendo l'account** | Lo store lo chiede a chi offre l'accesso con Apple: chiudendo, il server revoca il token con l'API di Apple, che vuole una chiave privata e quindi una funzione sul server, non l'app. Oggi l'accesso con Apple non c'è ancora | Con l'accesso con Apple (prerequisiti) |
| **Un secondo telefono con lo stesso account** | La chiusura svuota il telefono da cui si chiude. Un altro telefono perde l'accesso al primo rinnovo della sessione, ma la sua copia e i suoi documenti restano finché non si esce | Se capita |
| **Rimettere dentro i dati scaricati** | È la reimportazione, premium (modello di business) | Fase 6 |
| ~~**La lapide nella parte pubblica**~~ | Fatto con la 5.3 e la 5.4: chi chiude l'account non compare in ricerca e profili, e nelle conversazioni diventa «Account chiuso» | ✅ Fasi 5.3, 5.4 |
| **Rivedere sulla tela le schermate 99–102** | Disegnate il 6 ottobre, costruite e allineate al codice il 7 ottobre 2026 (versione 39) | Prima di chiudere U.1 |

### Rimasto fuori da U.2

U.2 (la chiave di Geoapify sul server, nella funzione `mappe`, e il tetto per persona, viaggio e giorno, con la navigazione che degrada alle Mappe del telefono) è costruita. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**Applicare la migrazione `tetto_mappe`**~~ | Applicata dall'utente l'8 ottobre 2026 | ✅ |
| **Cancellare la vecchia chiave di Geoapify** | Quella nuova è sul server dall'8 ottobre 2026 (segreto `GEOAPIFY_CHIAVE`). Resta da cancellare la vecchia su Geoapify, che è stata in ogni app compilata, e con lei `app/chiavi.json` | Appena possibile |
| ~~**Pubblicare la funzione `mappe`**~~ | Pubblicata l'8 ottobre 2026 | ✅ |
| **I numeri del tetto** | 2000 riquadri, 150 ricerche, 60 percorsi per persona, viaggio e giorno sono stimati: si correggono in `configurazione` guardando `consumo_mappe` (e i suoi `fermati`) della fase interna | Dopo la fase interna |
| **Il limite di tutta l'app** | Il piano gratuito di Geoapify dà 3000 crediti al giorno per tutti; una persona al tetto ne usa 710. Quando i viaggiatori di uno stesso giorno lo avvicinano serve un piano a pagamento | Quando la beta lo avvicina |
| **Account moltiplicati** | Il tetto è per persona: chi crea molti account e molti viaggi ne ha molti. Non costa soldi (il piano è senza carta), ma consuma i crediti di tutti. Se capita, un tetto per tutta l'app nella stessa funzione | Se capita |
| **Quanto è più lenta la mappa** | Ogni riquadro nuovo passa dal server: circa 370 ms l'uno contro pochi centesimi prima (registri dell'8 ottobre 2026). Da guardare camminando | Al primo giro a piedi |
| **La prova del tetto sul server** | `supabase/tests/tetto_mappe.sql` non è ancora stata lanciata: tocca `configurazione` dentro un blocco che si annulla. Si lancia dall'editor SQL | Prima di chiudere U.2 |

### Rimasto fuori da U.3

U.3 (l'informativa e «Cosa misuriamo» come pagine del sito, aperte dall'accesso e dal profilo) è costruita. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| **Titolare e contatto per la privacy** | Nell'informativa ci sono segnaposti: chi è il titolare, con quale indirizzo, e a quale email si scrive. Lo decide il progetto, non il codice | Prima di pubblicare le pagine |
| **Pubblicare le due pagine** | `vercel deploy --prod` dalla cartella `sito/`. Finché non ci sono, i rimandi dell'app aprono una pagina che non c'è | Con titolare e contatto |
| **La revisione legale** | Le diciassette domande di [per la revisione](legale/per-la-revisione.md): basi giuridiche, misurazione accesa di default, verifica, età, chiusura, fornitori, trasferimenti, conservazione | Prima dell'ondata 1 |
| **Gli accordi con i fornitori** (art. 28) | Supabase, Vercel e Geoapify trattano dati per noi: gli accordi vanno accettati o firmati, e Geoapify va identificato con certezza (Germania o Cipro) | Con la revisione legale |
| **Il periodo degli eventi nel dettaglio** | 06 dice «aggregati oltre un orizzonte breve» senza numero; le pagine hanno un segnaposto. Serve il numero, e un lavoro che aggreghi e cancelli | Con la revisione legale |
| **Le dichiarazioni di privacy dell'App Store** | Apple chiede che cosa l'app raccoglie e se è legato alla persona; la nostra lettura è nella domanda 17 | Prima di TestFlight esterno |
| **Il nome e la data di nascita si cambiano solo scrivendoci** | L'informativa lo dice così. Cambiare il nome dall'app è una funzione piccola, se la si vuole | Se la beta lo chiede |

### Rimasto fuori dalla 5.1

La 5.1 (l'interruttore della parte pubblica, il profilo pubblico con il numero verificato e le condizioni d'uso, segnalare, bloccare, la sospensione, la moderazione dall'editor SQL) è costruita. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**Applicare la migrazione `sicurezza`**~~ | Applicata dall'editor SQL il 9 ottobre 2026 e verificata in sola lettura; la versione non è in `schema_migrations`. Prima provata su un Postgres locale (PGlite) con tutte le migrazioni e le prove: 16 su 16 | ✅ |
| **La prova `sicurezza.sql` sul server** | `supabase/tests/sicurezza.sql` cambia `parte_pubblica` dentro un blocco che si annulla: si lancia dall'editor SQL | Prima di aprire la parte pubblica |
| ~~**Pubblicare la funzione `telefono`**~~ | Pubblicata il 9 ottobre 2026 con il numero di prova `+393400000001` (codice `123456`) nel segreto `TELEFONO_PROVA`. Provata sull'iPhone: numero verificato, profilo pubblico acceso, `telefono_verificato` e `profilo_pubblico_attivato` arrivati | ✅ |
| ~~**Il proprio account come account del team**~~ | `interno = true` dal 9 ottobre 2026: vede la parte pubblica mentre è chiusa, ed è fuori da ogni metrica | ✅ |
| **Un conto Twilio con un servizio Verify** | I segreti `TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN`, `TWILIO_VERIFY_SID`; sul pannello di Twilio i paesi permessi e le difese contro gli SMS gonfiati ([ADR-011](tecnico/adr/011-verifica-del-telefono.md)) | Prima di aprire la parte pubblica |
| **Togliere `TELEFONO_PROVA`** | Chi conosce un numero di prova si verifica senza telefono | Prima di aprire la parte pubblica |
| **Il contatto della moderazione** | `contatto_moderazione` in `configurazione`, e il segnaposto nelle condizioni d'uso. Lo store lo chiede (12, regola 6) | Prima di aprire la parte pubblica |
| **Pubblicare le condizioni d'uso** | `sito/condizioni.html`, con l'informativa e «Cosa misuriamo» aggiornate (Twilio, il numero, blocchi, segnalazioni). Bozze per l'avvocato: domande 18–26 di [per la revisione](legale/per-la-revisione.md) | Con le altre pagine del sito |
| ~~**«…» su un profilo e su un messaggio**~~ | Dal profilo con la 5.3, dalla conversazione e dal messaggio tenuto premuto con la 5.4 | ✅ |
| ~~**Segnalare un messaggio, e toglierlo**~~ | `segnala` accetta i messaggi ricevuti; la terza azione è `moderazione.togli` (5.4) | ✅ |
| ~~**Le regole della parte pubblica che usano il blocco**~~ | Profili e ricerca con la 5.3, collegamenti e messaggi con la 5.4: tutti passano da `privato.vede_il_profilo` | ✅ |
| **Conservazione delle segnalazioni** | Il periodo è da fissare con l'avvocato, e manca il lavoro che le toglie | Con la revisione legale |
| **Chi è sospeso e chiude l'account** | Chiudendo, il numero torna libero: con un account nuovo e lo stesso numero si rientra. Tenere un'impronta dei numeri sospesi è un dato in più da giustificare | Se capita, con l'avvocato |
| **I tempi della moderazione** | 24 ore per minori e molestie, 72 per il resto ([moderazione](sicurezza/moderazione.md)): stimati. Li corregge `segnalazione_gestita` | Dopo le prime settimane di parte pubblica |
| **Le condizioni d'uso cambiate** | Il server ricorda quale versione si è accettata; chiedere di riaccettarle quando cambiano non è ancora costruito | Alla prima modifica |
| **Rivedere sulla tela le tavole 103–107** | Disegnate e costruite il 9 ottobre 2026 (versione 43) | Prima di chiudere la 5.1 |

### Rimasto fuori dalla 5.2

La 5.2 sono le due valutazioni d'impatto, scritte in bozza il 10 ottobre 2026 prima di costruire la parte pubblica: [la parte pubblica fra sconosciuti](legale/valutazione-impatto-parte-pubblica.md) e [chi c'è in città](legale/valutazione-impatto-presenza-in-citta.md). Le misure decise sono in [decisioni](decisioni/prodotto.md), «Dopo le valutazioni d'impatto». Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| **La revisione dell'avvocato e la firma del titolare** | Le bozze concludono che il rischio residuo non è alto e che non serve consultare il Garante: lo deve confermare chi fa la revisione. Le domande sono dentro, P1–P9 e C-1–C-5, e la 26 di [per la revisione](legale/per-la-revisione.md) | Prima della seconda ondata |
| ~~**Ridisegnare sulla tela 79 e 80**~~ | Fatto il 16 ottobre 2026 (versione 48), con 81 ritoccata e le nuove 117 e 118 | ✅ |
| ~~**Ridisegnare sulla tela 73, 74 e 75**~~ | Fatto il 10 ottobre 2026 (versione 45), con le nuove 108–110 e la 105 ritoccata | ✅ |
| **M8, M9** | Il tetto alle richieste di collegamento e il divieto di richiedere dopo un no: proposte, per ora non adottate. M10, le righe di prudenza, è decisa e costruita con la 5.4 | Se le segnalazioni per molestie arrivano dalle richieste |
| **C3, la soglia di abitanti** | Non adottata: la presenza vale anche nei comuni piccoli, e il rischio resta medio. È la domanda C-5 | Se l'avvocato la chiede, o alla prima segnalazione che riguarda un posto piccolo |
| ~~**C4–C8**~~ | Costruite con la 5.5, come proposte | ✅ |
| **Il «sul posto» è una barriera, non una prova** | Lo decide l'app, e il server controlla solo chi e quando: chi chiama `segna_sul_posto` senza l'app passa. Far provare al server che la richiesta viene dall'app vera è App Attest, che chiede il programma sviluppatori | Se qualcuno lo aggira |
| **Il parere delle persone** (art. 35.9) | Cinque domande a chi usa l'ondata 1: che cosa si aspetta di vedere e di non vedere in un profilo pubblico | Prima di finire la 5.3 |
| **Nessuna copia di sicurezza del database** | Il progetto è sul piano gratuito di Supabase, che non ne fa: un errore o una migrazione sbagliata non si recupera, e con persone vere dentro è un rischio sulla disponibilità dei loro viaggi. Passando a un piano che le fa, la presenza in città resta nelle copie per sette giorni, e l'informativa lo deve dire | Prima dell'ondata 1 |

### Rimasto fuori dalla 5.3

Il profilo pubblico e la ricerca (Community nella barra, la ricerca per meta e gusti, il profilo di un altro con «…», «Così ti vedono», i viaggi sul profilo) sono costruiti il 10 ottobre 2026. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**Applicare la migrazione `profilo_pubblico`**~~ | Applicata dall'editor SQL il 10 ottobre 2026 e verificata in sola lettura; la versione non è in `schema_migrations`. Prima provata su un Postgres locale (PGlite): 17 prove su 17 | ✅ |
| ~~**La prova `profilo_pubblico.sql` sul server**~~ | Lanciata il 10 ottobre 2026: 10 su 10, e non ha lasciato niente. Sul server ci sono anche le persone vere: dei risultati di una ricerca la prova guarda solo le sue | ✅ |
| ~~**«Chiedi di collegarvi»**~~ | Costruito con la 5.4 | ✅ |
| **La segnalazione di un profilo fotografa solo il nome** | `segnala` conserva nome e stato del profilo (5.1); gusti e viaggi si possono ricostruire, ma non com'erano | Se chi modera ne ha bisogno |
| **Un indice delle mete pubbliche** | `cerca_viaggiatori` legge i viaggi di ogni profilo acceso a ogni ricerca | Con qualche migliaio di profili accesi |
| **Una meta scritta a mano** | Compare sul profilo com'è scritta (M5): la persona la vede nella 109 e la può nascondere. Il server non ha l'elenco delle destinazioni per riconoscerla | Se capita un nome di persona |
| **Rivedere sulla tela 73–75 e 108–110** | Ridisegnate e costruite il 10 ottobre 2026 (versione 45) | Prima di chiudere la 5.3 |

### Rimasto fuori dalla 5.4

I collegamenti e i messaggi (chiedere con un messaggio breve, accettare e rifiutare, Collegamenti e Messaggi accanto a Cerca, la conversazione con le righe di prudenza, segnalare un messaggio e toglierlo, la conversazione che resta dopo il collegamento) sono costruiti il 15 ottobre 2026. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**Applicare la migrazione `collegamenti_e_messaggi`**~~ | Applicata dall'utente | ✅ |
| ~~**La prova `collegamenti_e_messaggi.sql` sul server**~~ | Passata | ✅ |
| **Le notifiche** | Un messaggio o una richiesta arrivano solo con Trolley aperta, e la schermata lo dice. Le notifiche sono il capitolo 14, con un servizio esterno dietro un'interfaccia | Con le notifiche dal server |
| **Realtime al posto delle domande ripetute** | La conversazione aperta chiede ogni 5 secondi, Collegamenti e Messaggi ogni 15 mentre li si guarda: con la beta va bene | Con le notifiche dal server, o con molte più persone |
| **Per quanto si tengono i messaggi** | Finché uno dei due vede la conversazione, senza un limite di tempo: è la parte di P6 ancora aperta | Con la revisione legale |
| **Un numero su Community nella barra** | Chi non apre «Viaggiatori» non sa che ha un messaggio. La tela non lo disegna | Se le persone non si accorgono dei messaggi |
| **Le conversazioni senza rete** | Non restano sul telefono, come tutta la parte pubblica. Se H4 dicesse che le persone le cercano offline, sarebbe una copia nuova da proteggere | Se H4 lo chiede |
| **`compagni` sa solo dei viaggi sul telefono** | Lo dice la copia, che ha le partecipazioni dei propri viaggi: chi è stato in un viaggio lasciato prima che il telefono lo scaricasse non risulta | Se i numeri di H7 sembrano strani |
| ~~**«Chiudi l'account» non dice delle conversazioni**~~ | Fatto il 16 ottobre 2026 (tela, 101, versione 53): con la rete conta le conversazioni e dice che restano a chi le aveva, con «Account chiuso», e che i collegamenti si cancellano. Con il profilo pubblico spento le conversazioni sono nascoste e non si contano: lo dice l'informativa | ✅ |
| **Rivedere sulla tela 76–78 e 111–116** | Ridisegnate il 10 ottobre 2026 e costruite il 15. «Richiesta inviata» e «Chiedi di nuovo» sul profilo sono il pulsante della 73 con un'altra etichetta, senza una tavola loro | Prima di chiudere la 5.4 |

### Rimasto fuori dalla 5.5

Chi c'è in città (la scheda in «Viaggiatori», «Quando sarai a Porto» prima del «sul posto», l'interruttore, chi c'è in ordine di nome senza fino a quando, «Spegni adesso», lo spegnimento da sola) è costruito il 16 ottobre 2026. Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**Applicare la migrazione `presenza_in_citta`**~~ | Applicata dall'utente il 16 ottobre 2026 | ✅ |
| ~~**La prova `presenza_in_citta.sql` sul server**~~ | Passata, 9 su 9 | ✅ |
| **Il «sul posto» è una barriera, non una prova** | Resta il rischio medio R1 della valutazione: chi falsifica la posizione o chiama il server senza l'app accende la presenza ovunque. La misura dopo è App Attest, con il programma sviluppatori | Se succede |
| **I posti piccoli** (C3, domanda C-5) | Nessuna soglia di abitanti: in un paese di pochi vicoli chi c'è davvero può trovare l'altra persona | Alla prima segnalazione che riguarda la presenza in un posto piccolo |
| **«È arrivato qualcuno a Porto»** | Senza notifiche, chi arriva compare solo a chi guarda la schermata | Con le notifiche dal server (14), se servono |
| **Le copie di sicurezza** | Cambiando piano di Supabase le righe cancellate restano nelle copie per sette giorni: l'informativa lo deve dire (C-3) | Con il cambio di piano |
| **Rivedere sulla tela 79–81, 117 e 118** | Ridisegnate e costruite il 16 ottobre 2026 (versione 48) | Prima di chiudere la 5.5 |

### Rimasto fuori dalle notifiche (prima parte)

I promemoria che il telefono si programma da solo (prima di partire, tappe da segnare, idee che scadono, un anno fa; il foglio del permesso quando un viaggio prende le date; «Notifiche» nel profilo, una per una) sono costruiti il 16 ottobre 2026 ([ADR-012](tecnico/adr/012-notifiche-locali.md)). Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| **Le notifiche dal server** (push): novità nei viaggi raggruppate, «Due versioni», collegamenti e messaggi, chi viene tolto, la voce assegnata da un altro, «è arrivato qualcuno a Porto», «la parte pubblica è disponibile» | Le manda il server quando succede qualcosa sul telefono di un altro: vogliono APNs, quindi il programma sviluppatori di Apple. Si aggiungono dietro l'interfaccia `Notifiche`, e tornano nel foglio 82 e nelle righe di 83 | Con il programma sviluppatori |
| **Provarle sull'iPhone** | Le prove le fanno con un telefono finto: sul telefono vero vanno visti il permesso, una notifica che arriva con l'app chiusa e una toccata che apre il posto giusto, anche ad app spenta | Prima di chiudere le notifiche |
| **Una notifica dice com'era la copia quando è stata programmata** | Se un compagno spunta la crema sul suo telefono e il nostro non apre l'app prima delle 18, «Mancano 3 cose» è vecchio di una. Aprendo l'app si corregge. Con le push, o con l'aggiornamento in sottofondo di iOS, si potrebbe ricalcolare prima | Se qualcuno lo segnala |
| **Il fuso orario** | Si programma l'istante delle 18 del telefono in quel momento: chi vola a New York riceve il promemoria della sera all'ora di Milano finché non apre l'app, che lo rimette a posto | Se qualcuno lo segnala |
| **Android** | Desugaring, ricevitori e permesso sono nel progetto, ma un telefono Android non l'ha mai provato | Con Android |
| **Rivedere sulla tela 82–84, 119 e 120** | Ridisegnate e costruite il 16 ottobre 2026 (versione 50): gli orari, «Non ora» per un mese e l'anniversario sull'ultimo giorno sono proposte | Prima di chiudere le notifiche |

### Rimasto fuori dal marchio

Il logo, l'icona dell'app e l'avvio animato del kit sono nell'app dal 16 ottobre 2026 ([decisioni](decisioni/prodotto.md#il-marchio-logo-icona-e-avvio-16-ottobre-2026)). Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| **Quanto dura l'avvio** | Accorciato a 3,6 secondi il 17 ottobre, dopo la prova sull'iPhone. Se pesa ancora, si può mostrarlo intero solo la prima volta e poi il logo già composto | Se l'utente o chi prova la beta lo trova lungo |
| **Le altre attese** | La valigia che aspetta c'è solo nell'avvio; gli altri caricamenti restano l'indicatore di sistema, perché quasi sempre durano un attimo e una valigia di 72 punti lampeggerebbe | Se l'utente la vuole altrove |
| **Il blu del marchio e il cobalto** | Il marchio è #3049D3, la tela #2B4ACB | Quando lo decide l'utente |
| **L'icona a tema di Android** | Il kit non ha la variante monocromatica | Con Android |
| **Il sito** | `sito/` non ha ancora il logo né l'icona nella scheda del browser | Quando si pubblica il sito |

### Le richieste dopo Copenaghen, 25 novembre 2026

Otto richieste decise il 25 novembre 2026 ([decisioni](decisioni/prodotto.md#le-richieste-dopo-copenaghen-25-novembre-2026)), da costruire nell'ordine del [piano](piano-di-costruzione.md#le-richieste-dopo-copenaghen). Ognuna si disegna prima sulla tela.

| Voce | Cosa ha chiesto l'utente | Quando |
|---|---|---|
| ~~**CR-04 · Rimandare una tappa saltata**~~ | Saltata una tappa, poterla rimettere più tardi o in un altro giorno ([04](prodotto/04-itinerario.md), 31–33). Costruita il 25 novembre 2026 (tela, 152–155): il foglio di «Salta» da «Adesso», dalla giornata, dalla mappa e dalla navigazione; «Rimandala» sul foglio di una tappa saltata; evento `tappa_rimandata` | ✅ 25 novembre 2026, da provare sul telefono |
| **CR-06 · Google al posto di Geoapify** | Il tetto finito a Copenaghen; Google per mappa, ricerca, orari, tragitti e guida ([ADR-014](tecnico/adr/014-google-maps-platform.md)). **Passi 1–4 costruiti il 26 novembre 2026**: la ricerca dei posti, la mappa di Google, il dettaglio con «Info» e «Mappa», la guida a piedi con il Navigation SDK (tela, 159–163, 165); l'app chiede iOS 17. Geoapify non c'è più. **Passo 5, il 27 novembre 2026**: il rinnovo delle coordinate prima dei 30 giorni (migrazione `rinnovo_coordinate` applicata e provata sul server il 27 novembre 2026, ma non registrata in `schema_migrations`: l'editor SQL non la registra; funzione `mappe` pubblicata) | Fatta |
| **CR-07 · I tragitti e i mezzi** | Tempi fra le tappe, con mezzi pubblici, bici, monopattino, auto, taxi ([04](prodotto/04-itinerario.md), 34–39; [ADR-015](tecnico/adr/015-i-tragitti.md)). **Passo 1, il 27 novembre 2026**: il mezzo nella tappa (migrazione `mezzo_della_tappa`, applicata il 27 novembre 2026 dall'editor SQL, non registrata, prova passata sul server), il prompt che lo chiede, i tragitti sulla giornata con la stima nostra, «Come ci vai?» e «Non ci stai» (tela, 166–168). **Il 28 novembre**, dopo la prova dell'utente: il mezzo si sceglie nel foglio della tappa («Come ci arrivi?») e durante la guida, che ora guida anche in bici e in auto (con i mezzi apre i passi); la pillola si vede soltanto (tela, 170–172). **Passo 3, il 28 novembre**: i mezzi pubblici a passi (tela, 164), da dove si è arrotondato a 100 m, con la funzione `mappe` (`/mappe/mezzi`, Routes API), pubblicata e provata sull'iPhone il 28 novembre. **Passo 2 ripensato, il 28 novembre**: «Chiedi a Google» nel foglio della tappa (tela, 173) e le app di taxi e monopattino nella guida (tela, 174); la funzione `mappe` è stata ripubblicata con `/mappe/tragitto` (verificato il 28 novembre), e gli indirizzi delle app vanno provati sul telefono: Uber funziona; il 28 novembre aggiunti `voiapp` (documentato) e più candidati per Lime e Dott, da riprovare. Coi mezzi è la stessa schermata della guida, coi passi di Google sopra la mappa (tela, 164): contro la lettura delle condizioni europee, **domanda 33 per l'avvocato, da decidere prima di pubblicare l'app**. «Adesso» che propone il mezzo più veloce è arrivato con la CR-05, passo 1 (28 novembre 2026) | Fatta |
| **CR-05 · Adesso sa quando partire** | Non mostrare come imminente una tappa fra quattro ore; notifiche, anche dalla posizione ([09](prodotto/09-durante-il-viaggio.md), 13–17). **Passo 1, il 28 novembre 2026** (tela, 177–180): il tempo libero, «Parti fra…» un quarto d'ora prima dell'ora di partire, il tragitto da dove si è (posizione a 100 m, di nuovo dopo 300 m, solo con «Adesso» aperta), «Portami», «Come ci vai?» e il mezzo più veloce quando non si arriva (regola 17, che chiude anche l'ultimo pezzo della CR-07); eventi `partito_da_adesso` e `tragitto_sistemato` con `da: adesso`. Nessuna migrazione. Da provare camminando. **Passo 2, il 29 novembre 2026** (tela, 83, 84): la notifica «Parti fra 10 min per …», dieci minuti prima dell'ora di partire, dal tragitto dalla tappa prima; si spegne a parte e apre «Adesso». Da provare in viaggio: che arrivi all'ora giusta. Resta il passo 3 (le notifiche con la posizione «sempre», regola 16, che aspetta la domanda 27 per l'avvocato) | Passi 1 e 2 fatti |
| **CR-02 · La mappa di dove sei** | La mappa sulla zona in cui si è ([08](prodotto/08-mappa.md), 8). **Costruita il 29 novembre 2026** (tela, 159): «Dove sei», «Oggi», «Viaggio»; la linea dritta da te alla tappa dopo con la stima; evento `vista_mappa_scelta`. Da provare camminando | Fatta |
| **CR-03 · Qui vicino e gli orari** | Locali vicini, aperti o chiusi, e gli orari ([08](prodotto/08-mappa.md), 9–10). **Passo 1, il 29 novembre 2026** (tela, 181–184): «Qui vicino» da «Adesso» e dalla tappa, con `/mappe/vicino` (Nearby Search, contata come ricerca); eventi `qui_vicino_cercato` e `locale_vicino_scelto`. **La funzione `mappe` va ripubblicata.** Da verificare il costo: Nearby Search con gli orari è Enterprise, 1000 gratis al mese per tutta l'app. **Passo 2, gli orari delle tappe, il 29 novembre 2026** (tela, 185–186): `/mappe/orari` quando si aggiorna il viaggio, una volta per posto e per giorno, per le tappe da fare dei prossimi sette giorni; si tiene solo il verdetto; giornata in giallo, proposte nel dettaglio; eventi `orari_controllati` e `tappa_spostata_quando_aperta`. **La funzione `mappe` va ripubblicata** (anche per `/orari`). Da guardare: quanto costano gli orari (Enterprise: ogni posto ogni giorno, per ogni persona del gruppo), e se le feste servono (`currentOpeningHours`) | Costruita, da provare |
| **CR-01 · La guida** | Storia e curiosità dei luoghi vicini ([09](prodotto/09-durante-il-viaggio.md), 18). **Costruita il 30 novembre 2026** ([ADR-016](tecnico/adr/016-i-racconti-dei-luoghi.md); tela, 187–191): voci di Wikipedia, schede scritte da Claude Haiku 5.5 con la funzione `racconti`, tetto di 20 al giorno. **Da fare per l'utente**: il segreto `ANTHROPIC_API_KEY`, la migrazione `20261130090000_racconti.sql` (con la prova `supabase/tests/racconti.sql`), pubblicare la funzione `racconti`. Da guardare: «vicino» con la posizione a ~100 m; la voce su Android mai provata | Costruita, da provare |
| ~~**CR-08 · Il viaggio raccontato**~~ | Un riepilogo in stile Wrapped, con i traguardi animati ([10](prodotto/10-chiusura-e-ricordo.md), 10–14). **Costruito il 4 dicembre 2026** (tela, 192–202): il racconto alla chiusura al posto del riepilogo, dal passaporto e dal riepilogo; i momenti dalle foto del telefono (canale `trolley/foto`, mai fuori) o dal programma; l'immagine per le storie; la notifica del giorno dopo. Eventi `racconto_viaggio_aperto`, `racconto_viaggio_visto`, `momenti_scelti`, `racconto_viaggio_condiviso`, `permesso_foto`. **Da provare sull'iPhone** con un viaggio vero e le sue foto; il canale delle foto su Android non è mai stato aperto su un telefono | ✅ 4 dicembre 2026, da provare sul telefono |
| ~~**I modelli di Apple per i racconti**~~ | Chiesto dall'utente il 4 dicembre 2026, provato sull'iPhone lo stesso giorno: non inventa, ma scrive peggio. **Deciso: si resta su Haiku 5.5** ([ADR-016](tecnico/adr/016-i-racconti-dei-luoghi.md#alternative-considerate-i-modelli-di-apple-4-dicembre-2026)) | ✅ 4 dicembre 2026 |

**Da verificare prima di costruire con Google** ([ADR-014](tecnico/adr/014-google-maps-platform.md)):

| Voce | Perché conta | Quando |
|---|---|---|
| **Le condizioni EEA di Google Maps Platform**, sul testo | Il 26 novembre lette sulle pagine per sviluppatori: i vincoli e le scelte sono in [ADR-014](tecnico/adr/014-google-maps-platform.md). Resta da leggere a mano il testo vero, e gli usi permessi di Places, e la domanda 31 per l'avvocato. Il 25 novembre la pagina non si era lasciata leggere dagli strumenti automatici. Fonti indirette: i contenuti di Places (nomi, orari) non si mostrano con nessuna mappa, e le istruzioni delle Routes API nemmeno. Decide se «Qui vicino» resta un elenco, se il percorso a passi dei mezzi si può mostrare accanto alla mappa, e se la guida dentro Trolley con il Navigation SDK ci rientra. Da leggere a mano nel browser | Prima della CR-06 |
| **Il prezzo del Navigation SDK** oltre le 1000 destinazioni al mese | Le fonti dicono 25 $ ogni 1000 o la metà: serve per il budget della demo | Prima della demo |
| **Il Navigation SDK e i mezzi pubblici** | Per quanto se ne sa non li guida: per questo i mezzi sono un percorso a passi | Prima della CR-07 |
| ~~**Il plugin Flutter del Navigation SDK**~~ | Visto il 26 novembre 2026: lo mantiene Google, 0.13 beta, e i segni della tela ci si disegnano. Porta il suo Maps SDK, quindi ha preso anche il posto di `google_maps_flutter` ([ADR-014](tecnico/adr/014-google-maps-platform.md), passo 4) | ✅ |
| **La quota del Navigation SDK nella console di Google** | Il tetto unico delle guide: 1000 destinazioni al mese, poi Google dice `quotaExceeded`. L'API «Navigation SDK» va anche accesa nel progetto e permessa alle chiavi iOS e Android | Prima di guidare davvero |
| **La guida provata camminando** | Le prove la fingono: l'intestazione di Google, quanto manca, l'arrivo che apre «Sei qui», lo schermo spento, «Fine» a metà strada vanno visti su un telefono, a piedi | Subito, sull'iPhone |
| **La guida e la mappa su Android** | Il plugin chiede API 24 e il desugaring `nio`, già messi; il primo APK con la guida non è mai stato aperto su un telefono | Con il primo telefono Android |
| **Il segreto `GEOAPIFY_CHIAVE`** | La funzione `mappe` non lo legge più dal 26 novembre 2026: si può togliere dal server, e chiudere l'account di Geoapify | Quando si vuole |
| ~~**I contenuti di Google dati a un modello**~~ | Superato il 30 novembre 2026: la scheda della guida (CR-01) si scrive solo dalla voce di Wikipedia, e i luoghi sono le voci di Wikipedia ([ADR-016](tecnico/adr/016-i-racconti-dei-luoghi.md)) | ✅ |
| **Il budget della demo** | Per ora il tetto è unico per tutta l'app, alle quote gratuite: chi lo consuma lo consuma per tutti | Prima della demo |

### Le richieste dell'11 dicembre 2026

Dall'elenco dell'utente, con la sua numerazione ([piano](piano-di-costruzione.md#le-richieste-dell11-dicembre-2026)).

| Voce | Cosa la chiude | Quando |
|---|---|---|
| **L'ordine** | Lo sceglie l'utente. Proposta: CR-09 e CR-12 insieme (sono gli inviti, e la CR-09 è piccola), i due bug di Android, poi la CR-10, che è la più grande | Prossimo passo |
| ~~**CR-12: monouso o per più persone**~~ | Trovato: togliere qualcuno ritirava tutti i link validi, e il viaggio di prova ne ha tolti e fatti rientrare. Scelto dall'utente l'11 dicembre 2026: per più persone, con il ritiro mirato. Costruita con la CR-09 | ✅ |
| ~~**Applicare la migrazione `20261211090000_inviti`**~~ | Applicata dall'utente l'11 dicembre 2026, `partecipanti.sql` passata sul server; verificati in sola lettura la regola «lo ritira chi è responsabile», le colonne `invito_id` e `tolto_il` e le due funzioni nuove | Fatto |
| **CR-10: la misurazione col consenso** | Cambia la risposta alla domanda 3 per l'avvocato ([per la revisione](legale/per-la-revisione.md)): non più accesa con l'opposizione, ma spenta finché la persona non dice sì. Le soglie di [discovery](discovery/03-ipotesi-da-validare.md) si calcolano solo su chi acconsente: da dire nelle ipotesi | Con la CR-10 |
| **CR-10: quali interessi, quale tutorial** | Da disegnare sulla tela prima di costruire (regola 9): le domande sugli interessi (si legano ai gusti del profilo pubblico, 5.3?) e le schermate del tutorial | Con la CR-10 |
| ~~**BUG-01, la Community su Android**~~ | Non è un errore: l'APK era aperto con un account che non è del team, e l'11 dicembre 2026 la parte pubblica è «chiusa», quindi la voce manca per regola (11, regola 1). Confermato dall'utente l'11 dicembre 2026 | Chiuso |
| **BUG-02, le sottolineature su Android** | Corretto l'11 dicembre 2026: su Android l'app è sotto MaterialApp, e la barra, fuori dalle pagine, ereditava la doppia sottolineatura gialla dello stile mancante. `Testi.voceBarra` la toglie, con una prova. Da riprovare con l'APK nuovo | Con un telefono Android |

### Le live activity e i widget, chiesti dall'utente il 4 dicembre 2026

Per chi è in giro e non ha voglia di aprire l'app. Proposte di Claude: la giornata in tasca con «Fatta» e «Salta» sullo schermo bloccato; «Scendi fra 2 fermate» coi mezzi; il posto che chiude; il tempo libero; «Ascolta» il racconto vicino a un luogo; il biglietto di adesso (con Face ID, mai il codice sullo schermo bloccato); «+ Spesa» nel Centro di Controllo o sul tasto Azione; i widget del budget del giorno e di prima di partire.

**Provato sull'iPhone il 4 dicembre 2026**, con un'app di prova fuori dal repository e il team gratuito:

| Cosa | Esito |
|---|---|
| Gruppo di app (app, widget e controllo leggono gli stessi dati) | ✅ si firma con il team gratuito; il widget lo legge |
| Live activity avviata dall'app | ✅ |
| «Fatta» toccato sullo schermo bloccato | ✅ fa partire l'app in sottofondo, che legge la posizione (±10 m, permesso «mentre usi l'app») e aggiorna la live activity: una tappa segnata così può contare per la verifica, e il gesto passa dall'app, dove sta la coda |
| Controllo «+ Spesa» nel Centro di Controllo | ✅ gira nell'estensione dei widget, senza aprire l'app, e scrive nel gruppo: il gesto va messo in una coda che l'app svuota (regola 7) |
| Avvio della live activity senza aprire l'app | ❌ senza il programma sviluppatori (push): parte quando si apre «Adesso» |

| Voce | Cosa la chiude | Quando |
|---|---|---|
| **Quali costruire** | Scelte dall'utente il 4 dicembre 2026: la giornata in tasca (con il posto che chiude e il tempo libero dentro), «Scendi fra 2 fermate» coi mezzi, «+ Spesa» nel Centro di Controllo. Disegnate sulla tela lo stesso giorno (203–210, nota n42). **Costruite l'11 dicembre 2026** ([ADR-017](tecnico/adr/017-fuori-dall-app.md)) | ✅ |
| **Provarle sull'iPhone** | Se i tasti dello schermo bloccato segnano la tappa ad app chiusa, se la vista cambia da sola all'ora giusta, se il controllo «+ Spesa» apre l'app | Subito |
| **Le fermate senza la posizione in sottofondo** | Coi mezzi le fermate si contano dalla posizione dell'ultima volta che l'app ha girato, poi dall'orario: in tasca possono sbagliare. Per contarle davvero serve la posizione in sottofondo, che ADR-014 non usa | Dopo la prova |
| **Avviarla senza aprire l'app** | Il programma sviluppatori di Apple (push) | Con l'account a pagamento |
| **Android** | Nulla: per ora non si mostra niente. La notifica fissa di Android è l'equivalente | Dopo la beta iOS |
| **Coi mezzi il percorso non compare** | Visto dall'utente l'11 dicembre 2026 a Milano, cambiando mezzo durante la guida verso il Duomo: la funzione `mappe/mezzi` risponde 200 tre volte, ma la schermata non mostra il percorso. Da capire cosa si vede (un messaggio, l'attesa senza fine, la mappa senza linea) e cosa risponde Google | Rimandato dall'utente |
| **Unbounded nella live activity** | Usa il carattere arrotondato del sistema: Unbounded va messa anche nell'estensione | Rifinitura |

### Le prossime, chieste dall'utente il 26 ottobre 2026

Costruite il 1° novembre 2026 come G.3 ([decisioni](decisioni/prodotto.md#le-note-scritte-a-mano-la-barra-più-morbida-il-mappamondo-nuovo-1-novembre-2026); tela, 139–145).

| Voce | Cosa ha detto l'utente | Quando |
|---|---|---|
| ~~**Le note scritte a mano**~~ | «Ok»: una nota del viaggio scritta da sé (il codice del wifi, il treno delle 15:20) | ✅ 1° novembre 2026 |
| ~~**La barra più morbida**~~ | La pillola che segue il dito «mi sembra troppo meccanica, vorrei qualcosa più smooth» | ✅ 1° novembre 2026, da provare sul telefono |
| ~~**Il mappamondo da rifare**~~ | Il mappamondo «mi sembra ancorato allo stile di 30 anni fa» | ✅ 1° novembre 2026, da provare sul telefono |

### Rimasto fuori dalle note, dalla barra e dal mappamondo

| Voce | Perché aspetta | Quando |
|---|---|---|
| **Rivedere sulla tela 139–151** | Disegnate e costruite insieme il 1° novembre 2026; 144 e 146–151 rifatte l'8 novembre | Prima di chiudere G.3 |
| **Con VoiceOver la scheda di un paese non si raggiunge** | A tutto schermo un paese si sceglie col dito; con VoiceOver si apre il globo («Apri a tutto schermo», dall'8 novembre), ma i paesi si guardano dall'elenco del mappamondo piccolo | Prima della beta |
| **Il globo a tutto schermo non segue le copie che cambiano** | Riceve i viaggi quando si apre: un viaggio chiuso mentre è aperto compare alla prossima apertura | Se capita davvero |
| **Le molle della barra si giudicano col dito** | Le rigidità dei due bordi e della lente sono scelte di Claude, provate con le prove automatiche: la sensazione si giudica sull'iPhone | Dopo la prova dell'utente |
| **Le note senza rete** | Scrivere una nota richiede la rete: non è uno dei quattro gesti offline (02 tecnico). Chi è in viaggio senza rete e vuole segnarsi il codice del wifi non può | Se H4 lo chiede |
| **I puntini del mappamondo si calcolano sul telefono** | Dodicimila punti contro i confini, una volta, fuori dal filo dell'interfaccia, quando si apre il primo globo: sull'iPhone un attimo, su un telefono vecchio forse di più. Si potrebbero scrivere in `assets/` da `tool/genera_confini.dart` | Se si vede un ritardo |
| **Le molle e il giro del mappamondo si giudicano col dito** | L'apertura sotto le dita, la molla che la finisce, il volo con l'arco, il giro piano e la bandiera che sventola (tela, 149–151) sono scelte di Claude, provate con le prove automatiche e con i fotogrammi resi dall'app | Dopo la prova dell'utente |
| **Le bandiere con uno stemma si leggono poco** | Un paese piccolo ha pochi puntini: le strisce si riconoscono, uno stemma (il Portogallo) diventa un puntino di un altro colore. I paesi lontani dal loro contorno principale (la Sicilia, le isole) prendono il colore del bordo della bandiera | Se l'utente lo nota |
| **Il globo che gira da solo ridisegna sempre** | A riposo il mappamondo gira piano, e lo schermo si ridisegna a ogni fotogramma finché è aperto. Sul telefono non pesa; si potrebbe fermare dopo un minuto senza dita | Se la batteria ne risente |
| **Le città sul mappamondo** | La tavola 144 dice «15 città» ma il globo mostra i paesi: una città vista potrebbe essere un punto più luminoso | Se l'utente lo vuole |

### Rimasto fuori dagli orari, dall'eliminare e dal budget

Costruiti il 26 ottobre 2026 ([decisioni](decisioni/prodotto.md#gli-orari-delle-tappe-e-la-linea-del-tempo-26-ottobre-2026); tela, 127–138). Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| ~~**Le due migrazioni del 26 ottobre**~~ | `elimina_viaggio` e `budget`, applicate dall'utente il 27 ottobre 2026, registrate fra le versioni del server; le prove `elimina_viaggio.sql` (5) e `budget.sql` (4) passano sul server | ✅ |
| **Trascinare una tappa in un altro giorno** | Sulla linea del tempo si sposta dentro la giornata; per cambiare giorno c'è il foglio della tappa (anche la voce di sopra, della 1.2) | Se la beta lo chiede |
| **Il server non fa rispettare gli orari** | Due salvataggi quasi insieme possono sovrapporsi: la giornata lo mostra in rosso, come una tappa arrivata senza rete. Farlo rispettare al server vorrebbe dire le regole di dominio in due posti (CLAUDE.md, regola 4) | Se capita davvero |
| **Il budget di ciascuno è su un telefono solo** | Sta nelle impostazioni del telefono: cambiando telefono, o con due telefoni, si rimette | Se la beta lo chiede |
| **Avvisi del budget** | «Siete a metà budget a metà viaggio» sarebbe una notifica locale possibile, ma le spese degli altri arrivano solo aprendo l'app | Con le notifiche dal server |
| **La prima ora proposta, le 9, e l'ordine delle proposte** | Scelte di Claude scrivendo le regole (04, regole 19 e 22) | Da confermare guardando la tela, 128–129 |

### Rimasto fuori dalle sezioni

La barra sola che resta, il Passaporto come sezione e il profilo dall'avatar sono costruiti il 17 ottobre 2026 ([decisioni](decisioni/prodotto.md#le-sezioni-la-barra-e-il-profilo-17-ottobre-2026), [ADR-013](tecnico/adr/013-le-sezioni.md); tela, 122–126). Restano:

| Voce | Perché aspetta | Quando |
|---|---|---|
| **Le tavole di prima hanno ancora la barra vecchia** | Sulla tela le schermate disegnate prima del 17 ottobre mostrano «Profilo» in fondo alla barra, e la 64 il profilo col passaporto. La nota n28 dice di leggerle come la 122; ridisegnarle tutte non cambia niente da costruire | Se l'utente vuole la tela in ordine |
| **Android** | Indietro dalla sezione torna a Viaggi, e le prove lo controllano, ma un telefono Android non l'ha mai provato, né con il gesto predittivo | Con Android |
| **L'archivio di un'idea apre il viaggio sopra la barra** | L'archivio è una schermata di lavoro, e un'idea aperta da lì si apre sopra la barra invece che nella sezione. Per tornare alla sezione basta Indietro | Se qualcuno lo segnala |
| **Il mappamondo dal riepilogo** | «Grattalo sul mappamondo», dal riepilogo, apre il mappamondo sopra il riepilogo, senza barra: è una deviazione, e Indietro torna al riepilogo | Se qualcuno lo segnala |

### Impianto di sicurezza del matching — stima

Il matching è nella prima release, e con esso una lista di lavori che prima erano "dopo". Questa è la stima, per una persona sola su iOS.

| Voce | Stima |
|---|---|
| Segnalazione di profilo e contenuto: modulo, coda di gestione, stati | 3–4 giorni |
| Blocco reciproco: invisibilità bidirezionale in ricerca, profili, messaggi | 2–3 giorni |
| Viaggi futuri mai esposti, anche nei profili pubblici e nella ricerca | 1 giorno |
| Verifica del numero di telefono (codice via SMS attraverso un servizio esterno) | 2–3 giorni |
| Età: raccolta della data di nascita, blocco della parte pubblica sotto i 18 | 1 giorno |
| Processo di moderazione scritto, più gli strumenti minimi per applicarlo (sospendere, rimuovere) | 2–3 giorni |
| Contatto raggiungibile e instradamento delle segnalazioni | mezza giornata |
| Condizioni d'uso e informativa aggiornate | 1–2 giorni, più la revisione legale |
| Modalità "chi c'è adesso in città", versione smussata | 3–4 giorni |
| **Totale** | **16–22 giorni, cioè 3–4 settimane e mezzo** |

Fuori da questa stima restano due cose: il **tempo ricorrente di moderazione**, che non finisce al rilascio, e l'eventuale **valutazione d'impatto sulla protezione dei dati**, che la modalità in tempo reale con ogni probabilità richiede.

### Deep link differito — da provare per primo

L'invito è un link che apre l'app se installata e la pagina dello store se non lo è; dopo l'installazione l'app deve aprire **quel** viaggio. È un meccanismo da scegliere e da verificare sul campo, e si rompe in silenzio: nessun errore, semplicemente l'invitato installa e si ritrova davanti a un'app vuota.

Siccome H3 è l'unico canale di acquisizione e non ha un piano B, questo è il pezzo che va costruito e provato **per primo**, prima di qualunque funzione.

### La conseguenza sul calendario

L'obiettivo dichiarato è **sei mesi alla beta**, su uno scope che la visione stima già in nove. Aggiungere tre settimane e mezzo non rompe un piano solido: rende esplicito che il piano non lo era. Va detto che togliendo gli esperimenti preliminari si sono liberate un paio di settimane, che però non compensano — quelle servivano a evitare di costruire la cosa sbagliata, non a costruire più in fretta.

**Decisione presa: beta in due ondate.** Le alternative erano spostare la data di un mese, oppure tenerla tagliando qualcosa — e l'unico candidato al taglio sarebbe stato il matching, che era stato rimesso dentro apposta.

**Come funziona.**

- **Fase interna**, prima di tutto: solo il team. Serve a vedere se l'app regge un viaggio vero, non a validare niente — i suoi numeri restano fuori da ogni soglia.
- **Ondata 1**, alla data prevista: tutto tranne la parte pubblica. Viaggi, stato idea e stato definito, itinerario, spese, liste, documenti, funzionamento senza rete, passaporto e mappamondo. Nessun profilo pubblico e nessun matching, quindi **nessuna voce di sicurezza è bloccante**.
- **Ondata 2**, quattro-sei settimane dopo: profilo pubblico, matching, modalità città, con tutto l'impianto di sicurezza.

**Perché è meglio delle altre due.**

- La beta **non slitta**. Si comincia a raccogliere dati su H1, H2, H3, H4 e H5 un mese prima.
- La funzione più rischiosa del prodotto non esce il primo giorno davanti a sconosciuti, ma davanti a persone che hai già visto usare l'app per un mese. Se qualcosa va storto, va storto in piccolo.
- L'impianto di sicurezza si costruisce **mentre** l'ondata 1 è già in mano alla gente: non è tempo morto, è tempo in cui stai già imparando qualcosa.
- H6 e H7 si misurano lo stesso, su una finestra più corta. H7 aveva già sei mesi davanti, che restano abbondanti.

**L'unico costo**: gli utenti dell'ondata 1 vanno riavvisati quando esce la parte pubblica, e il loro profilo nasce vuoto. Si risolve con un messaggio.

---

## Da misurare

| Punto | Cosa lo chiude | Quando |
|---|---|---|
| Quali funzioni sono davvero premium, e quali stanno dal lato "viaggio" e quali dal lato "persona" | I numeri di **H1** in beta: quali funzioni vengono usate davvero. Sono le candidate naturali al premium, ma sono anche quelle che rendono l'app utile a tutti. La tabella attuale è una prima passata di esempi | Beta, ondata 1 |
| Se €24,99/anno è il prezzo giusto | Misurazione in beta. Il criterio è già scritto: deve convenire a chi fa tre viaggi l'anno | Beta |
| Se Marco diventa il Giulia del prossimo viaggio | Quanti utenti arrivati da invito creano poi un viaggio proprio. Se è basso, gli inviti portano utenti ma non organizzatori, e la crescita si ferma alla prima generazione | Beta |
| Se 10 collegamenti reciproci su 100 utenti è la soglia giusta | I numeri veri dei primi mesi di parte pubblica | Ondata 2 |
| Se i coefficienti di peso dei viaggi distinguono qualcosa | Il mix reale dei primi cinquanta viaggi. Se è quasi tutto breve, il peso non sta distinguendo niente e tanto vale contare i viaggi | Dopo 50 viaggi |
| Se il bundle di gruppo serve, e a che prezzo | Un segnale da **H6**. Il numero che reggerebbe è €19,99 per l'intero viaggio | Dopo la beta |
| Quali modelli suggerire, nome per nome | Vive nella tabella `configurazione` di Supabase, chiave `modelli_suggeriti` (ADR-010), non nel codice: si aggiorna dal pannello quando cambiano i modelli | Continuo |
| Il nome definitivo del prodotto | "Trolley" è un nome in codice. Nessun investimento sull'identità visiva prima | Prima del lancio pubblico |

### Dalla tela di Claude Design

La grafica viene dalla tela "Trolley — design dell'app", stile «Biglietti» ([ADR-007](tecnico/adr/007-interfaccia-e-liquid-glass.md), revisione del 2026-10-02). Quello che l'app non fa ancora come la tela, e perché:

| Voce | Perché aspetta | Quando |
|---|---|---|
| **Foto della destinazione sul biglietto** | La tela attacca una piccola foto, storta, sulla carta d'imbarco del viaggio in corso. Serve un fornitore di immagini (licenza, attribuzione, costo), dietro un'interfaccia come gli altri servizi esterni ([04](tecnico/04-integrazioni.md)). Intanto il biglietto vive senza: il codice di tre lettere basta a riconoscerlo | Da scegliere il fornitore |
| **Tema scuro** | La tela è solo chiara, e l'app pure: col telefono in scuro resta chiara | Quando la tela disegna lo scuro |
| **Le schermate delle fasi 2.2–6 sono disegnate, non ancora riviste** | Disegnate il 4 ottobre 2026 sulla tela (34–87, una fila per fase, più le notifiche) perché le correzioni arrivino prima di costruire. Ogni fila ha una nota arancione con le scelte e le domande aperte (per esempio: i rimborsi nei saldi, quali traguardi, «cosa ti piace» nel profilo pubblico). Quando si costruisce una fase si rilegge la sua fila: l'utente può averla corretta | Prima di costruire ciascuna fase |
| ~~**Community nella barra in basso**~~ | Fatto nella 5.3: la barra la mostra quando c'è la parte pubblica | ✅ Fase 5.3 |
