# ADR-017 — Fuori dall'app: la live activity senza push, i gesti dallo schermo bloccato nella coda

**Stato**: accettata l'11 dicembre 2026, con la CR-13 ([decisioni](../../decisioni/prodotto.md#fuori-dallapp-11-dicembre-2026); [09](../../prodotto/09-durante-il-viaggio.md), regole 20 e 21; tela, 203–210).

## Contesto

La CR-13 mette «Adesso» fuori dall'app, sullo schermo bloccato e nella Dynamic Island, con «Fatta» e «Salta» che si toccano senza aprire l'app. Coi mezzi pubblici mostra le fermate. «+ Spesa» sta nel Centro di Controllo. La prova del 4 dicembre 2026 ([punti aperti](../../punti-aperti.md#le-live-activity-e-i-widget-chiesti-dallutente-il-4-dicembre-2026)) ha mostrato due limiti:

- Senza il programma sviluppatori non ci sono push: la live activity la può aggiornare solo l'app, mentre gira.
- I gesti fatti fuori dall'app non passano dalla coda di Dart: la regola 7 vuole che non si perdano.

## Decisione

1. **Le viste si calcolano prima.** `dominio/in_tasca.dart` traduce la giornata di «Adesso» in una `VistaInTasca`, che porta con sé anche le viste successive:
   - `poi` sono le viste che vengono col tempo (il tempo libero, poi «Parti fra 10 min», poi la tappa). L'estensione passa alla seguente quando `staleDate` scade, cioè quando `context.isStale` è vero.
   - `dopo` è la vista dopo un «Fatta» o un «Salta», con la tappa segnata.

   Lo stato sta sotto i 4 KB di ActivityKit perché le chiavi sono corte e le viste successive sono al massimo due.
2. **La live activity parte da «Adesso»**, quando la si apre durante un viaggio, e dalla guida coi mezzi, che le mette sopra le fermate. Una sola per volta: quella di un altro viaggio si chiude.
3. **«Fatta» e «Salta» sono un `LiveActivityIntent`.** Gira nel processo dell'app, avviata in sottofondo, e fa quattro cose:
   - legge la posizione una volta, con un limite di 8 secondi e il permesso «mentre usi l'app»;
   - mette il gesto, con la sua ora e la posizione, nel gruppo di app `group.com.aionlabs.trolley`;
   - passa la live activity alla vista `dopo`;
   - avvisa Dart.

   Dart svuota il gruppo nella coda (`segnaTappa` con l'ora vera) quando arriva l'avviso, all'avvio e al ritorno in primo piano, e controlla il «sul posto» con quella posizione. Il gesto vale come dall'app, verifica compresa.
4. **I tasti che vogliono l'app la aprono con un link** `trolley://fuori/<azione>`, cioè «Portami», «Qui vicino», «Tutti i passi» e «+ Spesa». Il controllo del Centro di Controllo (iOS 18) usa `OpenURLIntent`. Dart li legge con AppLinks e apre «Adesso» con l'azione.
5. **Coi mezzi le fermate sono una stima.** Si parte dalla posizione dell'ultima volta che l'app ha girato, proiettata sulla linea. Dopo si va avanti con l'orario: ogni vista dura fino all'ora stimata della fermata dopo. **La posizione in sottofondo non si usa** (ADR-014, `allowBackgroundLocationUpdates: false`).
6. **Il canale `trolley/in_tasca`** sta dietro l'interfaccia `TelefonoInTasca` (regola 5). Su Android è `TelefonoSenzaTasca`, che non mostra niente.

## Conseguenze

- Si costruisce un secondo target, l'estensione `Fuori`, con il suo gruppo di app firmato dal team gratuito. Il profilo scade ogni 7 giorni come quello dell'app.
- Una giornata cambiata da un altro partecipante non arriva sullo schermo bloccato finché l'app non gira.
- Le fermate in tasca possono sbagliare se il mezzo è in ritardo. Si corregge alla prima apertura.
- Lo schermo bloccato si vede senza sbloccare il telefono. La giornata è accesa di partenza, si spegne dal profilo e l'informativa lo dice. La domanda è per l'avvocato ([per la revisione](../../legale/per-la-revisione.md), 34).
