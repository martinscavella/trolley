# ADR-005 — Dati geografici

**Stato**: accettata

## Contesto

Servono per due cose molto diverse:

1. **Destinazioni e mappamondo** — scegliere "Lisbona, Portogallo" quando si crea un viaggio, e grattare paesi e città sul mappamondo. Insieme chiuso, valori stabili, serve **anche senza rete** perché la destinazione fa parte dei dati base del viaggio.
2. **Luoghi delle tappe** — "quel ristorante", "il museo": insieme aperto, sterminato, e nessuno se lo aspetta senza rete.

Trattarli come un problema solo porta a sbagliarne uno dei due.

## Decisione

**Due strade separate.**

**Per destinazioni e mappamondo: un elenco incorporato nell'app.** Paesi e città principali, con coordinate e codice del paese. Pesa poco, funziona senza rete, costa zero per sempre e non dipende da nessuno. Si aggiorna con i rilasci, cosa che per l'elenco dei paesi del mondo è una cadenza più che sufficiente.

**Per i luoghi delle tappe: la ricerca del fornitore di mappe**, quello già scelto in [ADR-006](006-mappe-e-percorsi.md). Richiede rete, ed è accettabile: si aggiunge una tappa mentre si pianifica, non mentre si è persi in una città senza segnale.

## Conseguenze

- **Il mappamondo non dipende da nessun servizio esterno.** La parte del prodotto che deve durare anni — la storia di viaggio di una persona — non poggia su un fornitore che può cambiare condizioni.
- **Una tappa può esistere senza coordinate.** Se la ricerca non trova il luogo o non c'è rete, la tappa si crea lo stesso con il solo nome: resta nell'itinerario, non compare sulla mappa, e si può completare dopo. Una funzione che rifiuta un inserimento perché manca la rete sarebbe contro il principio di tutta l'architettura.
- **Le destinazioni sono un insieme chiuso**, quindi il mappamondo non dovrà mai indovinare a quale paese appartiene una città.
- **Una città scritta a mano che non è nell'elenco** non gratta il mappamondo. È un caso da gestire nell'interfaccia, non da nascondere.

## Realizzazione

- **Le fonti non chiedono attribuzione.** Paesi e settemila città del mondo da **Natural Earth** (pubblico dominio, versione fissata: rigenerare dà lo stesso elenco), con i nomi in italiano — Lisbona, Monaco di Baviera. I **comuni italiani** da **Wikidata** (CC0), perché Natural Earth ne ha una cinquantina: Firenze sì, Matera e Positano no. Chi fa una gita di un giorno cerca spesso un paese piccolo.
- **Lo scrive `app/tool/genera_destinazioni.dart`**, che scarica le fonti e produce `app/assets/destinazioni.tsv` (paesi e città per la ricerca, circa 650 KB) e `app/lib/dati/paesi.dart` (i nomi dei paesi, per scriverli senza caricare l'elenco).
- **La ricerca è tollerante e pesa la probabilità.** Maiuscole, accenti e apostrofi non contano; si trova anche col nome inglese (Munich, Florence). Conta come corrisponde — il nome intero, l'inizio, l'inizio di una parola — e quanto è grande e vicina la meta: chi usa l'app è italiano, quindi Valencia è in Spagna prima che in Venezuela, e "roma" dà Roma, poi la Romania.
- **I comuni omonimi si distinguono con la provincia** (Samone TO e Samone TN), le città omonime nello stesso paese con la regione. Gli stati-città compaiono una volta sola, come paese.
- **Quello che l'elenco non conosce si scrive com'è**, e poi si sceglie il paese — o nessuno, dicendo che sul mappamondo non comparirà. Si va anche in un paese intero, senza città.
- Il viaggio conserva solo il nome e il codice del paese: le coordinate stanno nell'elenco, e si ritrovano da lì (`ElencoDestinazioni.trova`), da qualunque nome della città — una meta scritta a mano può essere «Copenhagen» senza paese — e, senza paese, la più probabile. Dalla fase 3.2 servono a centrare la mappa di un viaggio senza tappe sulla mappa, e a cercare i posti delle tappe vicino alla meta.
- **I confini del mappamondo** (fase 4.2) stanno in `app/assets/confini.bin`, circa 110 KB, scritto da `app/tool/genera_confini.dart`: i paesi di Natural Earth alla scala 1:10m, con gli stessi codici dell'elenco, semplificati a un decimo di grado — sul globo di un telefono un punto vale 40 km — e con un punto almeno ogni due gradi, perché un confine lungo un parallelo resti curvo. Natural Earth tiene i territori d'oltremare dentro il loro stato: quelli che l'elenco ha come paesi (la Guyana francese, la Martinica, le Svalbard) si prendono dalle sue «map units» e si tolgono dallo stato. Il globo lo disegna l'app, con una proiezione ortografica: nessun fornitore di mappe, nessuna rete. I paesi troppo piccoli per il globo sono un punto, dove l'elenco li mette.
- **La Terra del mappamondo** (1° novembre 2026, rifatta l'8 novembre; tela, 144–150): disegnata, non fotografata. Le immagini della NASA del 1° novembre sono uscite dall'app, con i loro 40 MB di memoria. Un programma della scheda grafica, `app/shaders/sfera.frag`, colora la sfera: ogni punto del disco torna al suo punto della Terra e lì è giorno o notte secondo dove sta il sole in quel momento (`dominio/sole.dart`, le formule dell'almanacco, meno di un grado di errore), con una striscia di crepuscolo e l'atmosfera sul bordo; lo stesso programma stende il velo della notte sulle terre viste da vicino. I puntini (`Confini.puntini`, 90 000 punti della spirale di Fibonacci tenuti dove c'è terra, dai confini: circa 25 000, fitti abbastanza perché le forme dei paesi si riconoscano senza contorni; erano 12 000 fino alla CR-11, l'11 dicembre 2026) sono chiari di giorno e spenti di notte: questo lo calcola il disegno, punto per punto, e vale anche se il programma non si carica (allora la sfera è un fondo sfumato). Da vicino sono gli stessi, e crescono con la Terra. Il sole si aggiorna ogni minuto.
- **Le bandiere sui puntini** (8 novembre 2026; tela, 151): i colori vengono dall'emoji della bandiera, che il telefono disegna senza rete (`Bandiera` in `aspetto/mappamondo.dart`): si disegna una volta, se ne leggono i pixel, e ogni puntino del paese prende il colore del punto della bandiera che corrisponde alla sua posizione nel contorno più grande del paese. Nessun file di bandiere nell'app, nessun fornitore. Un'emoji che non è una bandiera (meno di due colori) non vale, e i puntini restano bianchi.
- **I luoghi delle tappe** si cercano in «Dove?» con la ricerca di Geoapify ([ADR-006](006-mappe-e-percorsi.md)), vicino alle altre tappe del viaggio o alla meta, e le loro coordinate si conservano in `tappa.lat` e `tappa.lon`. Il posto va col suo nome: si cambiano insieme e, se due persone li cambiano insieme, si sceglie insieme.
