# Decisioni di prodotto

Le scelte già prese, con il motivo per cui sono state prese. Non sono ipotesi da validare: il costo è accettato in partenza e non serve un test per autorizzarle.

Vivono qui e non dentro i documenti di discovery perché una decisione non è una domanda: metterle insieme rendeva illeggibili entrambe.

---

## Struttura del viaggio

### Due stati: idea e definito

Date e orari **non sono obbligatori per creare** un viaggio: bastano la destinazione e un periodo qualsiasi ("agosto", "un weekend di primavera") e il viaggio esiste. È così che la fase "decisione" sta in piedi accanto allo scheletro.

Diventano obbligatori per passare allo stato **definito**, ed è quel passaggio a sbloccare il resto del prodotto.

| | Stato **idea** | Stato **definito** |
|---|---|---|
| Cosa serve | Destinazione e un periodo approssimativo | Date, giorni, orari di arrivo e partenza |
| Cosa c'è dentro | Compagni invitati, elenco di posti e idee, budget di massima, note | Tutto: itinerario per giornate, documenti agganciati ai giorni, spese, fase live |

Il criterio è uno solo: **entra nello stato idea tutto ciò che non ha bisogno di un giorno preciso.** Quello che un giorno preciso lo richiede aspetta.

### Le idee non scadono, si archiviano

Nessuna cancellazione: un'idea costa pochi byte e cancellare i progetti di qualcuno è il modo più veloce di perdere la sua fiducia. Nessun limite al numero di idee aperte.

Un'idea è **abbandonata** quando il periodo che indica è passato senza che sia diventata definita — niente timeout arbitrario, così un'idea nata a gennaio per agosto resta viva sette mesi, com'è giusto. Per le idee senza nessun periodo indicato, 12 mesi.

A quel punto, dopo un sollecito ("questo viaggio è ancora un'idea?"), l'idea finisce **in archivio**: resta consultabile e recuperabile, ma sparisce dalla vista principale, che così rimane pulita.

I 12 mesi del piano gratuito partono dalla **chiusura** del viaggio, quindi un'idea non si chiude mai e non viene mai alleggerita.

### Il periodo si sceglie, non si scrive

Il periodo di un'idea si sceglie fra **i dodici mesi che vengono e le quattro stagioni che vengono**, oppure "non lo so ancora". Non si scrive a mano.

Il motivo è la regola dell'archivio: un'idea ci va quando il suo periodo è passato, e "un weekend di primavera" scritto a mano non dice quando passa. Un mese o una stagione sì. "Non lo so ancora" vale dodici mesi dalla creazione, come già deciso.

Sul server il periodo resta testo, nella forma in cui si legge — `agosto 2027`, `estate 2027`, `inverno 2027–28` — e l'app sa rileggerlo. Le stagioni sono quelle meteorologiche, tre mesi interi ciascuna: l'inverno comincia a dicembre e prende il nome da due anni. Quello che si perde è la sfumatura del "weekend": si recupera con le note dell'idea, quando ci saranno.

### Come si avvisa prima di archiviare

"Prima di archiviare si avvisa, una volta sola" diventa così:

- **Il sollecito compare nelle ultime due settimane del periodo**, e dopo: sulla scheda nell'elenco ("Ancora un'idea?") e dentro l'idea, con il giorno in cui andrà in archivio. È un avviso che sta dove si guarda, non una notifica che interrompe: quella arriva con le notifiche ([14](../prodotto/14-notifiche.md)), ed è arrivata il 16 ottobre 2026 («Le notifiche, prima parte»).
- **L'idea va in archivio quando il periodo è passato e il sollecito è stato visibile da almeno due settimane.** Chi riapre l'app dopo mesi non trova l'idea già sparita: trova il sollecito, e due settimane per decidere.
- Il sollecito si conta **per telefono**: è la persona che deve averlo visto. Un periodo cambiato vuole un sollecito nuovo.

Dall'archivio un'idea si riprende con un periodo nuovo — quello vecchio è passato — oppure fissando direttamente le date.

### "In corso" e "chiuso" li decide il calendario

Un viaggio definito è **in corso** dal primo all'ultimo giorno ed è **concluso** dal giorno dopo: l'app lo ricava dalle date ogni volta che lo mostra, senza scrivere niente. Sul server lo stato resta "definito" finché non arriva la chiusura ([piano di costruzione](../piano-di-costruzione.md), 4.1), che ha conseguenze sue — verifica, traguardi, riepilogo — e allora lo scriverà.

### Tetto strutturale alle tappe, invece di un campanello d'allarme

Nessun monitoraggio di chi mette troppe tappe: ognuno riempie il viaggio come vuole. Il limite è nel modello — ogni tappa ha un tempo stimato, e se la somma sfora la giornata la tappa non si aggiunge.

E il tetto non è un generico "24 ore": è **la finestra reale del giorno**, che lo scheletro conosce già dagli orari di arrivo e partenza. È l'esempio migliore del perché lo scheletro viene prima di tutto il resto.

*Da risolvere in fase di design*: se il tempo stimato è obbligatorio diventa un campo in più sul gesto più frequente dell'app — esattamente quello che H2 misura. Va precompilato con una durata sensata da correggere, non chiesto a vuoto.

**Risolto nella fase 1.2: la durata la propone il tipo.** Ogni tappa ha un tipo, e il tipo porta la sua durata: visita 1 h 30, museo 2 h, pasto 1 h 30, passeggiata 1 h, spettacolo 2 h, escursione 4 h, pausa 30 min, altro 1 h. Una tappa nuova nasce visita, quindi con 1 h 30 già scritta; si corregge di un quarto d'ora alla volta. Cambiare tipo cambia la durata finché la persona non l'ha toccata a mano. Il tipo serve anche a riconoscere la tappa a colpo d'occhio, con un colore e un'icona. Le tappe che arriveranno da un itinerario incollato (1.6) possono non averlo.

**Quando una tappa non entra** si dice quanto manca e si propone, nell'ordine: accorciarla al tempo che resta (se resta almeno un quarto d'ora), metterla nel giorno più vicino in cui entra così com'è (a pari distanza, quello dopo), o togliere qualcosa dalla giornata. Una tappa che resta nel suo giorno e non si allunga non si rifiuta mai, anche se la giornata è già troppo piena: quella si sistema togliendo, non bloccando chi corregge un titolo.

### Le tappe si segnano dal primo giorno, con un tocco

Il gesto da cui dipende la verifica deve costare un tocco ([09](../prodotto/09-durante-il-viaggio.md), regola 10). Nella giornata le tappe sono **punti numerati collegati, come un percorso su una carta**: toccare un punto lo segna fatto, tenerlo premuto lo salta, ritoccarlo lo riporta da fare. Il tratto già percorso diventa verde. È uno schema dell'ordine della giornata, non una mappa: la mappa vera arriva con la 3.2, e gli stessi punti ci andranno sopra. Per riordinare c'è la vista a elenco, dove le tappe si trascinano.

I punti si segnano **dal primo giorno del viaggio**: prima non c'è niente da segnare, e toccare un punto apre la tappa. Dopo l'ultimo giorno si segna ancora, ma non conta per la verifica (04, regola 17). Durante il viaggio la prima tappa da fare della giornata di oggi è evidenziata come **prossima**.

### Modello paritario tra i partecipanti

Chiunque partecipi al viaggio può aggiungere e modificare — spese, cose da portare, tappe, documenti — e matura gli stessi traguardi di chi il viaggio l'ha creato.

Il modello è paritario **sui contenuti**, non sull'amministrazione: **rimuovere un partecipante è potere di chi ha creato il viaggio**, e solo suo. È l'unica asimmetria dell'MVP, e serve perché in un gruppo davvero paritario non esisterebbe nessuno legittimato a chiudere una situazione che va male.

L'organizzatore con poteri estesi su tutto resta invece una tipologia di viaggio a parte (viaggi di gruppo organizzati da un ente, dove l'invitato segue e non modifica) e non è nell'MVP.

### Conflitti mostrati, non risolti di nascosto

Quando due persone modificano lo stesso punto del viaggio si mostrano le due versioni affiancate e si fa scegliere, come un diff. Chi salva per primo su un viaggio vuoto fa semplicemente il primo salvataggio; dal secondo in poi si confronta.

Con il server autoritativo i conflitti nascono solo fra **due persone entrambe online** che modificano la stessa cosa: offline si può soltanto aggiungere. Si riconoscono con un controllo di versione al salvataggio, e a decidere è la persona — mai una fusione automatica, che produrrebbe una terza versione che nessuno ha scritto. Il dettaglio è in [02 — Copia locale, coda e conflitti](../tecnico/02-sincronizzazione-e-offline.md).

### Due versioni: come funziona

Scelto con la fase 2.2 (tela, file 34–36 e 88).

- **Si confronta solo quello che si cambia.** Le due versioni sono i campi che la persona può modificare: per una tappa titolo, tipo, durata, ora, luogo, giorno; per una spesa importo, valuta, data, descrizione; per una voce testo e quante; per un viaggio quando si parte (date, orari, idea e periodo). Se intanto l'altro ha solo segnato la tappa, spuntato la voce, riordinato la giornata o passato il ruolo, si salva sulla versione nuova senza chiedere niente: quei gesti non toccano quello che si stava cambiando. Se l'altro ha scritto proprio la stessa cosa, non c'è niente da scegliere.
- **Anche su campi diversi si chiede.** Se uno ha cambiato il titolo e l'altro l'ora, si mostrano le due versioni: unirle darebbe una tappa che nessuno dei due ha visto.
- **«Tieni la tua» rende la cosa esattamente come la propria scheda**, anche nei campi che aveva cambiato solo l'altro. «Tieni quella di Marco» non scrive niente: è già quella sul telefono.
- **«Tienile tutte e due» solo per le voci**: la propria diventa una voce in più. Una tappa o una spesa no — la cena da 42 o da 48 euro è una cena sola. Le note, che oggi non si riscrivono, lo avranno quando si potranno riscrivere.
- **Una cosa tolta.** Se l'altro l'ha tolta mentre la si cambiava: «Rimettila con la tua» o «Lasciala tolta». Se la si toglie mentre l'altro la cambiava, prima si vede com'è adesso: «Toglila lo stesso» o tienila.
- **Le date del viaggio** usano la stessa schermata: «Tieni la tua» le rifissa, o torna a idea, a seconda di qual era la propria versione.
- **La propria tappa deve ancora entrare.** La capienza è l'unica regola che rifiuta: se intanto il giorno si è riempito, «Tieni la tua» è spento e dice perché.
- **Chiudendo senza scegliere** si torna al foglio, con quello che si era scritto: non si perde niente. La notifica «Due versioni» per chi esce prima di scegliere arriva con le notifiche.
- **La stessa persona su due telefoni** vede «Dall'altro telefono» e «Tieni l'altra», non il proprio nome.
- **Chi e quando** sono di chi ha scritto per ultimo la cosa, anche solo segnandola: se Sara ha segnato la tappa dopo che Marco l'aveva cambiata, l'altra versione è «di Sara». È raro, e dire chi ha scritto cosa campo per campo costerebbe una cronologia che non c'è.

---

## Itinerario generato

### Prompt in uscita, risultato incollato indietro

Nell'MVP Trolley non chiama nessun modello. Costruisce un prompt dettagliato a partire dallo scheletro del viaggio, l'utente lo porta sull'LLM che già usa e paga, e incolla indietro il risultato: Trolley lo interpreta e lo rende leggibile — giorni, orari e luoghi agganciati alla mappa e alle spese. La chiamata nativa all'API arriva nella versione validata, quando esiste un budget che la regge.

Tre ragioni, in ordine di peso:

1. In beta il budget è zero, e un costo per chiamata è **variabile e senza tetto**: un ciclo sbagliato o un client manomesso si scoprono a bolletta arrivata. È la variabilità, più del livello — $20–70 l'anno a volumi da beta — a renderlo inaccettabile adesso.
2. Evita il **backend proxy**, che era la dipendenza vera dell'integrazione nativa: la chiave API non può stare nell'app, e dietro al proxy vengono quote, anti-abuso e un server da mantenere.
3. I dati del viaggio li manda l'utente dal proprio account, quindi non si aggiunge un responsabile del trattamento all'informativa — che con i documenti d'identità già in gioco non è una formalità.

Il prezzo è un cambio di app in mezzo al percorso. **Ciò che lo rende accettabile è il ritorno**: se il risultato non rientrasse in Trolley, la persona resterebbe a scorrere un muro di testo dentro l'LLM, che è esattamente l'esperienza da battere. Il parsing dell'incollato non è idraulica, è la funzione.

### Come funziona il giro (fase 1.6)

- Dalla schermata del viaggio, sotto i giorni: **«Un itinerario con il tuo assistente»**. Ci sono solo se il viaggio ha date e una meta.
- Si sceglie il **ritmo** (tranquillo, equilibrato, intenso), facoltativamente **cosa piace** (arte e musei, cibo, storia, natura, panorami, shopping, vita notturna) e una riga libera. La richiesta porta anche le tappe già in programma, perché l'assistente non le ripeta.
- «Copia la richiesta» la mette negli appunti; l'icona di condivisione la manda direttamente all'app dell'assistente. Funziona senza rete.
- «Ho la risposta» apre il foglio dove la si incolla, col pulsante «Incolla» o tenendo premuto. **Leggere richiede la rete**, perché prima si salva la nota.
- L'**anteprima** mostra le tappe giorno per giorno, già scelte nell'ordine finché entrano; le altre restano fuori e dicono quanto manca. Una giornata che sfora non si aggiunge. Se la risposta parla di un altro posto, lo dice.
- Una risposta senza tappe leggibili porta a una schermata che dice che il testo è salvo, cosa si cercava, e propone di incollarne un'altra o di copiare di nuovo la richiesta.
- Le **note** stanno nella schermata del viaggio; da una nota si rilegge l'itinerario quando si vuole.

Il formato e le ragioni tecniche sono in [ADR-010](../tecnico/adr/010-itinerario-incollato.md).

### Regola di decisione asimmetrica, scritta prima di guardare i numeri

Il giro manuale misura la domanda di itinerario generato, ma la misura bene **in una sola direzione**. Chi accetta di cambiare app, incollare e tornare indietro dimostra di volere quella funzione molto più di chi premerebbe un pulsante.

- **Utilizzo alto** = la generazione nativa è dimostrata, si costruisce appena c'è budget, senza altri test.
- **Utilizzo basso** = nessuna conclusione, perché non si distingue "non voglio un itinerario generato" da "non faccio il copia-incolla su un telefono". Non si cancella la funzione: si prova a cambiarne la forma — meno passaggi, ritorno più semplice — e si rimisura.

### Quali modelli suggerire

Si indicano modelli di **fascia medio-alta** — il livello dei modelli a pagamento dei principali assistenti, non quelli gratuiti e leggeri — perché un itinerario mediocre torna indietro come colpa di Trolley. Riferimento al momento in cui scrivo: **Claude Sonnet 5 o superiore** come soglia minima di qualità, e i modelli di punta equivalenti degli altri assistenti.

Due accorgimenti contano più della lista stessa:

1. L'elenco **non va scritto dentro l'app** ma letto da una configurazione aggiornabile da remoto. Altrimenti al primo cambio di nomi si consigliano modelli che non esistono più, e per correggere serve un rilascio su App Store.
2. Un avviso esplicito che il risultato lo produce un servizio di terzi e che Trolley non risponde della sua qualità — tenendo presente che la tutela vera non è la scritta, è che tutto ciò che arriva resta modificabile.

### Dove va speso il tempo, funzione per funzione

Non tutte le funzioni aggregate devono battere lo specialista.

| Funzione | Ambizione | Perché |
|---|---|---|
| Cose da portare | **Alla pari o meglio** | È semplice da fare bene, e legata alle date del viaggio e ai compagni è già superiore a una nota generica |
| Divisione delle spese | **Alla pari o meglio** | Stessa ragione, ed è la funzione che gli invitati toccano per prima: è lì che si gioca H3 |
| Generazione dell'itinerario | **Buona** | Non deve battere nessuno, deve non deludere |
| Documenti | **Alla pari** | Il valore è averli offline nel momento giusto, non la gestione dei file |
| Mappa e navigazione | **Utile, non la migliore** | C'è nell'MVP, navigazione compresa: vedi dove sono le tappe del giorno e ti ci porti. Non prova a battere le mappe di Google sulla qualità dei dati o sulla guida passo passo — ma sa una cosa che loro non sanno, cioè che quei punti sono le tappe di *questo* viaggio, in *questo* giorno |

---

## Community e sicurezza

### Matching nella prima release

Trovare altri viaggiatori entra nella beta: senza, la beta attraverserebbe dodici mesi senza sapere niente sul differenziatore.

Ne consegue che i presidi di sicurezza — segnalazione, blocco, verifica dell'identità, nessuna esposizione dei viaggi futuri, processo di moderazione scritto per una persona sola — sono lavoro **della prima release**. La stima è in [Punti aperti](../punti-aperti.md).

### Modalità "chi c'è adesso in città": dentro, ma smussata

Entra anch'essa nella beta, in una versione deliberatamente ridotta. Il codice è poca cosa; la responsabilità no.

**Quello che entra:**

- granularità **solo città** — mai coordinate, mai distanza, mai un puntino sulla mappa
- **attivazione esplicita per singolo viaggio**, spenta di default
- si spegne da sola alla fine del viaggio
- visibile solo a chi a sua volta l'ha attivata
- nessuno storico: non si può sapere dove eri ieri

**Quello che resta fuori** è ciò che la renderebbe pericolosa: posizione continua in background, distanza, mappa, cronologia.

Con questi paletti sono pochi giorni di lavoro invece di una funzione da riprogettare. Va però messo nel conto che **posizione in tempo reale più sconosciuti** è la combinazione che più probabilmente richiede una valutazione d'impatto sulla protezione dei dati formale.

### Collegamento reciproco, non seguito unilaterale

Ci si collega come su LinkedIn: uno chiede, l'altro accetta, e solo allora esiste un contatto. Niente seguito alla Instagram, dove si accumula un pubblico senza che nessuno abbia detto di sì.

È prima di tutto una scelta di sicurezza — il consenso è la porta d'ingresso e non un'impostazione da andare a cercare — e di conseguenza è anche la definizione di "contatto che arriva a qualcosa" nelle metriche di H7.

### Verifica dell'identità: numero di telefono

**Numero di telefono verificato** per attivare il profilo pubblico e il matching. È una barriera reale — creare account falsi in serie costa qualcosa — senza essere ostile, ed è lo standard di fatto delle app che fanno incontrare persone.

Niente documento d'identità: costa, allontana, e metterebbe in mano dati che non conviene custodire. L'email verificata da sola non basta per la parte pubblica.

*Nota di costo*: la verifica via SMS si paga a messaggio. È un costo variabile, ma **limitato dal numero di registrazioni** e non dall'uso, quindi molto più prevedibile di una chiamata a consumo. Va comunque messo un tetto.

### Età minima: 16 per l'app, 18 per la parte pubblica

**Il quadro normativo.** Il GDPR (art. 8) fissa a **16 anni** l'età in cui un minore può prestare da solo il consenso per i servizi della società dell'informazione, lasciando agli Stati la facoltà di abbassarla fino a 13: **l'Italia l'ha portata a 14**. Chi pubblica nell'Unione si trova quindi una soglia che cambia da paese a paese fra 13 e 16.

**La scelta.** Tenere **16 anni per l'app** evita del tutto la logica per paese — che per una persona sola è lavoro vero — e non costa niente sul pubblico di riferimento, visto che chi organizza viaggi ha trent'anni.

**18 anni per profilo pubblico, matching e messaggi.** Mettere in contatto sconosciuti perché viaggino insieme ricade nella stessa categoria delle app di incontri, che su App Store stanno a 17+/18+. Con minorenni raggiungibili cambierebbero classificazione, obblighi e livello di attenzione della revisione.

**Come si applica.** Data di nascita raccolta alla registrazione e non modificabile dall'utente da sola. Dichiarazione, non verifica documentale: è lo standard ed è proporzionato. Nessuna pubblicità profilata — non è prevista, ma va scritto, perché il DSA la vieta verso i minori.

> Questo è il punto in cui vale la pena farsi confermare le scelte da un avvocato prima del lancio. Trolley tratta documenti d'identità **e** mette in contatto sconosciuti: sono le due cose che alzano di più il profilo di rischio, e messe insieme non si compensano.

### Nessun controllo automatico sul tasso di accettazione

Chi manda molte richieste senza risposta non fa scattare niente: è lo stesso comportamento di chi segue cento profili privati su un social senza ricevere nulla indietro. Il numero resta visibile in aggregato come indicatore di salute, e la verifica manuale scatta sulle **segnalazioni**, non sui volumi.

---

## Inviti, documenti, valute, liste

### Invito: un link, e il viaggio si apre dopo l'installazione

Si invita condividendo un **link** con i mezzi normali del telefono — messaggi, chat, email. Il link apre l'app se è installata; se non lo è porta alla pagina su App Store, e dopo l'installazione l'app apre direttamente il viaggio a cui si era invitati.

Tecnicamente serve un **deep link differito**: dopo l'installazione l'app deve sapere a quale viaggio si riferiva il link toccato prima di scaricarla. Non è gratis, è un meccanismo da scegliere e da provare, ed è il genere di cosa che si rompe in silenzio. Siccome H3 è l'unico canale di acquisizione, se quel pezzo non funziona non c'è crescita: va provato per primo e sorvegliato sempre.

**Conseguenza sulla soglia di H3**: l'invitato **non vede il viaggio prima di installare**. Decide di scaricare sulla fiducia in chi lo invita e su quello che promette la pagina dello store, non su un'anteprima del contenuto. È la variante più esigente, e va tenuta presente quando si legge il 35%.

### Chi c'è e gli inviti: come funziona (fase 2.1)

- **Il ruolo si chiama «responsabile del viaggio».** Nei dati resta `creatore`; nell'app no, per due ragioni: il ruolo si può passare, e dopo un passaggio «ha creato il viaggio» non sarebbe più vero; e «creatore/creatrice» presuppone il genere di chi lo è, che non conosciamo. Chi ha creato il viaggio davvero resta scritto in `viaggio.creato_da`.
- **Nel viaggio, «Chi c'è» è una riga sola** sotto il biglietto: le iniziali, i nomi, chi è responsabile. Toccandola si apre l'elenco. Da soli dice «Solo tu, per ora» e invita a invitare.
- **Ogni «Invita qualcuno» crea un link nuovo.** Gli **inviti in sospeso** sono i link ancora validi: l'elenco dice quanti sono e chi ha creato l'ultimo, e si possono **ritirare tutti insieme** — è la risposta al link inoltrato a chi non doveva averlo (03, casi limite). Li ritira chiunque partecipi: non è un potere, è una difesa.
- **Chi è responsabile tocca «…» su una persona**: renderla responsabile, o toglierla dal viaggio, sempre con una conferma.
- **Togliere qualcuno ritira anche i link d'invito ancora validi**: quello con cui è entrato potrebbe essere passato di mano. Chi deve ancora entrare riceve un link nuovo.
- **Chi è stato tolto rientra solo con un link nuovo di chi è responsabile.** Con nessun altro: rientrare è l'inverso di togliere, e sta con lo stesso potere. Prima della 2.1 chi era tolto non rientrava mai, e un errore non si poteva rimediare.
- **Chiunque esce da solo.** Chi è responsabile prima sceglie a chi passare il ruolo, nello stesso gesto. Chi è responsabile ed è **da solo non esce**: il viaggio resterebbe senza nessuno. Eliminare un viaggio non è nell'MVP.
- **Uscendo, i propri documenti di quel viaggio si cancellano dal telefono**, dopo che il server ha detto sì, e la conferma lo dice prima con il numero. Uscire è una scelta: tenere file che nessuna schermata mostra più non servirebbe a niente.
- **Se ti tolgono, o esci da un altro telefono**, l'elenco dei viaggi lo dice invece di far sparire il viaggio in silenzio: perché, quante cose fatte senza rete non sono arrivate, e quanti tuoi documenti restano sul telefono, da guardare o eliminare. Qui non si cancellano da soli: non l'hai scelto tu, e possono essere il tuo biglietto.
- **Il primo minuto di chi entra da un invito** (03, regola 9): il viaggio completo, e in cima «Sei dentro!» con tre cose sue da fare — il biglietto, una spesa, le cose da portare (biglietto e spesa solo con le date). Sparisce al primo contributo, o con la ×.
- **«Non ci sono più»**: in fondo all'elenco chi è uscito o è stato tolto, senza distinguere i due casi, con quello che ha aggiunto che resta nel viaggio.
- Senza rete l'elenco si legge; invitare, togliere, passare il ruolo, uscire e vedere gli inviti in sospeso richiedono la rete, e lo dicono prima.

### Documenti: solo sul telefono

I documenti stanno in una cartella locale dell'app, non su un server.

**Quello che si guadagna**: nessun archivio da proteggere, nessun costo di archiviazione che cresce con gli utenti, e una superficie GDPR molto più piccola proprio sul dato più delicato che l'app tratta. Il backup di sistema del telefono li porta sul dispositivo nuovo, quindi cambiare telefono non li perde.

**Quello che si perde, consapevolmente**: in un viaggio condiviso **i documenti non si condividono**. Se è Giulia a prenotare per tutti, il biglietto di Marco resta sul telefono di Giulia e Marco continua a riceverlo in chat.

È una rinuncia accettata, non una svista. Trolley risolve il problema di **ritrovare** un documento nel momento peggiore — in aeroporto, senza rete, con l'imbarco fra dieci minuti — non quello di passarselo. Le alternative (un archivio nostro da proteggere, oppure un passaggio diretto fra telefoni) costavano entrambe più di quanto quel pezzo di problema valga, e la prima rimetteva in piedi proprio l'archivio di documenti d'identità che questa scelta serve a non avere.

### Documenti: come funzionano (fase 1.3)

- Si aggiungono da **scansione** (le pagine diventano un PDF), **foto** o **file**. Un'immagine si comprime e perde i metadati, compreso il luogo dello scatto.
- Ognuno serve **un giorno** (con un'ora, se si vuole) oppure **tutto il viaggio**. L'elenco: oggi, domani, tutto il viaggio, gli altri giorni, i giorni passati in fondo; dentro un giorno prima quelli con l'ora.
- Nella schermata del viaggio stanno **tutti quelli di oggi**, o se oggi non ne ha i primi tre dell'elenco: sono a un tocco.
- In un'idea non si aggiungono e non si vedono; se un viaggio torna idea, si dice quanti ne restano sul telefono.
- Tutto, anche cambiarli ed eliminarli, funziona senza rete: la rete non c'entra.
- Se il telefono non ha un codice di sblocco, l'elenco lo dice: senza, la cifratura non protegge niente.

### Dividere le spese: come funziona (fase 2.3)

Scelto con la fase 2.3 (tela, file 37–41 e 89).

- **Da soli non si parla di dividere** (06, regola 3): né nel foglio né nell'elenco. Appena nel viaggio c'è, o c'è stato, qualcun altro, la spesa dice chi ha pagato e per chi.
- **Registrare resta un gesto da due secondi**: ha pagato «tu», per «tutti» quelli che sono nel viaggio adesso, in parti uguali. Si cambia solo se serve. Le parti uguali tornano sempre al centesimo: quelli che avanzano vanno ai primi dell'elenco, uno ciascuno.
- **Importi diversi** si scrivono in un foglio a parte: si vede quanto manca, e «Registra» si accende solo quando le parti fanno l'importo pagato. Che tornino lo controlla l'app; il server controlla solo che le quote siano di qualcuno del viaggio, come il pagante.
- **Le quote viaggiano con la spesa**, anche senza rete: registrare una spesa resta uno solo dei quattro gesti, e spesa e quote arrivano insieme o niente. Cambiarle richiede la rete e la versione, come ogni modifica: chi ha pagato e per chi entrano nelle due versioni.
- **Le spese di prima della divisione** (senza quote) valgono in parti uguali fra chi era nel viaggio quando sono state registrate: chi è entrato dopo non le divide.
- **La propria parte e quanto si è pagato** stanno sotto il totale; sotto ancora, quanto ti devono o devi, che porta ai saldi.
- **Saldi: il giro più corto** (06, regola 9), nella valuta della persona con l'ultimo tasso, dicendo di quando è. Prima si accoppia chi deve esattamente quanto un altro aspetta, poi sempre il debito più grande con il credito più grande. Chi ha lasciato il viaggio resta, tratteggiato. Una spesa in una valuta senza tasso resta fuori dai saldi, e si dice.
- **«Li ho ricevuti» registra un rimborso**: una spesa pagata da chi dà i soldi, tutta per chi li riceve, segnata come rimborso, così il totale del viaggio la lascia fuori. Lo tocca solo chi riceve — chi dà legge che a segnarlo sarà chi riceve, con il suo nome — e funziona anche senza rete, perché è registrare una spesa. Un rimborso segnato per sbaglio si toglie, con la rete. I soldi passano fuori da Trolley.
- **La stessa spesa registrata da due persone** (stesso importo e valuta, a meno di dieci minuti) si segnala a chi l'ha registrata dopo: «È la stessa: togli la mia» o «Sono due spese». La seconda risposta resta su quel telefono.
- **Togliere qualcuno con un saldo aperto** lo dice nel dialogo, con quanto deve o deve ricevere e da chi. Non lo impedisce, e il saldo resta.

### Valuta e cambio: servizio esterno, ultimo valore noto offline

Il tasso di cambio arriva da un servizio esterno. Senza rete si usa **l'ultimo tasso recuperato**, dicendo esplicitamente che il valore può essere cambiato perché non è in tempo reale.

Due conseguenze: il tasso più recente entra nell'insieme dei dati essenziali offline di H4, e il servizio diventa la terza dipendenza esterna del prodotto dopo l'invio degli SMS e lo store — con un costo che, se il piano gratuito del fornitore non basta, torna a essere variabile.

### Cose da portare: una lista sola, personale, fino alla 2.4 (fase 1.5)

Nella fase 1.5 ogni persona ha **una lista per viaggio, ed è personale**: la vede solo lei, anche quando nel viaggio arriva qualcun altro. La lista del viaggio da dividere con i compagni, e chi porta cosa, arrivano con la 2.4 (più sotto).

**Perché personale e non del viaggio**: chi viaggia da solo scrive la lista per sé — lo spazzolino, le medicine. Se la lista nascesse del viaggio, il primo invitato si troverebbe davanti le cose di un altro senza che nessuno l'abbia scelto (05, regola 3). Il contrario non fa danni: quando arriva la 2.4, una voce si potrà spostare nella lista comune.

Come funziona:
- C'è anche nelle **idee**: non ha bisogno di date (05, regola 4).
- Si aggiunge dal **campo in fondo**: scrivi, invio, e il campo è pronto per la prossima. Ogni voce ha **quante** (da 1 a 99): cinque magliette sono una voce, non cinque.
- Spuntata, una voce **resta un attimo al suo posto e poi scende in «In valigia»**; non sparisce mai (regola 6). Quando è tutto dentro, il timbro **FATTA**.
- **«Rimetti tutto da mettere»** toglie tutte le spunte, per rifare la valigia al ritorno. Sono spunte: funziona anche senza rete.
- Senza rete si legge e si spunta; **aggiungere, cambiare ed eliminare richiedono la rete** (regola 5). Aggiungere una voce non è uno dei quattro gesti offline: la colonna si allarga solo se H4 lo chiede.

### La lista del viaggio: come funziona (fase 2.4)

Scelto con la fase 2.4 (tela, file 42–44).

- **Due liste, solo quando servono.** Con qualcun altro nel viaggio, in cima alle cose da portare c'è il selettore: «Del viaggio», che vedono tutti, e «Mie», che vede solo la persona (05, regole 1–3). Da soli c'è la propria e basta, come nella 1.5. Se gli altri escono e la lista del viaggio ha ancora delle voci, il selettore resta: le voci non spariscono.
- **Si apre sulla lista del viaggio**, a meno che sia vuota e la propria no: chi aveva scritto la sua lista prima che arrivassero gli altri la ritrova. Una volta aperta, la scelta non cambia da sola mentre si guarda.
- **Ogni voce del viaggio dice chi la porta**, con le sue iniziali, o «Libera». Nella voce: «Chi la porta?» — nessuno, tu, o uno di quelli che sono nel viaggio adesso. Chi è uscito non si sceglie. Chi l'ha aggiunta si legge sotto il titolo.
- **Chi spunta una voce del viaggio: chiunque.** Spuntato è spuntato (02 §2), anche quando la porta un altro: chi vede Marco mettere in valigia l'adattatore può segnarlo. Spuntare resta uno dei quattro gesti offline, nelle due liste.
- **«Chi la porta» entra nelle due versioni** (02 §3): se due persone prendono la stessa voce insieme, si mostrano tutte e due. È proprio il caso dei due caricabatterie. «Tienile tutte e due» fa nascere la voce in più nella stessa lista dell'altra, con chi la porta.
- **Spostare una voce da una lista all'altra.** Dal foglio della voce: «Spostala nella tua lista» per una voce del viaggio libera o tua (quella che porta un altro gli sparirebbe di mano); «Spostala nella lista del viaggio» per una propria, che allora la porti tu, perché la tenevi fra le tue. La spunta resta. Sul server la voce si toglie da una lista e ne nasce una nuova nell'altra, insieme o niente: chi aveva la vecchia la vede togliere, come ogni voce tolta. Quello che si è cambiato nel foglio si salva prima; se intanto un altro l'ha presa, resta dov'è e lo si dice.
- **Chi lascia il viaggio libera le voci che portava**, nel momento in cui esce o viene tolto: lo fa il server, nella stessa operazione, e ricorda chi le portava. In cima alla lista del viaggio un avviso dice «Luca ha lasciato il viaggio: Crema solare e Ombrellone, che portava, sono tornate libere», finché non si tocca «Ho capito» (su quel telefono) o qualcuno le prende. Il dialogo per uscire e quello per togliere qualcuno lo dicono prima.
- **Rifare la valigia al ritorno**: nella propria lista «…» rimette tutto da mettere; in quella del viaggio solo quello che porti tu, perché le altre spunte sono le valigie degli altri.
- **Nella schermata del viaggio** conta la propria valigia: le proprie voci e quelle del viaggio che porta la persona. Le voci del viaggio che non porta ancora nessuno si contano a parte.
- **Prendere una voce del viaggio è un contributo**: per chi è appena entrato da un invito conta come primo contributo (H3) e chiude il benvenuto, come aggiungerne una (03, regola 9).
- Senza rete le liste si leggono e si spuntano; aggiungere, cambiare, scegliere chi porta e spostare richiedono la rete, e lo dicono prima (05, regola 5).

### Adesso: come funziona (fase 3.1)

Scelto con la fase 3.1 (tela, file 45–49).

- **Con un viaggio in corso l'app si apre su «Adesso»** (09, regola 1), una volta all'avvio, dalla copia sul telefono: anche senza rete. Dall'elenco, il biglietto di un viaggio in corso porta lì; da «Adesso», il pulsante in alto apre tutto il viaggio. La barra in basso resta quella di «Viaggi».
- **La tappa di adesso è la prima ancora da fare**, come la «prossima» della giornata: non quella che l'orologio direbbe. Così il programma non si riorganizza mai da solo (09, casi limite).
- **Gli orari si ricavano dal programma**: una tappa con l'ora la tiene, le altre cominciano quando finisce quella prima, la prima all'inizio della giornata. Gli spostamenti non si contano, come nella capienza.
- **Tre modi di dirla**: «Ora · 10:30–11:30» se l'orologio è dentro il suo orario, «Alle 10:30–11:30» se deve ancora cominciare, «In programma dalle 10:30» se è passato — e allora sotto si dice quante tappe restano e fino a quando. Nessun rimprovero, nessun «in ritardo».
- **«Dopo» dice fra quanto** solo se la tappa seguente deve ancora cominciare: «tra 25 minuti», «tra 2 ore e 15 minuti». Un tempo passato non si dice.
- **Il documento di adesso** è il primo di oggi con l'ora che non è passata da più di un'ora (la carta d'imbarco delle 7:05 serve ancora alle 7:40, non a mezzogiorno); se non ce n'è, il primo di oggi senza ora. Con una giornata libera si mostra quello di domani.
- **Giornata senza tappe**: si dice libera, si guarda a domani (la prima tappa, quante altre, fino a quando) e si può aggiungere una tappa anche senza rete. Se le tappe di oggi sono tutte segnate, «Per oggi è tutto», con la stessa forma.
- **Una spesa da «Adesso»**: un tocco, l'importo col tastierino, «Registra» (09, regola 9). Valuta della persona, oggi, pagata da lei per tutti quelli che sono nel viaggio adesso, in parti uguali; da soli non si parla di dividere. Descrizione, valuta e per chi si cambiano dopo, dalle spese.
- **«Oggi» e «Domani»** mostrano la giornata come percorso, da segnare con un tocco, e «La giornata intera» apre quella vera. L'ultimo giorno «Domani» non c'è.
- **Senza rete** lo dice una volta, con l'età della copia, e conta i gesti fatti che aspettano di partire.
- **Due viaggi in corso**: si sceglie quale aprire, e la scelta vale su quel telefono fino a sera; il giorno dopo si richiede. Toccare il biglietto di un viaggio in corso nell'elenco conta come sceglierlo.

### La mappa: come funziona (fase 3.2)

Scelto con la fase 3.2 (tela, file 50–56). Il fornitore e il tetto sono in [ADR-006](../tecnico/adr/006-mappe-e-percorsi.md).

- **«Mappa» sta nella barra in basso** (dal 17 ottobre 2026 è una sezione: [Le sezioni](#le-sezioni-la-barra-e-il-profilo-17-ottobre-2026)), e la giornata ha il suo pulsante. Dal viaggio e da «Adesso» si apre quel viaggio; altrimenti quello in corso (fra due, quello scelto oggi; senza una scelta, quello cominciato prima), altrimenti il più vicino in programma, altrimenti l'ultimo concluso.
- **La mappa dice sempre quale viaggio mostra** (tela, 57 e 58, deciso il 5 ottobre 2026): in alto il codice del biglietto, la meta, le date e lo stato; toccandolo si sceglie un altro viaggio fra quelli in corso, in programma e conclusi, ciascuno con quante tappe ha e quante sono sulla mappa. Le idee non ci sono: non hanno tappe da mettere sulla mappa, e i «posti» di un'idea non ci sono ancora (punti aperti).
- **Si apre sul giorno di oggi** se il viaggio lo comprende, sul primo se deve ancora cominciare, sull'ultimo se è finito. La capsula del giorno («Sab 11 ott · 4 tappe · 1 senza posto») si tocca per cambiarlo.
- **I numeri sono quelli della giornata**, anche per una tappa che sulla mappa non c'è: la mappa e l'itinerario sono due viste della stessa cosa (08, regola 5). Verdi le fatte, grigie le saltate, cobalto la prossima, d'inchiostro le altre; la linea fra una tappa e l'altra diventa verde dove si è già passati, come nella giornata. La prossima si indica solo mentre il viaggio è in corso e il giorno è oggi.
- **La scheda in basso** è la prossima tappa, con «Portami», «Fatta» e «Salta» (09, regola 10). Toccare una tappa apre la sua: ora, durata, tipo, dove, gli stessi tre gesti e «Apri la tappa». Una tappa segnata si riporta da fare da lì.
- **Tutto il viaggio** colora le tappe per giorno con una serie propria — cobalto, lampone, ottanio scuro, ocra, viola, muschio, poi da capo —, non con i colori dei tipi di tappa: il colore dice il giorno e basta (deciso il 4 ottobre 2026). Toccare un giorno torna a quel giorno.
- **Le tappe senza un posto** si contano e si dicono, non spariscono (08, casi limite).
- **La navigazione è a piedi.** Per i mezzi e l'auto, e quando la strada non si trova, c'è sempre «Apri in Mappe», che consegna la tappa alle Mappe del telefono con le indicazioni a piedi.
- **La posizione si chiede** la prima volta che si apre la mappa di un viaggio in corso, o al primo «Portami»: mai prima della partenza. Dopo un no non si insiste: la mappa funziona senza puntino, e «Portami» consegna alle Mappe del telefono.
- **L'arrivo** è entro 35 metri dalla tappa: «Sei qui» propone «Fatta», «Salta» o «Dopo». Fatta o saltata chiudono anche la navigazione. Si propone una volta sola, e solo per una tappa ancora da fare.
- **Fuori strada** vuol dire a più di 50 metri dal percorso, per due posizioni di fila: allora si chiede una strada nuova, non più di una ogni 20 secondi e non più di otto per navigazione. Oltre, si dice che da lì portano meglio le Mappe del telefono.
- **Senza rete, o senza fornitore**, la mappa non c'è: restano le tappe con i loro indirizzi, giorno per giorno, ciascuna da aprire nelle Mappe del telefono (08, regola 6). Lo stesso elenco si vede anche con la rete, dal pulsante in alto.
- **«Dove?» nella tappa si cerca** (tela, 56), vicino alle altre tappe del viaggio o, se non ce ne sono, alla sua meta. Si cerca quando si smette di scrivere, da tre lettere in su: ogni ricerca si paga. Il posto trovato dà le coordinate; a una tappa senza titolo dà anche il nome, e allora come «Dove» basta l'indirizzo. Si può sempre usare il testo com'è: la tappa resta senza posto, e lo si cerca dopo — che è anche quello che succede senza rete, e alle tappe arrivate da un itinerario incollato.


### Le tappe dopo un itinerario incollato: doppie, da svuotare, con il posto (5 ottobre 2026)

Deciso provando la 3.2 sul telefono, dopo aver incollato due volte la stessa risposta (tela, 59–61).

- **Una tappa doppia non entra.** Nell'anteprima di un itinerario incollato, una proposta con lo stesso nome di una tappa dello stesso giorno — maiuscole e accenti a parte —, o di una proposta che la precede, «c'è già»: si mostra spenta e non si può scegliere. Incollare due volte la stessa risposta non raddoppia la giornata. In giorni diversi lo stesso posto può tornare (08, casi limite).
- **A mano lo si dice, senza impedirlo**: scrivendo una tappa con il nome di una che nel giorno c'è già, sotto il nome compare «C'è già … in questo giorno». Due pranzi nello stesso posto possono essere voluti.
- **Si svuota un giorno o tutto il viaggio**: «Svuota la giornata» in fondo alla giornata, «Togli tutte le tappe del viaggio» sotto i giorni. La conferma dice quante tappe vanno via, e se fra queste ce ne sono di già segnate. Richiede la rete, come togliere una tappa; le tappe si marcano, non si cancellano, e vanno via per tutti.
- **Il posto lo può dare l'assistente.** La richiesta chiede anche le coordinate di ogni tappa, e di lasciarle vuote se non è sicuro: meglio vuoto che sbagliato. Sono una stima: valgono solo entro 150 km dalle tappe del viaggio o dalla sua meta, se no la tappa entra senza posto e lo si cerca in «Dove?». Le coordinate dell'assistente non vengono da un fornitore, quindi si conservano senza vincoli ([ADR-010](../tecnico/adr/010-itinerario-incollato.md)).

### Prima di partire, e che cosa tiene il telefono (fase 3.3)

Scelto con la fase 3.3 (tela, 56, 57, 90–92), il 5 ottobre 2026.

- **La copia tiene interi i viaggi non ancora finiti**: idee, archivio, in programma, in corso, con tutti i loro giorni e non solo oggi e domani come diceva [01](../tecnico/01-modello-dati.md). Pesano pochi byte, le schermate leggono sempre dalla copia, e tagliarla avrebbe reso l'app peggiore senza rete senza risparmiare niente. Quello che è selettivo è **che cosa si riscarica e quando**: all'apertura dell'app i viaggi non finiti; aprendo un viaggio, quello solo; un viaggio finito non si riscarica a ogni apertura, ma quando lo si apre, e senza rete dice di quando è la sua copia — o che non c'è ancora, se su quel telefono non lo si è mai aperto.
- **«Prima di partire»** compare nel viaggio, sotto il biglietto, da due giorni prima fino al giorno della partenza compreso: quel giorno il viaggio è già in corso, ma la valigia spesso si chiude la mattina. Dice quante cose chiedono ancora uno sguardo, o che è tutto a posto.
- **Il giro di controllo** ha quattro righe: i **documenti** sul telefono (nessuno è un suggerimento, un file sparito è un problema); la **valigia** — la propria lista e le voci della lista del viaggio che porti tu, più quante voci del viaggio non porta nessuno —; le **tappe senza un posto**, che non si vedranno sulla mappa; e se il viaggio è **pronto senza rete**. «Sistemale» apre l'elenco delle tappe senza posto: ognuna si cerca in «Dove?» e si salva subito, e il foglio resta aperto per la prossima. Una tappa senza posto va bene lo stesso.
- **«Preparalo per l'uso senza rete»** scarica l'ultima versione di tutto il viaggio e i tassi di cambio, anche se quelli sul telefono sono di poche ore fa, e lo ricorda su quel telefono. Richiede la rete e senza lo dice prima. Fatto, dice che cosa c'è sul telefono, di quando è, e che mappa e navigazione restano dalla rete (08, regola 6). Le mappe scaricabili restano fuori.
- **La notifica prima della partenza** con quello che manca è dell'insieme delle notifiche ([14](../prodotto/14-notifiche.md)): c'è dal 16 ottobre 2026, due giorni prima alle 18 («Le notifiche, prima parte»).

### La verifica: sul posto e il permesso di posizione (fase 3.4)

Scelto con la fase 3.4 (tela, 58 e 59), il 6 ottobre 2026. Le regole sono in `dominio/verifica.dart`; la chiusura (4.1) le userà per dire se un viaggio è verificato.

- **Sul posto è di ciascuno.** Il viaggio è verificato per chi c'era: chi nega la posizione non avrà mai un viaggio verificato, anche se un compagno era sul posto (02, regola 9). Le tappe invece sono di tutti: le segna chiunque, e valgono per tutti.
- **Il confronto lo fa il telefono**, con l'elenco delle destinazioni che ha dentro (ADR-005): nessun fornitore vede la posizione, e al server va solo il sì (06). Per una città: entro 50 km dal centro — la periferia, l'aeroporto, la gita fuori porta. Per un paese intero, o una città che l'elenco non conosce ma di cui si sa il paese: il paese, che è quello della città più vicina dell'elenco. Senza né città né paese non si può dire.
- **Basta una volta per viaggio**: dal primo sì il telefono non guarda più. Si guarda aprendo «Adesso», tornando all'app e aprendo la mappa, solo mentre il viaggio è in corso. Senza rete il sì si ricorda e parte quando torna; il server lo accetta fino al giorno dopo la fine.
- **Quando si chiede la posizione** (la domanda aperta della tela): la prima volta che si apre «Adesso» o la mappa di un viaggio in corso, o al primo «Portami». Prima del telefono, la 58 dice a cosa serve: «Continua» fa chiedere il permesso a iOS, «Non ora» non lo richiede da solo fino a domani — «Portami» sì, perché lo chiede la persona.
- **Il no si dice una volta**, con la 59, subito dopo — o la prima volta che si apre «Adesso» o la mappa, per chi l'aveva negato prima della 3.4. «Apri Impostazioni» porta dove si cambia idea.
- **La deroga** resta `viaggio.verifica_per_deroga`, che scrive solo chi gestisce il progetto: vale come «sul posto» e toglie il viaggio da ogni metrica.

### La chiusura e i traguardi (fase 4.1)

Scelto con la fase 4.1 (tela, 60–63, 93 e 94), il 6 ottobre 2026.

- **Si chiude da solo il giorno dopo la fine**, quando il primo telefono di chi partecipa lo vede con la rete; prima, a mano, solo chi ne è responsabile, mentre è in corso, con «Chiudi il viaggio» in fondo al viaggio e una conferma. Un viaggio chiuso non si riapre.
- **Dopo la chiusura non si aggiungono tappe; le spese sì** — quelle pagate al ritorno stanno già «Dopo il viaggio» — e i saldi restano finché non si chiudono. La tela (63) diceva «né spese»: corretta.
- **La verifica è di ciascuno**, come «sul posto»: ogni telefono la calcola per sé e la scrive una volta. `viaggio.verificato` vuol dire «verificato per almeno uno».
- **Il riepilogo si apre da solo una volta**, per i viaggi finiti nell'ultimo mese; chi riapre l'app dopo mesi non trova una fila di riepiloghi. Poi si ritrova nel viaggio concluso. Dice: giorni, tappe fatte, persone, quanto si è speso e la propria parte, che cosa c'è di nuovo — il paese, la città — o quante volte ci si è tornati, i saldi aperti. Verificato: il timbro e i traguardi presi; non verificato: niente timbro, niente rimproveri, niente spiegazioni (10, casi limite).
- **I traguardi, per ora**: primo viaggio verificato, in compagnia (almeno due), weekend lungo (tre o quattro giorni con sabato e domenica), una settimana, ogni giorno una tappa fatta (non solo segnata: saltare non vale), organizzare (responsabile di un viaggio con altri), e su tutti i viaggi verificati tre paesi, dieci città, quattro stagioni. Uno per tipo, con il viaggio che l'ha dato; quelli da prendere dicono quanto manca. Erano gli esempi della tela: sono la prima serie, da rivedere.
- **«Guarda il passaporto»** arriva con la 4.2: fino ad allora il riepilogo verificato porta ai traguardi, l'altro si chiude con «Fatto». I traguardi si aprono dal profilo (dal 17 ottobre 2026 dal Passaporto: [Le sezioni](#le-sezioni-la-barra-e-il-profilo-17-ottobre-2026)).

### Il passaporto e il mappamondo (fase 4.2)

Scelto con la fase 4.2 (tela, 64–66), il 6 ottobre 2026.

- **Il profilo** si apre con i numeri del ricordo — viaggi chiusi, paesi, città — e porta al passaporto, al mappamondo e ai traguardi; sotto, le impostazioni. La parte pubblica e le notifiche della tela (64) arrivano con le loro fasi. Dal 17 ottobre 2026 i numeri, il passaporto, il mappamondo e i traguardi stanno nella sezione Passaporto, e il profilo si apre dall'avatar ([Le sezioni](#le-sezioni-la-barra-e-il-profilo-17-ottobre-2026)).
- **Il passaporto** è ogni viaggio chiuso, verificato o no, per anno e dal più recente, come un biglietto d'inchiostro. Il timbro «verificato» è quello di chi guarda: la verifica è di ciascuno. Un biglietto apre il viaggio concluso. I viaggi da cui si è usciti non ci sono. Il riepilogo, verificato o no, si chiude con «Guarda il passaporto».
- **Il mappamondo è un globo vero**: i confini di Natural Earth incorporati nell'app (ADR-005), che si gira col dito. I paesi grattati sono in cobalto; quelli troppo piccoli per il globo (il Vaticano, Monaco) sono un punto. Guarda il paese del viaggio più recente, e toccando un paese nell'elenco ci si gira; senza viaggi chiusi, l'Europa.
- **I territori d'oltremare sono paesi a sé**, come nell'elenco delle destinazioni: chi va a Parigi non gratta la Guyana, chi va in Martinica gratta la Martinica.
- **Le città sono le mete con un paese**, contate una volta, senza badare a maiuscole e accenti. Una meta scritta a mano senza paese non compare, come promette la scelta della destinazione. La stessa regola conta «Tre paesi» e «Dieci città»: prima la seconda contava anche le mete senza paese.
- **Un paese nuovo si gratta col dito** (tela, 95–97; deciso dall'utente il 6 ottobre 2026). Arriva con il primo viaggio in quel paese: aprendo il mappamondo il globo ci gira e si avvicina finché il paese occupa metà del disco, sotto una patina d'argento. Dove passa il dito compare il cobalto; scoperto per tre quinti, il paese si colora tutto, il telefono vibra e si dice «il tuo 7° paese». Ci si arriva anche dal riepilogo («Portogallo: grattalo sul mappamondo») e dal profilo («1 da grattare»). «Scopri» fa lo stesso senza grattare, per chi usa VoiceOver o non vuole. I paesi troppo piccoli anche da vicino (il Vaticano, Malta) sono un gettone.
- **Resta da grattare per un mese** dalla fine del viaggio che l'ha portato, come il riepilogo che si apre da solo; dopo è sul mappamondo e basta. Così chi reinstalla l'app, o la riapre dopo mesi, non trova una fila di paesi da grattare. Tornare in un paese già visto non lo rimette sotto la patina. Che cosa si è grattato si ricorda su questo telefono, come il riepilogo visto.

### I viaggi passati (fase 4.3)

Scelto con la fase 4.3 (tela, 65, 67 e 98), il 6 ottobre 2026.

- **Si aggiungono dal passaporto**, con il «+» in alto: dove, il mese e l'anno in cui sono cominciati (il selettore di sistema, fino al mese in corso), e quanti giorni se ci si ricorda. Il foglio dice prima che il viaggio sarà segnato come importato e non darà traguardi. Date e orari non si chiedono e non si inventano: il viaggio dice quando con il periodo, nella forma delle idee («agosto 2019»).
- **Sono bianchi, tratteggiati, con il timbro «importato»**, in fondo al passaporto sotto «Prima di Trolley», dal più recente: non si mescolano agli anni dei viaggi fatti con l'app (10, regola 6). Sotto il nome, quando e quanti giorni; senza giorni, «aggiunto a mano».
- **Si cambiano e si tolgono**: toccandone uno, il menu di sistema offre «Cambia» (lo stesso foglio, con «Salva») e «Togli dal passaporto». L'ha aggiunto a mano chi guarda, e a mano lo toglie; un viaggio vero chiuso invece resta per sempre (10, regola 8). Senza rete si guardano soltanto: aggiungere, cambiare e togliere richiedono la rete.
- **Sono di chi li aggiunge**: in un viaggio passato non si invita nessuno. Chi era insieme aggiunge il suo.
- **Contano nel ricordo, non nel merito.** Colorano il mappamondo e contano nei numeri del profilo — viaggi, paesi, città — come diceva la tela (64): danno forma al profilo fin dal primo giorno. Non si verificano e non danno traguardi. Il riepilogo di un viaggio vero li conosce: chi aggiunge Porto nel 2019 e ci torna non ci arriva «di nuovo».
- **Un paese portato da un viaggio passato non si gratta**: è già cobalto. Grattare è il premio di un viaggio fatto con l'app, e chi riempie il passaporto il primo giorno non deve trovarsi una fila di patine. E un viaggio vero in un paese dove si è già stati, anche solo dichiarandolo, non lo rimette sotto la patina.
- **Non stanno nell'elenco dei viaggi né sulla mappa**: non hanno date, tappe né spese. Stanno nel passaporto e sul mappamondo.
- **Non sono viaggi creati**: non contano in `viaggio_creato` né nella North Star. Aggiungerne uno è `passaporto_compilato`, curiosità e non adozione (07).

### I tuoi dati e chiudere l'account (U.1)

Scelto prima dell'ondata 1 (tela, 99–102), il 6 e il 7 ottobre 2026. Sono i diritti di [06](../tecnico/06-privacy-e-conformita.md), e lo store non accetta un account che non si chiude dall'app.

- **Stanno insieme, nel profilo sotto Privacy**: «I tuoi dati» porta a scaricarli e, più sotto, a chiudere l'account.
- **Scaricarli dà un file JSON** preso dal server (`i_miei_dati`): il profilo, i viaggi come li vede la persona — con chi c'è, i giorni, le tappe, le spese e le quote, le liste, le note —, i suoi traguardi e i suoi eventi di misurazione. Lo leggono una persona e una macchina. Le regole di accesso decidono che cosa c'è, come nell'app: dei compagni c'è il nome, niente di più. Il file si consegna con il foglio di condivisione (lo si salva in File o lo si manda) e poi si butta: non resta sul telefono.
- **I documenti non sono nel file**: non sono mai stati sul server, e stanno già solo sul telefono della persona (03).
- **Prima di chiudere si dice che cosa succede, con i numeri veri**: il profilo e l'accesso si cancellano; i viaggi in cui si è rimasti da soli — idee, viaggi da soli, viaggi passati — si cancellano con tutto dentro; dagli altri si esce, e quello che si è aggiunto resta con «Account chiuso» al posto del nome; le spese restano nei saldi; dove si era responsabili, il ruolo passa a chi è entrato per primo fra quelli che restano, e si dice a chi; i documenti del telefono si cancellano; se ci sono cose fatte senza rete che non sono arrivate, si dice quante se ne perdono. Dal 16 ottobre 2026, con la parte pubblica, anche quante conversazioni restano a chi le aveva, con «Account chiuso», e che i collegamenti si cancellano (tela, 101). Poi il dialogo di sistema, e chiuso l'account si torna all'accesso.
- **Chi chiude diventa una lapide**: la riga del profilo resta, senza nome, data di nascita né altro, perché i contributi nei viaggi altrui puntano a lei. L'accesso invece si cancella davvero: con la stessa email si può rientrare, come una persona nuova.
- **Le voci che portava tornano libere**, come uscendo; le sue voci personali, i suoi traguardi e i link d'invito che aveva mandato se ne vanno.
- **Gli eventi di misurazione restano, ma non portano più a lei**: cambiano tutti insieme con un id nuovo, così le soglie che seguono una persona nel tempo restano calcolabili. Si aggiunge `account_chiuso`, se la misurazione era accesa. Gli eventi di un account interno si cancellano: non contano comunque.
- **Scaricare e chiudere richiedono la rete**: senza, il pulsante si spegne e lo dice. Chiudendo, prima partono i gesti in coda, perché arrivino nei viaggi degli altri.

### Il tetto delle mappe (U.2)

Scelto l'8 ottobre 2026, prima dell'ondata 1. La parte tecnica è in [ADR-006](../tecnico/adr/006-mappe-e-percorsi.md), «La chiave e il tetto sul server».

- **La chiave sta sul server, e il tetto lo fa rispettare lui** (scelto dall'utente fra questo e un tetto applicato dall'app con la chiave dentro): chi smonta l'app non trova niente da usare, e chi aggira l'app non aggira il tetto. Il prezzo è una mappa un po' più lenta a caricare.
- **Il tetto è per persona, per viaggio e per giorno**: chi viaggia due settimane non lo esaurisce a metà, e il giorno dopo ricomincia.
- **Al tetto non si resta mai senza indicazioni** (ADR-006, regola 2): la strada la danno le Mappe del telefono, come dopo troppi ricalcoli; il posto di una tappa si scrive a mano, come senza rete. La persona lo legge con parole sue — «per oggi, in questo viaggio, le ricerche sono finite» — e non vede numeri né crediti.
- **Nessuna schermata nuova**: il tetto parla nei posti dove già si dice che la strada non c'è o che la ricerca non risponde.

### L'informativa e cosa si misura (U.3)

Scelto l'8 ottobre 2026, prima dell'ondata 1 (tela, 1 e 99; nota n26).

- **Sono pagine del sito, non schermate**: `trolleyapp.vercel.app/privacy` e `/misurazione`. Lo store chiede un indirizzo, e si leggono anche senza l'app. L'app le apre nel browser interno; senza rete il rimando si spegne e lo dice.
- **Hanno i colori dell'app e i caratteri del telefono**: niente Google Fonts, che manderebbero a Google l'indirizzo di chi legge.
- **L'informativa si dice prima di dare i dati**: sotto «Crea un account», «Come trattiamo i tuoi dati lo spiega l'informativa sulla privacy». Non si «accetta» niente: l'informativa informa, la base dell'account è il contratto.
- **Nel profilo, sotto Privacy**: «Cosa misuriamo» chiude la spiegazione della misurazione, e «Informativa sulla privacy» è una riga accanto a «I tuoi dati».
- **Prima in breve, poi per esteso**, in linguaggio semplice: le cinque cose che contano stanno in cima.
- **«Cosa misuriamo» elenca ogni azione**, con quello che porta e il suo nome tecnico, lo stesso che si trova nel file dei dati: chi scarica i suoi dati può confrontare. Dice anche che cosa non si misura mai.
- **Sono bozze**: lo dicono in cima, finché la revisione legale ([per la revisione](../legale/per-la-revisione.md)) non le conferma. Titolare e contatti sono da completare.

### L'impianto di sicurezza (fase 5.1)

Scelto il 9 ottobre 2026 (tela, 68–72 e 103–107; nota n18). Si costruisce prima della parte pubblica (5.3–5.5), che ci si appoggia.

- **La parte pubblica ha un interruttore sul server**: chiusa, aperta, chiusa ai nuovi (`parte_pubblica` in `configurazione`). Nell'ondata 1 è chiusa: nel profilo non c'è niente. Quando le segnalazioni sono più di quante se ne gestiscono si chiude ai nuovi: chi c'era resta, e chi aveva spento il profilo lo riaccende. **Gli account del team la vedono sempre**, per provarla mentre per gli altri è chiusa.
- **Nel profilo, sopra le impostazioni, «Parte pubblica»**: il profilo pubblico (acceso, spento, sospeso), chi hai bloccato, le tue segnalazioni. Tutto con la rete; senza, le righe si spengono e lo dicono.
- **Accendere il profilo pubblico dice prima cosa vedono gli altri e cosa mai**, poi chiede il numero, poi «Accendi». Accendendolo si accettano le condizioni d'uso (`sito/condizioni.html`), e il server ricorda quale versione: a differenza dell'informativa, le condizioni si accettano, perché sono le regole che poi si fanno rispettare (12, regola 7).
- **Il numero si scrive come lo si scrive**: senza prefisso è italiano, con «+44» o «0044» è di là. Il codice è di sei cifre, in sei caselle; su iPhone lo riempie l'SMS, e con l'ultima cifra si verifica. Un altro codice dopo 45 secondi. Il numero non compare da nessuna parte: nella schermata si vede «+39 347 ••• 4567».
- **La verifica passa da una funzione nostra davanti a Twilio Verify** ([ADR-011](../tecnico/adr/011-verifica-del-telefono.md)), scelta dall'utente al posto del telefono di Supabase Auth, che avrebbe acceso anche l'accesso con il numero. Un numero vale per un account, e il server non dice di quale.
- **Segnalare** è un foglio con cinque motivi fissi — messaggi molesti o minacce, profilo falso, contenuti inappropriati, potrebbe avere meno di 18 anni, altro —, una nota facoltativa (500 caratteri) e «Blocca anche», acceso di partenza. «Invia» si accende con un motivo. Dopo, «È arrivata» e l'elenco con lo stato: ricevuta, o gestita con l'esito («il profilo è stato sospeso»). Chi è segnalato non sa da chi.
- **Si segnala un profilo che è, o è stato, nella parte pubblica**: spegnerlo non fa sfuggire. I messaggi si segnaleranno con la 5.4, tenendoli premuti e da «…»; i profili da «…» con la 5.3.
- **Bloccare chiede conferma con il dialogo di sistema**, senza spiegazioni, e non avvisa; sbloccare anche. Dal profilo, «Persone bloccate» con «Sblocca».
- **La sospensione si legge nel proprio profilo pubblico**: da quando, il motivo (la regola delle condizioni, mai chi ha segnalato), i viaggi che restano propri, a chi scrivere. È la motivazione che il DSA chiede (da confermare con l'avvocato).
- **Il contatto della moderazione** sta in `configurazione` (`contatto_moderazione`), così si cambia senza un rilascio; finché manca, l'app dice solo di chiamare il 112 in caso di pericolo.
- **La moderazione si fa dall'editor SQL di Supabase**, con lo schema `moderazione`, scelto dall'utente al posto di una pagina web interna. Il processo, scritto per una persona sola: [moderazione](../sicurezza/moderazione.md).

### Dopo le valutazioni d'impatto (fase 5.2)

Scelto il 10 ottobre 2026, leggendo le due bozze — [la parte pubblica](../legale/valutazione-impatto-parte-pubblica.md) e [la presenza in città](../legale/valutazione-impatto-presenza-in-citta.md) — prima di costruire la 5.3. Cambiano le tavole 73–75, 79 e 80 della tela, che le disegnava prima.

- **Guarda solo chi si fa guardare** (M1): la ricerca e i profili degli altri si vedono solo con il proprio profilo pubblico acceso. È «chi guarda è anche visto» della presenza in città, esteso a tutta la parte pubblica: chi guarda ha un numero verificato, ha accettato le condizioni e si può segnalare.
- **Niente ricerca per nome** (M2): si cerca per meta, dall'elenco delle destinazioni, e per gusti. Al più trenta risultati, e un tetto di ricerche al giorno. Chi vuole trovare una persona precisa — un ex, un collega — non ha una casella dove scriverne il nome.
- **Del viaggio, sul profilo pubblico, solo la meta, il mese e l'anno, i giorni** (M5): niente compagni, tappe, spese, note. Il viaggio non ha un titolo libero; una meta scritta a mano compare com'è scritta, e si nasconde come le altre.
- **Ogni viaggio si può nascondere dal profilo pubblico** (M3), uno per uno, e accendendo il profilo si vede l'elenco di quello che comparirà. Una meta può dire una religione o la salute: la sceglie la persona.
- **Un viaggio compare solo dopo la sua fine** (M4), anche se chi ne è responsabile l'ha chiuso prima: è la regola «mai i viaggi in corso» (11, regola 2) presa alla lettera.
- **La presenza in città si accende solo dopo il «sul posto»** (C1): il telefono deve aver già trovato la persona entro 50 km dalla meta, per quel viaggio (3.4). La meta da sola è dichiarata, e un viaggio finto a Porto bastava per guardare chi c'è senza esserci. Al server non arriva niente di nuovo.
- **Gli altri vedono «a Porto adesso», non fino a quando** (C2): la data di fine la vede solo la persona. Per quanti giorni ancora la si trova lì è un dato sul futuro, quello che il profilo pubblico esclude.
- **Nessuna soglia di abitanti** per la presenza: vale per tutte le mete dell'elenco, anche i comuni piccoli. La bozza la proponeva (C3, 50.000 abitanti): il rischio dei posti piccoli resta medio, ed è una domanda per l'avvocato.
- **Per ora niente tetto alle richieste di collegamento e niente divieto di richiedere dopo un no** (M8, M9): restano proposte. Chi insiste lo ferma il blocco di chi riceve. Sono le prime misure da riprendere se le segnalazioni per molestie arrivano dalle richieste.

### Il profilo pubblico e la ricerca (fase 5.3)

Costruiti il 10 ottobre 2026 sulle scelte della 5.2 (tela, 73–75 e 108–110, ridisegnate quel giorno; nota n19).

- **Community sta nella barra, fra il «+» e il profilo** (dal 17 ottobre 2026 in fondo, dopo Passaporto: [Le sezioni](#le-sezioni-la-barra-e-il-profilo-17-ottobre-2026)), solo quando la parte pubblica c'è per chi usa l'app: aperta o chiusa ai nuovi (per il team sempre) e dai 18 anni. Nell'ondata 1 non c'è. Il telefono ricorda l'ultima risposta del server, così la barra non aspetta la rete.
- **Con il profilo spento, Community dice come accenderlo** (108) invece di mostrare la ricerca: per vedere gli altri ci si fa vedere. Sospeso, dice che è sospeso.
- **Si cerca con una meta e con i gusti** (74). La meta si sceglie dall'elenco delle destinazioni — un paese o una città — senza la riga «Usa com'è scritto»: un nome a mano non troverebbe nessuno. I gusti sono le voci dell'itinerario. Senza criteri non si vede nessuno, e si dice che cosa scegliere. Si cerca quando si smette di toccare: tre gusti di fila sono una ricerca.
- **Ogni risultato dice perché è lì**: «Kyoto nel passaporto · ama il cibo», o i paesi quando non ci sono gusti in comune; a destra quante cose avete in comune, paesi e gusti. Nessuno è il caso normale con pochi viaggiatori (110), e la schermata suggerisce il paese invece della città, o un gusto in meno.
- **Il profilo di un altro** (73): l'iniziale, il nome, da quando è su Trolley (il mese), viaggi · paesi · traguardi, cosa ama in viaggio, «In comune: …», i viaggi chiusi come biglietti — l'importato bianco e tratteggiato, come nel passaporto. «…» in alto apre il menu di sistema con «Segnala» e «Blocca»: bloccando si torna indietro e la persona sparisce dai risultati. «Chiedi di collegarvi» arriva con la 5.4.
- **Acceso, il proprio profilo è «Così ti vedono»** (75, al posto della 106): l'anteprima esatta, cosa ti piace (si scrive a ogni tocco), «Viaggi sul profilo» con quanti su quanti, l'interruttore per spegnerlo, il numero e le condizioni.
- **I viaggi sul profilo si scelgono uno per uno** (109), con l'interruttore di sistema: ci si arriva da «Così ti vedono» e, prima di accendere, da «I viaggi chiusi che scegli tu · Scegli» nella 105. Di partenza ci sono tutti: la persona li vede prima di accendere.

### I collegamenti e i messaggi (fase 5.4)

Scelto il 10 ottobre 2026 (tela, 76–78 e 111–116, ridisegnate quel giorno; nota n20), costruito il 15 ottobre.

- **La conversazione sopravvive al collegamento** (P6, scelta dall'utente al posto di «spariscono per entrambi»): chi toglie il collegamento non la vede più; all'altra persona resta, senza poter scrivere, finché non la toglie anche lei (116). Quando non la vede più nessuno dei due, si cancella. Chi chiude l'account diventa «Account chiuso», come nei viaggi; dove c'era un blocco, in un verso o nell'altro, la conversazione non resta a nessuno. Per quanto tempo si tengono i messaggi resta la domanda per l'avvocato.
- **Le righe di prudenza** (M10, scelte dall'utente): la prima volta che si apre una conversazione con qualcuno con cui si è collegati, in cima, «Prima di incontrarvi» — un posto pubblico di giorno, dirlo a qualcuno, «…» e il 112 —, con «Ho capito». Una volta sola, per il telefono. Resta P9.
- **La richiesta porta un messaggio breve e facoltativo** (76, 200 caratteri), e nient'altro passa prima del sì. Accettata, diventa il primo messaggio della conversazione, con l'ora in cui era stato scritto. Rifiutata, si cancella.
- **Rifiutare chiede conferma** con il dialogo di sistema, e dice che non lo diciamo: chi ha chiesto vede solo «non accettata», e può togliere la riga o chiedere di nuovo (M9 non adottata). Per chi ha rifiutato non resta niente fra i due: può chiedere lui. Due richieste incrociate sono un sì.
- **In «Viaggiatori», accanto a Cerca, Collegamenti e Messaggi** (74, 77, 111), con un numero quando c'è qualcosa da fare: le richieste ricevute, e le conversazioni con qualcosa da leggere (non i messaggi). Collegamenti: le ricevute, con il messaggio, che cosa avete in comune, Accetta e Rifiuta; i collegati, che aprono la conversazione; le inviate, in attesa (Ritira) o non accettate (Togli). Messaggi: una riga per conversazione, dalla più recente, l'ultimo messaggio («Tu: …» se è tuo), i non letti in cobalto; un collegamento nuovo dice «scrivi tu per primo»; una conversazione finita è grigia.
- **Sul profilo di un altro il pulsante dice a che punto siete** (73, 112, 113): Chiedi di collegarvi; Richiesta inviata, che toccata chiede se ritirarla; Chiedi di nuovo, dopo un no; la sua richiesta con il messaggio, Accetta e Rifiuta; Scrivi a Teresa, con «COLLEGATI» sotto il nome. Collegati, «…» ha anche «Togli il collegamento», con il dialogo di sistema.
- **La conversazione** (78): i propri messaggi a destra in cobalto, il giorno quando cambia. Tenendo premuto un messaggio: Copia, e per quelli ricevuti Segnala il messaggio (115; 12, regola 1). «…»: Segnala, Blocca, Togli il collegamento — o Togli la conversazione, se è finita. Un messaggio tolto da chi modera lo dice, tratteggiato.
- **Un messaggio fino a 1000 caratteri, al più 500 al giorno** per persona (`tetto_messaggi`): tanti per parlarsi, non per riempire il database da uno script. Le richieste non hanno tetto (M8 non adottata).
- **Niente notifiche, per ora**: i messaggi arrivano mentre Trolley è aperta, e la schermata lo dice. Niente conferme di lettura: chi scrive non sa quando l'altro ha letto.
- **I messaggi non restano sul telefono**: si leggono e si scrivono con la rete, come tutta la parte pubblica. Un messaggio che non parte resta con «Non inviato · Riprova», e riprovando non arriva due volte.
- **Segnalando un profilo che ti ha chiesto di collegarvi**, la fotografia tiene anche il messaggio della richiesta: le molestie possono arrivare da lì, e rifiutando quel messaggio si cancella.

### Chi c'è in città (fase 5.5)

Costruito il 16 ottobre 2026 sulle scelte della 5.2 (C1, C2; tela, 79–81 ridisegnate quel giorno, 117 e 118 nuove; nota n21). Le misure C4–C8, che la [valutazione d'impatto](../legale/valutazione-impatto-presenza-in-citta.md) lasciava da confermare costruendo, sono costruite come proposte.

- **Si entra da «Viaggiatori», sotto la ricerca**: durante un viaggio in corso con una città nella meta compare «Chi c'è a Porto» (74). Se i viaggi in corso sono più d'uno, vale quello in cui il telefono ha già trovato la persona, poi quello che finisce prima. Un viaggio con il solo paese nella meta non ha presenza: la città è la granularità (11, regola 8).
- **Prima di accenderla si dice tutto**, in quattro righe: chi guarda è visto; solo la città; gli altri vedono «a Porto adesso» e non fino a quando; si spegne da sola alla fine, e nessuno storico.
- **Prima del «sul posto» non si accende** (C1): la schermata dice «Quando sarai a Porto» (117), e aprendola il telefono guarda dov'è, come «Adesso» (3.4), così chi è già lì la accende subito. Senza il permesso di posizione lo dice, con «Apri Impostazioni» (118).
- **Si accende con l'interruttore di sistema**, «Mostrami a Porto fino a domenica» (79). Sotto: si accende perché il telefono ti ha trovato lì, e cambiando la meta o le date si spegne. Accesa per un altro viaggio, accenderla qui spegne quella (C7), e lo dice.
- **Accesa** (80): «Sei visibile a Porto fino a domenica 18. Gli altri non sanno fino a quando», con «Spegni adesso», senza conferma. Poi chi c'è, in ordine di nome, senza «da quando» né «fino a» (C2, C8): l'iniziale, il nome, quanti paesi, che cosa avete in comune o «già nei tuoi collegamenti», e il gesto di quel momento — Collegati (la richiesta della 5.4), Richiesta inviata, Rispondi, Scrivi. Toccando la persona si apre il suo profilo. Da soli, «Per ora ci sei solo tu» (81).
- **Si spegne da sola** (C4): alla fine del viaggio, cambiando la meta o le date, chiudendo il viaggio, uscendone, spegnendo il profilo pubblico, con una sospensione, chiudendo l'account.
- **Chi c'è non resta sul telefono** (C6): si chiede ogni volta, e ogni 30 secondi mentre la si guarda accesa. Senza rete l'interruttore si spegne e lo dice.
- **Si misura accenderla, con quanti altri c'erano, e spegnerla a mano** (`presenza_attivata`, `presenza_spenta`): mai la città, mai il viaggio, mai chi (C5).

### Le notifiche, prima parte: i promemoria (16 ottobre 2026)

Finito il piano con la 5.5, l'utente ha scelto di continuare con le notifiche, cominciando da quelle che il telefono si programma da solo e che funzionano con l'account Apple gratuito ([ADR-012](../tecnico/adr/012-notifiche-locali.md)). Tela, 82–84 ridisegnate quel giorno, 119 e 120 nuove; nota n22. Gli orari, «Non ora» per un mese e l'anniversario sull'ultimo giorno sono proposte di Claude: dirlo se non vanno.

- **Quattro tipi**, quelli che il telefono sa calcolare dalla copia:
  - **Prima di partire**: due giorni prima alle 18, quando compare «Prima di partire», e se è passata l'ora il giorno prima («Si parte domani per Porto»). Solo se manca qualcosa: cose della propria valigia da mettere, cose del viaggio che non porta nessuno, nessun documento del viaggio sul telefono. Porta a Prima di partire.
  - **Tappe da segnare**: alle 21 di ogni giorno di viaggio in cui restano tappe da fare; segnarle tutte prima la toglie. Una volta per giorno (09, regola 11). Porta alla giornata.
  - **Idee che scadono**: alle 10 del giorno in cui compare il sollecito, due settimane prima della scadenza, e finché l'idea è viva per chi apre l'app dopo. Al massimo una al giorno in tutto, la prima a scadere per prima. Un periodo cambiato è un'idea nuova. Porta all'idea.
  - **Un anno fa**: alle 10, un anno dopo l'ultimo giorno — «a un anno dalla chiusura» (10, regola 9) preso nel giorno in cui «un anno fa eri a Lisbona» è vero —, e ancora per una settimana se il telefono non ha potuto programmarlo. «12 giorni, 3 traguardi.»: la tela aggiungeva «Ci torni?», tolto perché è un invito a tornare, non una cosa da dire (14, regola 4). Non per i viaggi aggiunti a mano, finiti chissà quando. Porta al riepilogo.
- **I testi nominano la città, mai il paese**: «Si parte giovedì per Porto», ma con il solo paese nella meta «Si parte giovedì», perché «per Portogallo» non si dice e l'articolo cambia da paese a paese.
- **Mai di notte**: fra le 10 e le 21. **Mentre si è in viaggio** le idee e gli anni fa aspettano il giorno dopo la fine (14, casi limite); prima di partire e le tappe no, perché sono di un viaggio che comincia o che c'è.
- **Il permesso si chiede quando un viaggio prende le date** — nasce con le date, o un'idea le fissa —, con un foglio che dice prima che cosa arriverà (82). «Sì, avvisami» lo fa chiedere al telefono; «Non ora», o chiudere il foglio, lo ripropone non prima di un mese, al prossimo viaggio che prende le date. Dopo un no del telefono non si insiste.
- **Dal profilo**, sotto la valuta, «Notifiche» (64, 83): le quattro righe, ognuna col suo interruttore, accese di partenza. Prima del permesso le righe sono ferme e c'è «Accendile» (119); spente dal telefono lo dice, con «Apri Impostazioni» (120). Le scelte sono di questo telefono, e valgono senza rete.
- **Le notifiche che vengono da un altro telefono** — novità nei viaggi, scelte da fare, collegamenti e messaggi, «la parte pubblica è disponibile» — vogliono le push, quindi il programma sviluppatori di Apple: restano fuori, e il foglio e le righe di 83 non le nominano finché non ci sono.
- **Si misura** che cosa si risponde al permesso, quali tipi si spengono, quante notifiche arrivano e quante si toccano, per tipo (`permesso_notifiche`, `notifica_impostata`, `notifica_arrivata`, `notifica_aperta`). Mai che cosa dicevano, mai di quale viaggio.

---

### Il marchio: logo, icona e avvio (16 ottobre 2026)

L'utente ha portato il kit del marchio approvato (le sorgenti stanno in [`marchio/`](../../marchio/README.md)): il logo — la valigia con dentro l'itinerario e la scritta «trolley» —, il simbolo da solo, l'icona dell'app per iOS e Android, l'avvio animato e tre valigie per le attese. Tela, 1 aggiornata e 121 nuova; nota n27.

- **L'icona dell'app** è quella del kit, la valigia bianca sul blu, al posto di quella di Flutter. Su Android anche rotonda e adattiva.
- **Nella testata dell'accesso** il logo bianco prende il posto della scritta «Trolley» in Unbounded (tela, 1).
- **All'apertura dell'app da spenta** si vede l'avvio animato, sul bianco: la valigia arriva da sinistra, frena e il percorso traccia la scritta, 3,6 secondi, una volta (tela, 121). Il kit la fa di 4,8: vista sull'iPhone il 17 ottobre, l'utente l'ha voluta un po' più corta, e tutta la sequenza va un quarto più svelta (`Ritmo.avvio`). Si va avanti quando sono finiti sia l'animazione sia l'avvio vero; se l'app ci mette di più, sotto il logo aspetta la valigia che si disegna l'itinerario. Una notifica o un invito toccati ad app spenta aprono il loro posto senza aspettare la fine. Con «Riduci movimento» il logo compare già composto. La schermata di lancio di iOS resta bianca e vuota, così l'animazione parte senza stacchi.
- **Il blu del marchio è il suo**, #3049D3, e il kit lo disegna così; l'app tiene il cobalto della tela, #2B4ACB. La differenza si vede appena: se allinearli lo decide l'utente.
- **Il kit sta nell'app** come pacchetto, `app/packages/trolley_brand`, e disegna tutto in vettoriale; le schermate lo usano solo da `aspetto/marchio.dart`.

### Le sezioni, la barra e il profilo (17 ottobre 2026)

Le prime migliorie grafiche, chieste dall'utente il 17 ottobre 2026 dopo averla usata sul telefono: ogni voce della barra sembrava una pagina nuova, «Impostazioni» e «Profilo» portavano allo stesso posto, e il passaporto stava nascosto nel profilo. Tela, 122–126; nota n28. Come è fatto: [ADR-013](../tecnico/adr/013-le-sezioni.md).

- **Una barra sola, che resta ferma.** Le voci sono sezioni, non pagine: cambiando sezione cambia solo il contenuto, che si dissolve, e la pillola bianca scivola fino alla voce nuova allungandosi sul suo nome (126). Ogni sezione ricorda dov'eri: l'elenco allo stesso punto, il viaggio aperto, la mappa sul suo giorno. Ritoccare la voce attiva riporta in cima alla sezione. Con «Riduci movimento» cambia senza scorrere.
- **Le voci: Viaggi · Mappa · + · Passaporto · Community.** Il «+» resta un viaggio nuovo. Community c'è solo quando c'è la parte pubblica, come prima, e sta in fondo, così Passaporto non si sposta.
- **Dentro un viaggio la barra resta** (scelto dall'utente fra «resta» e «solo nelle sezioni»): sul viaggio, su «Adesso», sul mappamondo e sui traguardi. Le schermate dove si lavora (la giornata, le spese, i documenti, le cose da portare, chi c'è, la tappa, i fogli) le passano sopra come una pagina, e tornando indietro la barra è dov'era. «Mappa» toccata dal viaggio, o da «Adesso», apre la mappa di quel viaggio; ritoccando «Viaggi» lo si ritrova.
- **La Mappa è una sezione**: si apre sul viaggio che conta oggi, come prima dall'elenco (quello in corso, altrimenti il prossimo, altrimenti l'ultimo concluso), e si cambia dall'alto. Senza viaggi con le date lo dice lì (125), invece del messaggio che spariva. Dalla giornata il pulsante della mappa apre ancora la mappa di quel giorno, sopra la barra.
- **Passaporto è una sezione** (123; il nome l'ha scelto l'utente): i numeri del ricordo, il mappamondo che si vede già, con il paese da grattare, i traguardi presi e i primi da prendere, e sotto tutti i viaggi chiusi per anno, con il «+» per aggiungere un viaggio passato. Il mappamondo e i traguardi si aprono da lì, con la barra. «Guarda il passaporto», alla fine del riepilogo, porta nella sezione.
- **Profilo e impostazioni si aprono dall'avatar in alto a destra** (122, 124), in Viaggi, Passaporto e Community, ma non nella Mappa, dove comanda la mappa. Il profilo tiene il nome, la parte pubblica, le impostazioni, la privacy e «Esci»: il passaporto, il mappamondo e i traguardi non ci sono più. Si apre sopra la barra, come le schermate di lavoro.
- **Il menu «⋮» di Viaggi non c'è più**: le impostazioni sono nell'avatar, e l'archivio delle idee si apre dalla voce in fondo all'elenco, che compare quando l'archivio non è vuoto.
- **L'icona del passaporto** è un libretto con il mondo in copertina, disegnato dall'app. Il biglietto resta l'icona del codice d'invito.
- **Nessun evento** (07, regola 2): cambiare sezione vuol dire andare da un posto all'altro, non è una funzione, e nessuna soglia lo chiede. Il passaporto resta la cartolina e si conta solo quando si apre senza rete («Badge e mappamondo digitale»).

### Gli orari delle tappe e la linea del tempo (26 ottobre 2026)

Provando l'app, l'utente non voleva più le tappe «a pila»: le voleva sparse su una giornata dalle 0 alle 24 secondo l'orario, e voleva le regole per due tappe alla stessa ora o che si sovrappongono, «tutte, definite e poi costruite». Le regole sono in [04](../prodotto/04-itinerario.md), «Gli orari» (19–30). Tela, 127–131.

- **Le sovrapposizioni sono vietate, con le proposte** (scelto dall'utente fra «vietate» e «permesse con avviso»): una tappa non si mette sopra un'altra, e l'app propone l'orario libero più vicino, di spostare in avanti le tappe dopo, di accorciarla, un altro giorno, o di togliere qualcosa. Il programma è uno solo, anche in gruppo; le tappe in parallelo restano fuori.
- **Ogni tappa ha un orario, sempre proposto** (scelto dall'utente fra «sempre» e «facoltativo»): subito dopo l'ultima tappa del giorno, o nel primo spazio libero dalle 9. Le tappe che arrivano senza ora si mettono in fila da sole, con l'orario «proposto». Sul server `ora_inizio` resta facoltativo: le tappe di prima non si riscrivono.
- **La giornata è la linea del tempo**, al posto di «Percorso» ed «Elenco»: le ore a sinistra, le tappe come blocchi alti quanto durano, lo spazio libero vuoto, la linea di adesso il giorno stesso. Si apre all'altezza della prima tappa, o di adesso. La strada fra le tappe resta nella mappa del giorno, «Adesso» tiene il suo percorso.
- **L'ordine è quello degli orari**: riordinare l'elenco trascinando non c'è più. Si trascina la tappa sulla linea, a passi di cinque minuti; dove non può stare diventa rossa e, lasciata, torna al suo posto. Le proposte compaiono nel foglio della tappa, non durante il trascinamento: lì basta vedere il rosso.
- **I passi**: cinque minuti per l'orario (come il selettore), un quarto d'ora per la durata (come prima), un quarto d'ora toccando lo spazio vuoto. La prima ora proposta, le 9, e l'ordine delle proposte sono di Claude: dirlo se non vanno.
- **Il server non fa rispettare gli orari**, come non faceva rispettare la capienza (CLAUDE.md, regola 4): due salvataggi quasi insieme possono sovrapporsi, e la giornata lo mostra in rosso come una tappa arrivata senza rete.
- **Si misura** quando una tappa non entra, e che cosa si sceglie (`tappa_non_entrata`, 07): se la regola fa rinunciare ad aggiungere tappe, H2 lo deve sapere.

### Eliminare un viaggio (26 ottobre 2026)

Il punto aperto «per un viaggio definito che non si farà, oggi non c'è niente» (2.1). L'utente: «ovviamente si può eliminare un viaggio, e l'eliminazione rimuove tutte le cose collegate». Regola in [02](../prodotto/02-il-viaggio.md), 13. Tela, 132–133.

- **Solo se ci sei soltanto tu** (scelto dall'utente fra «il responsabile, per tutti», «il responsabile, sempre» e «solo se sei da solo»). Con altri dentro il pulsante c'è, spento, e dice perché.
- **In qualunque stato**, anche chiuso: «niente si cancella» (02, regola 11; 10, regola 8) diventa «niente si cancella da solo».
- **Si cancella tutto**, sul server in una volta (`elimina_viaggio`, con la stessa `privato.cancella_viaggio` della chiusura dell'account), e sul telefono la copia e i propri documenti. La conferma conta prima giorni, tappe, spese e documenti; dice se ci sono spese di chi è uscito.
- **Dove**: in fondo al viaggio, sotto «Invita qualcuno», e in «Chi c'è», al posto di «Esci dal viaggio», che chi è da solo non ha.
- **Si misura** (`viaggio_eliminato`, con lo stato e i giorni dalla creazione): un viaggio creato e poi buttato resta un `viaggio_creato`, e H2 e H5 lo devono poter togliere.

### Il budget (26 ottobre 2026)

Il punto aperto «budget di massima allo stato idea» (06, regola 1). L'utente lo vuole, e «una sorta di budgeting, per vedere visivamente lo stato attuale delle spese». Regole in [06](../prodotto/06-spese.md), 12–17. Tela, 134–136.

- **Tutti e due** (scelto dall'utente fra «del viaggio», «personale» e «tutti e due»): un budget del viaggio, che vedono tutti e che chiunque partecipi può cambiare, e uno di ciascuno, che vede solo lui. Da soli c'è solo quello del viaggio.
- **Il budget di massima dell'idea è lo stesso budget del viaggio**: messo da idea, resta quando arrivano le date.
- **Il confronto**: il viaggio con il totale, ciascuno con la propria parte. La tacca di «dove dovresti essere oggi» divide il budget per i giorni, e le spese di prima di partire contano subito.
- **Dove sta**: il budget del viaggio sul server, `viaggio.budget_importo` e `budget_valuta`, senza due versioni (è un numero, non un testo, e vince l'ultimo). Quello di ciascuno **solo sul suo telefono**, come le scelte delle notifiche: «lo vede solo lui» lo garantisce il telefono, non una regola di accesso, e non c'è niente da esportare o cancellare sul server. Cambiando telefono si rimette. Scelta di Claude nel costruirlo: dirlo se lo si vuole anche sugli altri telefoni.
- **Si misura** (`budget_impostato`, di chi e in che stato del viaggio): se il budget di massima è un motivo in più per definire un'idea (H5). Mai l'importo.

### La barra che segue il dito, la grattata più viva (26 ottobre 2026)

Seconde migliorie grafiche, chieste dall'utente: «animazioni stile iOS 27, il pallino che sposto fluido e che scorra insieme al dito», e «la grattata più animata, con il feedback aptico». Tela, 137–138.

- **La pillola si trascina**: tenendo il dito sulla barra e scorrendo, la pillola lo segue, un po' più grande, e si allunga sul nome della voce che ha sotto; a ogni voce nuova un tocco leggero del telefono. Lasciando, va sulla voce più vicina con una molla e la sezione cambia; il «+» si attraversa ma non si sceglie così. Un tocco fa la stessa corsa, con la molla al posto della curva. Con «Riduci movimento», niente molla e niente allungamento.
- **La grattata**: la patina luccica prima che la si tocchi, perdendo pezzi d'argento dove passa il dito, che cadono; il telefono vibra piano mentre si gratta, più spesso quanto più si scopre. Scoperto il paese, la patina salta via, il paese si gonfia e torna, e un anello di cobalto si allarga; il telefono dà il colpo pieno. Con «Riduci movimento», niente pezzi né anello, il paese compare.
- **Android** resta allineato a iOS: stessi gesti e stesse animazioni, finché non c'è un telefono per provarlo.
- **Nessun evento**: cambiare sezione e grattare non ne hanno (07).

### Le note scritte a mano, la barra più morbida, il mappamondo nuovo (1° novembre 2026)

Chieste dall'utente il 26 ottobre, dopo G.2; disegnate e costruite il 1° novembre. Tela, 139–145.

- **Le note scritte a mano** ([02](../prodotto/02-il-viaggio.md), regola 14): la sezione «Note» del viaggio c'è sempre, anche vuota, con «Scrivi una nota». La prima riga è il titolo, il resto si legge sotto. Le cambia chiunque sia nel viaggio, come le voci della lista; due versioni come per le voci, con «Tienile tutte e due». La risposta incollata resta com'era. Scelte di Claude: la prima riga come titolo, invece di un campo a parte; chi può cambiarle (tutti, come già permetteva il server). Nessuna migrazione: lo schema del 3 ottobre aveva già testo, versione e chi l'ha scritta. Si misura `nota_scritta`, con il viaggio e il suo stato.
- **La barra più morbida**: era «troppo meccanica» perché sotto il dito si ridisegnava tutta — i nomi si aprivano e chiudevano seguendo il dito, e le voci si spostavano. Ora sotto il dito la barra sta ferma e si muove solo la lente, che insegue il dito con una molla; dove passa, icone e nomi si scuriscono. Lasciando, la lente si posa sulla voce più vicina con la velocità del dito, e solo allora il nome si apre, senza rimbalzo. I due bordi della pillola hanno molle diverse — davanti più svelto, dietro più lento — così nella corsa si stira e all'arrivo torna della sua misura. Il resto resta com'era (tocco del telefono a ogni voce, il «+» che non si sceglie col dito, «Riduci movimento»).
- **Il mappamondo nuovo**: il globo grigio col reticolo «sembrava di trent'anni fa». Ora è la Terra di notte: una sfera d'inchiostro, chiara dove la luce la prende, con un alone cobalto; la terra fatta di puntini, calcolati nell'app dai confini veri; i paesi visti accesi, puntini bianchi su un alone cobalto. La scheda del globo è d'inchiostro, con i numeri grandi in cima. Da vicino, per grattare, i puntini lasciano il posto alle forme dei paesi; la grattata resta quella della 138, con l'anello bianco. Nel passaporto il globo nuovo sta piccolo sulla scheda bianca.
- **Il mappamondo si apre e si avvicina** (chiesto lo stesso giorno, dopo averlo visto: «non si può zoomare ed è molto statico», con quello di Tripsy come esempio da non copiare; tela, 146–148). L'utente ha scelto lo schermo intero e la scheda del paese toccato; niente rotazione da sola né rotte fra i viaggi. Poi, rivedendolo: «tutto a schermo intero, senza dover cliccare», niente tasti di zoom, la Terra satellitare, e «notte dove è notte e giorno dove è giorno».
  - **La Terra vera**, con il giorno e la notte di questo momento: dove è giorno la Terra di giorno, dove è notte le luci delle città, fra le due il crepuscolo ([ADR-005](../tecnico/adr/005-dati-geografici.md)). I paesi non visti un poco scuriti, quelli visti nei loro colori con un bordo bianco. Da vicino compaiono, appena, i confini di tutti. Il globo a puntini resta solo se la Terra non si carica.
  - **La schermata del mappamondo sta tutta sulla notte** (dopo la prova sul telefono): il blu riempie tutta la pagina, non solo la scheda del globo; il titolo sta accanto alla freccia, che è solo il segno bianco, senza riquadro; i paesi sono tessere velate. Vale solo per il mappamondo: le altre pagine tengono la freccia d'inchiostro.
  - **Si entra allargando**: sul mappamondo piccolo un tocco non apre niente; allargandolo con due dita ci si trova a tutto schermo, un poco più vicini, e stringendo le dita oltre la Terra intera si torna (o con la croce). A tutto schermo si gira col dito e si avvicina con due dita o con un doppio tocco, fino a sei volte; con VoiceOver scorrendo su e giù. Niente tasti + e −.
  - **Da vicino la Terra riempie lo schermo** (dopo la prova sul telefono): a tutto schermo il globo non è più un cerchio fisso dentro cui ci si avvicina, ma la sfera intera, che avvicinandosi esce dallo schermo e lo riempie, come una mappa.
  - **Tenendo premuto un paese** (dopo la prova sul telefono: un tocco veloce lo sceglieva per sbaglio mentre si girava il globo) il globo ci vola e lo contorna di bianco, con un colpo del telefono; un tocco chiude la scheda; sotto, la sua scheda: il codice in un timbro, il nome, «il tuo N° paese», quante volte e le città, e i biglietti dei viaggi, che si aprono. Un paese mai visto ha il timbro tratteggiato e «Non ancora». Mentre c'è un paese da grattare, il dito sul globo gratta: la patina d'argento sta sopra la Terra vera.
- **Le mappe della sezione Mappa a colori** (chiesto lo stesso giorno: «tonalità stile mappe di iPhone o Google maps»). Fra tre stili di Geoapify l'utente ha scelto quello «stile iPhone», `klokantech-basic`: terra color sabbia, acqua azzurra, parchi verdi, strade bianche, scritte sobrie ([ADR-006](../tecnico/adr/006-mappe-e-percorsi.md)). Scartati `osm-liberty`, più simile a Google ma affollato sotto le tappe, e `osm-bright`, vivace ma datato. Costa uguale: un riquadro è sempre un quarto di credito.
- **Il mappamondo che si apre sotto le dita, a puntini** (8 novembre 2026; tela, 144, 146–150). Rivedendo la G.3 l'utente non ha voluto «lo scatto in apertura con lo zoom» né «che la mappa è una foto»: «mi interessa più l'animazione che la grafica». Ha guardato come lo fa Revolut, da non copiare. Scelti i puntini e il giorno e la notte.
  - **Via la Terra satellitare**: la Terra è disegnata. La sfera è più chiara dove è giorno e buia dove è notte, i puntini sono chiari di giorno e spenti di notte, con il crepuscolo in mezzo; i paesi visti restano accesi. Da vicino le forme, con il velo della notte sulle terre non viste ([ADR-005](../tecnico/adr/005-dati-geografici.md)). Questo sostituisce «la Terra vera» qui sopra.
  - **Un globo solo** (149): niente pagina nuova. Allargando le dita sul globo piccolo, quello a tutto schermo parte dal suo posto e dalla sua misura e segue le dita; lasciato oltre metà strada, o con le dita che allargavano ancora, si apre con una molla che si porta dietro la loro velocità; se no torna giù. La pagina sotto sparisce mentre sale la notte, e la croce e i numeri arrivano per ultimi. Stringendo le dita sulla Terra intera, la stessa strada al contrario; la croce e «indietro» lo fanno scendere al suo posto. Con VoiceOver si apre con «Apri a tutto schermo», fra le azioni del globo.
  - **Il movimento** (150): il volo verso un paese va per il cerchio massimo, dura di più quanto è lungo e a metà si allontana un poco; arrivato, il paese si accende con un anello bianco. Lanciato col dito il globo continua e rallenta; a riposo gira piano verso est, da solo. Sono scelte di Claude, da giudicare col dito: le molle, le durate, la velocità del giro. Con «Riduci movimento» niente voli e niente giro: le cose arrivano.
  - **Sempre puntini, con le bandiere** (lo stesso giorno, dopo averlo provato: «non mi piace che i pallini poi si trasformano nella nazione: o li teniamo sempre o mai»; tela, 147, 148, 151). Sempre gli stessi: da vicino non compaiono più le forme dei paesi, e i puntini crescono con la Terra, come un mosaico visto da vicino. Provati anche puntini più fitti avvicinandosi: l'utente non li ha voluti. Le forme restano solo sotto la patina da grattare, che si gratta via sui puntini. I puntini dei paesi visitati hanno i colori della loro bandiera, ciascuno quello del punto della bandiera che gli corrisponde; la bandiera viene dall'emoji del telefono, senza rete, e se il telefono non ce l'ha i puntini restano bianchi. La bandiera sventola: un'onda lenta la attraversa da sinistra a destra ogni 2,6 secondi, e dove passa i puntini si gonfiano, si schiariscono e si alzano appena; tutto il paese respira ogni 3,4 secondi, e ogni puntino ha attorno la sua luce. Il paese tenuto premuto ingrandisce e schiarisce i suoi puntini (un paese mai visto li accende di bianco), con l'anello bianco. Con «Riduci movimento» la bandiera sta ferma.
- **Nessun evento** per la barra e il mappamondo (07, come prima).

### Le richieste dopo Copenaghen (25 novembre 2026)

Durante e dopo il viaggio a Copenaghen l'utente ha raccolto otto richieste (CR-01…CR-08), decise una per una il 25 novembre. Il motivo di fondo: il 21 novembre il tetto delle mappe si è esaurito a metà giornata (2000 riquadri, altri 1253 fermati: il 27% della quota gratuita di tutta l'app), e l'utente vuole un'app che accompagni la persona per tutto il giorno **senza mandarla fuori**. L'ordine di costruzione è nel [piano](../piano-di-costruzione.md), «Le richieste dopo Copenaghen». Cambiano scelte scritte: ognuna è segnata qui sotto.

- **CR-06 · Google al posto di Geoapify** ([ADR-014](../tecnico/adr/014-google-maps-platform.md), che alla costruzione sostituisce ADR-006). L'utente ha chiesto Google fra i fornitori, dopo il confronto: è l'unico che ha insieme i mezzi pubblici con gli orari veri, gli orari di apertura e le descrizioni dei luoghi, e la sua mappa nativa sul telefono non si paga a visualizzazione.
  - **La tappa tiene il `place_id` per sempre**, e le coordinate come copia da rinnovare entro 30 giorni: le condizioni di Google non permettono di tenerle di più. Era il motivo per cui ADR-006 l'aveva scartato.
  - **La mappa è quella nativa di Google** (`google_maps_flutter`), al posto di `flutter_map`. I segni delle tappe si disegnano dai nostri widget in immagini.
  - **La guida passo passo resta dentro Trolley**, con il Navigation SDK di Google: «la tendenza deve essere usare la mia app». Un tasto apre Google Maps o Mappe di Apple per chi preferisce. Il capitolo [08](../prodotto/08-mappa.md), regola 2, resta com'era.
  - **Le condizioni europee, lette il 26 novembre**: il contenuto di Places (nomi, indirizzi, orari, descrizioni) e i passi di Routes non si usano con nessuna mappa, nemmeno di Google; da Places si tengono solo `place_id` e coordinate. Proposto il misto (Google per mappa e guida, OpenStreetMap per i posti), l'utente ha scelto **solo Google**: sulla mappa solo il nostro (titolo, numero, colore della tappa), indirizzi e orari in schermate senza mappa, e il dettaglio della tappa con **due schede, «Info» e «Mappa»**, mai insieme ([ADR-014](../tecnico/adr/014-google-maps-platform.md)).
  - **Un tetto unico per tutta l'app, alle quote gratuite** (scelto dall'utente, «per ora»): una destinazione del Navigation SDK è un «portami lì» intero, e le prime 1000 al mese sono gratis per tutta l'app. Al tetto «Vai» passa a Google Maps. Il rischio, scritto: chi consuma il tetto lo consuma per tutti, che è quello che ADR-006 evitava con il tetto per persona. Per la demo si decide un budget.
- **CR-07 · I tragitti e i mezzi** ([04](../prodotto/04-itinerario.md), regole 34–39).
  - **Ogni tragitto ha il suo mezzo**: a piedi, bici, mezzi pubblici, auto, monopattino o taxi. Lo sceglie l'assistente che scrive l'itinerario (il prompt che si copia lo chiede, [ADR-010](../tecnico/adr/010-itinerario-incollato.md)); più avanti la generazione del viaggio dentro l'app. Senza, fra le due tappe compare «Come ci vai?» e sceglie la persona.
  - **Fra due tappe si vede il tragitto**; se lo spazio libero non basta, la linea lo colora e propone un mezzo più veloce o di spostare la tappa dopo. **Non blocca niente**: le regole degli orari restano quelle.
  - **I mezzi pubblici** sono un percorso a passi — a piedi fino alla fermata, la linea, l'ora, quante fermate, dove scendere — che segue la posizione: il passo in corso si accende. Le parti a piedi sono guidate dentro Trolley.
  - **Monopattino**: tempi e guida come la bici, più un tasto per le app di noleggio installate. **Taxi**: tempi e guida in auto, più un tasto per le app dei taxi. Nessun contratto, nessun prezzo.
  - **Durante il viaggio**, se con il mezzo scelto non si arriva in tempo, «Adesso» propone di cambiarlo.
  - **I tempi della giornata sono una stima nostra** (scelta dell'utente del 27 novembre 2026, [ADR-015](../tecnico/adr/015-i-tragitti.md)): le condizioni di Google non lasciano conservare durate né percorsi, e chiederli tutti a ogni apertura della giornata costerebbe. Trolley stima dalla distanza e dal mezzo, anche senza rete; Google dice il tempo vero quando si tocca il tragitto, e lo si vede solo finché è aperto. Cambia la regola 39: senza rete restano il mezzo e la stima.
  - **Il mezzo si sceglie nella tappa e nella guida** (scelta dell'utente del 28 novembre 2026, provando il passo 1: toccare la pillola fra le tappe era «scomodissimo»): nel foglio della tappa «Come ci arrivi?», durante la guida dalla scheda in basso, con tutti e sei i mezzi (con i mezzi pubblici si apre Google Maps finché non c'è il percorso a passi). La pillola sulla giornata resta, solo da vedere (tela, 166, 170–172).
  - Cambia il capitolo 04, «Cosa resta fuori»: i tempi di spostamento fra le tappe ora ci sono. La chiamata diretta a un modello dall'app resta fuori finché non si decide la generazione del viaggio.
- **CR-05 · Adesso sa quando partire** ([09](../prodotto/09-durante-il-viaggio.md), regole 13–17).
  - **Una tappa è imminente quando è ora di partire** per arrivarci: l'inizio, meno il tragitto, meno un margine. Prima sta in piccolo, con quanto manca («Alle 15:00 · fra 3 h 20»), e in alto c'è il tempo libero.
  - **Il tragitto si calcola da dove sei**, se c'è la posizione; senza, da quello fra le tappe.
  - **Una notifica «Parti fra 10 minuti»**, programmata dal telefono dal tragitto previsto, che si spegne come gli altri promemoria.
  - **Con la posizione «sempre»** (aggiunta dall'utente lo stesso giorno) partono le notifiche localizzate: l'ora di partire da dove sei, l'arrivo alla tappa («Segna fatta»), la guida vicino a un luogo, i locali aperti vicino all'ora dei pasti. Senza, restano quelle programmate. Cambia il capitolo 09, «Cosa resta fuori», e il 14.
  - **La posizione esce dal telefono** per queste notifiche, solo verso il server e Google, solo per un tragitto o una ricerca di locali, arrotondata a circa 100 m, mai salvata e mai nei registri. Cambia il capitolo 08, regola 7. **È una domanda per l'avvocato** ([per la revisione](../legale/per-la-revisione.md), 27).
  - **Passo 1 costruito il 28 novembre 2026** (tela, 177–180). Scelte di Claude nel disegnarlo, da rivedere provandolo: l'ora di partire è l'inizio meno il tragitto, e il «margine» è l'anticipo con cui la tappa torna in grande (un quarto d'ora), così «Parti fra 10 min» si vede davvero; il tempo libero sta su una scheda bianca, perché il cobalto è per quello che si fa adesso; finché la tappa non comincia, sul cobalto c'è «Portami» al posto di «Fatta»; entro 150 m si è già lì; senza mezzo si parte all'inizio, con «Come ci vai?»; il tragitto da dove si è è la stima di Trolley, senza Google, con la posizione a circa 100 m e di nuovo ogni 300 m, solo mentre «Adesso» è aperta.
  - **Passo 2 costruito il 29 novembre 2026** (tela, 83, 84; la notifica, regola 15). Scelte di Claude, da rivedere provandola: arriva dieci minuti prima dell'ora di partire, con il tragitto dalla tappa prima e il suo mezzo (la stima di Trolley: la notifica si programma prima, e in tasca il telefono non sa dove si è); senza tappa prima, posto o mezzo non c'è, perché non si sa quando partire; arriva anche fuori dalle 10–21, perché segue l'ora delle tappe che la persona ha scelto; toccata apre «Adesso»; si spegne a parte, «È ora di partire». Cambia una tappa, e la notifica si riprogramma.
- **CR-04 · Rimandare una tappa saltata** ([04](../prodotto/04-itinerario.md), regole 31–33).
  - **«Salta» chiede cosa fare**: «Rimandala» — più tardi oggi, domani, o un altro giorno, con le proposte degli orari — oppure «Saltala e basta». Rimandata, torna da fare al suo nuovo posto.
  - **Senza rete** si può solo saltarla: «Rimandala» è spenta e dice perché, come ogni spostamento (04, regola 26). I gesti senza rete restano quattro.
  - **Una tappa saltata si può rimandare anche dopo**, dalla tappa stessa.
  - **Costruita il 25 novembre** (tela, 152–155). Scelte di Claude nel disegnarla: le tre proposte in un foglio solo, senza un passo «Rimandala» prima; «Un altro giorno» come elenco dei giorni con l'orario già proposto; nel giorno in cui era, «più tardi» si cerca dalla fine del suo posto, così non la si rimette prima di quando era. Si misura `tappa_rimandata` (quando, da dove, durante il viaggio).
- **CR-02 · La mappa di dove sei** ([08](../prodotto/08-mappa.md), regola 8). Durante il viaggio la mappa si apre su di te e sulla tappa dopo, con il tragitto disegnato; le altre tappe di oggi più piccole. Due tasti allargano a tutta la giornata o a tutto il viaggio.
  - **Costruita il 29 novembre 2026** (tela, 159). Scelte di Claude, da rivedere provandola: la linea è dritta, da te alla tappa, con a metà il mezzo e la stima di Trolley (ADR-015): niente Google a ogni apertura, che costerebbe e che le condizioni europee non lasciano disegnare su una mappa; la strada vera la dà «Portami». La mappa ti inquadra una volta, non a ogni passo, così non scappa sotto le dita; ritoccando «Mappa» nella barra si torna su di te. Le altre tappe di oggi restano, più piccole della prossima com'erano già; la scheda in basso dice «Alle 12:00 · 12 min a piedi da qui» (senza mezzo, la distanza) e tiene «Portami», «Fatta», «Salta». «Dove sei» c'è solo mentre il viaggio è in corso, con la posizione e un giorno che è oggi. Evento nuovo `vista_mappa_scelta`.
- **CR-03 · Qui vicino e gli orari** ([08](../prodotto/08-mappa.md), regole 9–10; [09](../prodotto/09-durante-il-viaggio.md)).
  - **Un elenco «Qui vicino»**, in «Adesso» e sulla tappa: caffè, ristoranti, bar, con la distanza a piedi, aperto o chiuso e fino a che ora. Da uno: «Aggiungilo come tappa» o «Portami lì». **Non sulla mappa**: le condizioni europee di Google sembrano vietare di mostrare nomi e orari dei luoghi su una mappa (da verificare, [punti aperti](../punti-aperti.md)).
  - **«Qui vicino» costruito il 29 novembre 2026** (passo 1; tela, 181–184). Scelte di Claude, da rivedere provandolo: la riga sta in «Adesso» sotto la scheda grande e sotto «Info» nel dettaglio di una tappa con un posto; si cerca entro circa 800 m, venti locali al massimo, il più vicino prima, con «Tutto», «Caffè», «Ristoranti», «Bar»; la distanza e il tempo a piedi li calcola il telefono; dove si è va a Google arrotondato a circa 100 m, come per i mezzi; senza posizione, da «Adesso», si dice di aprirlo da una tappa. «Portami lì» usa la stessa guida, ma il locale non diventa una tappa: il mezzo non si scrive e all'arrivo non c'è niente da segnare. «Aggiungilo come tappa» apre il foglio con il posto già scelto e un nome nostro secondo il tipo e l'ora («Caffè», «Pranzo», «Cena», «Aperitivo»), perché il nome di Google non si tiene (ADR-014); a piedi, all'orario di adesso o dopo la tappa. Ogni scelta in alto è una chiamata, contata sul tetto come una ricerca; tornandoci non si richiede.
  - **Gli orari delle tappe**: per le tappe dei prossimi sette giorni Trolley controlla se a quell'ora il posto è aperto, e se no lo dice sulla tappa con le proposte degli orari.
  - **Gli orari delle tappe costruiti il 29 novembre 2026** (passo 2; tela, 185–186). Scelte di Claude, da rivedere provandolo: si chiede quando il viaggio si aggiorna (con la rete), solo per le tappe da fare con un posto di Google, una volta per posto e per giorno, da ogni telefono; si tiene solo il verdetto, non gli orari (ADR-014); la tappa chiusa è **gialla**, non rossa, perché si può fare lo stesso; cinque casi («chiuso a quell'ora», «chiuso tutto il giorno», «chiude prima della fine», «chiuso per ora», «ha chiuso»); nel dettaglio, sotto «Info» e mai accanto alla mappa, il perché con gli orari di quel giorno e due proposte — l'orario più vicino dello stesso giorno in cui è aperto e libero, il giorno più vicino da oggi in poi —; spostarla vuole la rete; una tappa spostata o cambiata non ha verdetto finché non si richiede, salvo che gli orari di quel posto siano già arrivati quel giorno. Le feste restano fuori.
  - Cambia il capitolo 08, «Cosa resta fuori»: i dati propri su luoghi e orari restano fuori, ma quelli del fornitore entrano.
- **CR-01 · La guida** ([09](../prodotto/09-durante-il-viaggio.md), regola 18).
  - **«Raccontamelo»** compare in «Adesso» entro circa 150 m da una tappa o da un'attrazione nota. La scheda — la storia, tre curiosità, cosa guardare — la scrive un modello **solo se la si tocca**, citando le fonti. Testo breve, con «Ascolta» che lo legge con la voce del telefono.
  - **Una scheda per luogo, per tutti**: si conserva sul server legata al `place_id`, con «Segnala un errore», e si riscrive dopo sei mesi.
  - È la prima chiamata a un modello: passa da una funzione del server, con un tetto per persona e il suo evento.
  - **Costruita il 30 novembre 2026** ([ADR-016](../tecnico/adr/016-i-racconti-dei-luoghi.md); tela, 187–191). Scelte dell'utente il 29 novembre: **Claude Haiku 5.5**, i luoghi da **Wikipedia** (le voci con le coordinate, non le attrazioni di Google), **20 schede nuove al giorno** a persona. Cambia una scelta scritta: la scheda è legata alla voce di Wikipedia (`it:12345`), non al `place_id`. Scelte di Claude, da rivedere provandolo: «Sei vicino a …» sopra «Qui vicino», con il libro giallo; la posizione è quella «da lontano» di «Adesso» (~100 m), quindi «vicino» è approssimato; per una tappa si prende la voce entro 150 m il cui titolo somiglia di più; al modello vanno i primi 15 000 caratteri della voce; «Ascolta» con la voce del telefono, «Ferma la lettura» per smettere; «Segnala un errore» con tre motivi; senza rete in «Adesso» la riga non c'è, dalla tappa sì se la scheda era già stata aperta.
  - **Più avanti, guide vere**: testi di guide, in abbonamento o in pacchetti a parte («Le chiese di Copenaghen»). Va deciso nella fase 6 ([13](../prodotto/13-piani-e-pagamenti.md)), dove la regola 4 oggi parla solo del pacchetto viaggio.
- **CR-08 · Il viaggio raccontato, in stile Wrapped** ([10](../prodotto/10-chiusura-e-ricordo.md), regole 10–14).
  - **Per ogni viaggio chiuso**, schermate a scorrimento come le storie: i numeri del viaggio, i momenti, i traguardi, una schermata finale.
  - **Si condivide**: l'ultima schermata diventa un'immagine verticale per le storie, senza dati sensibili (niente spese esatte, orari o nomi di altri). Cambia il capitolo 10, «Cosa resta fuori».
  - **I momenti sono foto del telefono**, scelte fra quelle scattate nei giorni e vicino alle tappe; la persona le cambia. **Non lasciano mai il telefono**, come i documenti; nell'immagine condivisa solo quelle scelte, e la condivide la persona.
  - **I traguardi animati solo se il viaggio è verificato** (10, regola 4); agli altri non si dice cosa mancava.
  - Gratuito, come traguardi e mappamondo (13, regola 7): scelta di Claude, dirlo se no.
  - **Disegnata e costruita il 4 dicembre 2026** (tela, 192–202). Scelte dell'utente lo stesso giorno: **niente musica**, per ora; **alla chiusura il racconto si apre da solo**, al posto del riepilogo, che viene dopo l'ultima schermata con i saldi; **una notifica il giorno dopo la fine**, se il racconto non è ancora stato visto («Porto è finito: ecco il vostro racconto», una volta sola, dal telefono). Proposte di Claude, da rivedere sulla tela: momenti fino a tre foto scattate entro circa 500 m da una tappa; il permesso alle foto chiesto solo da «Aggiungi le tue foto»; nell'immagine da condividere un interruttore «Con le foto».

### Il dettaglio della tappa (26 novembre 2026)

Provando la CR-04 sull'iPhone l'utente non voleva che aprendo una tappa uscisse il foglio per cambiarla: «vorrei una sorta di schermata di dettaglio della tappa», con «un tasto edit che apre quella modale». Tela, 156–158.

- **Si apre da ovunque** (scelto dall'utente fra «ovunque», «solo da Adesso» e «durante il viaggio»): «Adesso», «Oggi» e «Domani», la giornata, la mappa. Una tappa nuova apre il foglio come prima, e anche una da ricollocare, senza giorno: va sistemata.
- **Dentro**: quando (giorno e orario), cosa e quanto dura; durante il viaggio «Fatta» e «Salta» (che chiede, tela 152); segnata, com'è andata, con «Riportala da fare», e da saltata «Rimandala» (157); dove, con «Portami lì» e «Apri in Mappe», o «Cerca il posto» se non è sulla mappa (158); il documento di quel momento, cioè dello stesso giorno con l'ora dentro la tappa; chi l'ha aggiunta.
- **La matita in alto** apre il foglio di sempre, che ora serve solo a cambiarla: «Com'è andata?» è passato nel dettaglio.
- **La mini mappa, la descrizione e la guida arrivano con Google** (scelto dall'utente: «dopo Google»): oggi una mappa costa a riquadro (ADR-006), con Google no (ADR-014). Il posto lo terranno il dettaglio e la CR-01.
- **Il pulsante in alto a destra di «Adesso»** apre tutto il viaggio, e aveva il biglietto: lo stesso simbolo, nello stesso posto, che in «I tuoi viaggi» vuol dire «codice d'invito». Ora ha la valigia della sezione Viaggi.
- **Nessun evento**: aprire una tappa è andare da un posto all'altro (07, regola 2). I gesti che ci sono dentro hanno i loro (`tappa_marcata`, `tappa_rimandata`).

## Ricordo e traguardi

### Fuori dall'app (11 dicembre 2026)

La giornata in tasca, i mezzi sullo schermo bloccato e «+ Spesa» nel Centro di Controllo, costruiti come disegnati (tela, 203–210; [09](../prodotto/09-durante-il-viaggio.md), regole 20 e 21). Tre scelte prese costruendo: la giornata è accesa di partenza e si spegne dal profilo («Sullo schermo bloccato»), perché è il modo di segnare le tappe senza aprire l'app, la leva della verifica; dove la tela diceva «ti resta 1 h 20» resta solo «chiude alle 18:00», perché il tempo che resta lo dà già il conto alla rovescia; le fermate coi mezzi sono una stima che si aggiorna da sola, perché la posizione in sottofondo non si usa ([ADR-017](../tecnico/adr/017-fuori-dall-app.md)).

### Le richieste dell'11 dicembre 2026

L'utente ha dato la sua numerazione intera: CR-01–08 sono le richieste di Copenaghen, CR-09 i link d'invito ritirati solo dal responsabile, CR-10 la registrazione e il primo ingresso, CR-11 il mappamondo, CR-12 i link monouso o per più persone, CR-13 la live activity; più due bug di Android (BUG-01, la Community che non c'è; BUG-02, le sottolineature sulla barra). Deciso con la CR-12: **un link d'invito fa entrare più persone**, e togliere qualcuno ritira solo il link con cui era entrato e quelli che aveva creato; prima li ritirava tutti, ed era questo a farli sembrare monouso. Con la CR-09 i link li ritira solo chi è responsabile. Deciso con la CR-10: **la misurazione parte spenta**, e si accende solo con un consenso esplicito, che si rifiuta e si revoca. Il resto è nel [piano](../piano-di-costruzione.md#le-richieste-dell11-dicembre-2026).

### Il mappamondo più fitto e senza spiegazioni (CR-11, 11 dicembre 2026)

L'utente: i puntini più fitti, perché si riconoscano le forme dei paesi, senza aggiungere contorni; e via le frasi che spiegano il mappamondo («Giralo col dito · allargalo per entrarci», «grattalo col dito», «Si accende con i viaggi chiusi…»), perché si capisce da solo. I puntini passano da circa 3500 a circa 25 000, più piccoli (provati prima 8000 e 14 000; «ancora più definiti», lo stesso giorno). Resta «il tuo 5° paese», che festeggia e non spiega; nella scheda di un paese restano «Non ancora» e «Un paese nuovo», senza il resto della frase. Le etichette per VoiceOver restano intere. Le richieste dopo Copenaghen sono numerate dall'utente: la live activity è la CR-13.

### Badge e mappamondo digitale

Sono una cartolina, non un motore. Servono a chiudere il viaggio con qualcosa in mano e a dare una forma alla storia di chi viaggia.

Vanno costruiti, non misurati come leva di ritorno — e soprattutto non vanno caricati di un'aspettativa che non possono sostenere.

### Viaggi passati: il passaporto digitale

Si possono inserire viaggi già fatti. Riempiono il mappamondo e danno senso al profilo fin dal primo giorno, ma l'inquadramento è quello di un **passaporto**: un promemoria di dove si è stati, e si ferma lì. I viaggi che contano per il prodotto sono quelli futuri, fatti *con* l'app.

Due conseguenze che non si negoziano:

- **Restano fuori dalla North Star.** Un viaggio del 2019 inserito in trenta secondi non dimostra niente sull'uso dell'app, e contarlo come "viaggio chiuso" fa mentire proprio la metrica che dovrebbe dire la verità. Nelle metriche compare come numero a sé, letto come **curiosità e non come adozione**.
- **Sono marcati visivamente come importati.** Non possiamo certificare che siano stati fatti davvero, e il segno visibile è ciò che protegge l'economia dei traguardi: un traguardo verificato e uno dichiarato non devono somigliarsi.

---

## Progetto

### Stack: Flutter

Si sviluppa in **Flutter**, un solo codice per iOS e Android. La motivazione completa e le alternative scartate stanno in [ADR-001](../tecnico/adr/001-stack.md).

Due conseguenze immediate: **Android smette di essere una seconda costruzione** e diventa quasi solo lavoro di rifinitura, il che cambia il significato della riga "Android in fase successiva" nella visione; e i punti in cui Flutter è meno naturale — file locali, permessi, comportamento in background — coincidono proprio con le parti delicate di questo prodotto, quindi vanno affrontati per primi invece che per ultimi.

### "Trolley" è un nome in codice

Serve a identificare il progetto adesso, quasi sicuramente non sarà il nome finale. Non si investe un'ora sull'identità visiva finché non è deciso. Il 16 ottobre 2026 l'utente ha portato un marchio approvato con questo nome ([Il marchio](#il-marchio-logo-icona-e-avvio-16-ottobre-2026)): se il nome resta in codice o diventa quello vero non è scritto qui.

## Decisioni registrate altrove

Queste sono decise, ma il loro posto naturale è dentro il documento che le motiva.

| Decisione | Dove |
|---|---|
| Pacchetto viaggio a €9,99, acquistabile solo prima del viaggio | [Modello di business](../discovery/05-modello-di-business.md) |
| Il premium sblocca la persona per le funzioni individuali, il viaggio per quelle collaborative | [Modello di business](../discovery/05-modello-di-business.md) |
| Niente bundle di gruppo nell'MVP | [Modello di business](../discovery/05-modello-di-business.md) |
| Esportazione gratuita, reimportazione a pagamento | [Modello di business](../discovery/05-modello-di-business.md) |
| Booking come ricavo da commissioni, separato dall'abbonamento | [Modello di business](../discovery/05-modello-di-business.md) |
| Server autoritativo con copia locale e quattro gesti scrivibili offline | [Tecnico 00 — Architettura](../tecnico/00-architettura.md) |
| Beta in due ondate: prima tutto tranne la parte pubblica, poi matching e sicurezza | [Punti aperti](../punti-aperti.md) |
| Regola di verifica del viaggio, con deroga amministrativa per le prove | [Funzionale 02 — Il viaggio](../prodotto/02-il-viaggio.md) |
| Navigazione disegnata dentro Trolley, con percorso e posizione in tempo reale | [Funzionale 08 — Mappa](../prodotto/08-mappa.md) |
| Valuta predefinita scelta dalla persona, euro iniziale | [Funzionale 06 — Spese](../prodotto/06-spese.md) |
| Accesso con email, Google e Apple | [Funzionale 01 — Account e profilo](../prodotto/01-account-e-profilo.md) |
| Peso dei viaggi nella North Star: 1 + 0,1 per giorno, tetto a 2 | [Metriche di successo](../discovery/04-metriche-di-successo.md) |
| Le idee contano a parte, non come viaggi creati | [Metriche di successo](../discovery/04-metriche-di-successo.md) |
| Profondità del viaggio esclusa dalle metriche | [Metriche di successo](../discovery/04-metriche-di-successo.md) |
| Community misurata separatamente, a cadenza mensile | [Metriche di successo](../discovery/04-metriche-di-successo.md) |
