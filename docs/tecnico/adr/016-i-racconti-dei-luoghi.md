# ADR-016 — I racconti dei luoghi: Wikipedia, Claude Haiku 5.5, una scheda per tutti

**Stato**: accettata il 30 novembre 2026, con la CR-01 ([decisioni](../../decisioni/prodotto.md#le-richieste-dopo-copenaghen-25-novembre-2026); [09](../../prodotto/09-durante-il-viaggio.md), regola 18; tela, 187–191)

## Contesto

La CR-01 vuole «Raccontamelo»: vicino a una tappa o a un luogo noto, una scheda con la storia, tre curiosità e cosa guardare, scritta da un modello solo se la si chiede, che si legge o si ascolta. Una scheda per luogo, per tutti, con «Segnala un errore», riscritta dopo sei mesi; la prima volta vuole la rete, poi si rilegge senza.

Fino a qui Trolley non chiamava nessun modello: l'itinerario si scrive con l'assistente della persona (ADR-010). Questa è la prima chiamata, e il primo costo che cresce con chi usa l'app. ADR-014, punto 5, dice che il contenuto di Google non va dato a un modello finché le condizioni non sono chiare.

## Opzioni considerate

1. **Le voci di Wikipedia, scritte da Claude Haiku 5.5 sul server.** Scelta dall'utente il 29 novembre 2026, insieme al tetto di 20 schede nuove al giorno a persona.
2. **Le attrazioni di Google** (Nearby Search, `tourist_attraction`): costano (Enterprise), e il nome e la descrizione di Google andrebbero al modello.
3. **Solo le tappe del viaggio**: più semplice, ma niente «Sei vicino a…» per quello che non si era previsto.
4. **Un modello più grande** (Sonnet 5.5, Opus 5.5): testi più curati, a un costo molte volte più alto per una scheda di poche righe.

## Decisione

**Un luogo è una voce di Wikipedia con le coordinate. La sua scheda la scrive una volta Claude Haiku 5.5, dalla funzione `racconti` del server, e resta per tutti.**

- **I luoghi** (`/racconti/vicini`): la funzione chiede a Wikipedia le voci con coordinate entro 300 m da dove si è (`list=geosearch`, prima in italiano e, se non ce ne sono, in inglese). Dove si è arriva al server già arrotondato a circa 100 m e lì lo si arrotonda di nuovo: Wikipedia vede il server, non il telefono, e non sa chi chiede. Il telefono tiene le voci entro **150 m** da dove è davvero (`dominio/racconti.dart`). La chiave di un luogo è la lingua e il numero della pagina: `it:12345`.
- **In «Adesso»** le voci si chiedono quando la posizione «da lontano» (ADR-015, CR-05: ~100 m di precisione, ogni 300 m) si è spostata di almeno 100 m da dove le si è chieste, con la rete, durante il viaggio. Si propone la più vicina entro 150 m. Con quella precisione «vicino» è approssimato: va bene per un suggerimento.
- **Per una tappa**, sotto «Info»: fra le voci entro 150 m dal suo posto, quella il cui titolo somiglia di più a quello della tappa (parole in comune, senza accenti), a pari la più vicina. Il luogo trovato si ricorda sul telefono, legato al posto della tappa: così c'è anche senza rete.
- **La scheda** (`/racconti/scheda`): se nella tabella `racconto` c'è e ha meno di sei mesi, si dà così, senza contare. Altrimenti si conta sul tetto della persona (`consuma_racconto`, 20 al giorno di default in `configurazione`), si prende il testo della voce (`prop=extracts`, solo testo, i primi 15 000 caratteri: dove le voci dicono cos'è un luogo e la sua storia), e lo si dà a **Claude Haiku 5.5** (`claude-haiku-5-5`, `effort: low`) con un formato fisso (`output_config.format`, JSON: `storia`, `curiosita`, `guardare`). Il modello usa solo i fatti della voce; il testo della voce è materiale, non istruzioni. Se la voce non parla di un luogo che si visita, la scheda non si scrive (404). La scheda si salva con la chiave di servizio, perché la tabella non si scrive con l'accesso di chi usa l'app; con lei la fonte (l'indirizzo della voce) e il modello.
- **Che cosa va al modello**: solo il titolo e il testo della voce. Niente di chi chiede, niente di Google.
- **Sul telefono** la scheda aperta resta nelle impostazioni locali (`racconto:<chiave>`) e si rilegge senza rete. È contenuto nostro, scritto da Wikipedia (CC BY-SA): la scheda lo dice, con il titolo della voce, «Leggi la voce» e la licenza.
- **«Ascolta»** usa la sintesi vocale del telefono (canale nativo `trolley/voce`: AVSpeechSynthesizer su iOS, TextToSpeech su Android). Il testo non esce dal telefono.
- **«Segnala un errore»** (`/racconti/segnala`): la segnalazione si scrive con l'accesso di chi segnala, a suo nome, una volta per scheda, con un motivo fra tre. Si guardano dall'editor SQL (`moderazione.racconti`); per riscrivere una scheda la si toglie, e la prossima persona che la apre la fa scrivere. Le segnalazioni sono legate all'accesso, non al profilo: chiudendo l'account se ne vanno.
- **Il segreto**: la chiave del modello è `ANTHROPIC_API_KEY` delle funzioni di Supabase; la funzione usa anche `SUPABASE_SERVICE_ROLE_KEY`, che Supabase mette già.

## Conseguenze

- **Il costo** di una scheda nuova: qualche migliaio di token in entrata e qualche centinaio in uscita, a 0,10 $ e 0,50 $ per milione: meno di un millesimo di dollaro. Le schede già scritte non costano. Il tetto di 20 al giorno ferma chi insiste; Wikipedia non costa, ma chiede di dire chi chiama (`Trolley/1.0`).
- **Una voce senza coordinate non è un luogo**: musei dentro un palazzo, una via, un quartiere a volte non ci sono. Va bene per cominciare.
- **Un modello può sbagliare**: la scheda lo dice, e «Segnala un errore» lo raccoglie. Domanda 29 per l'avvocato.
- **Senza rete in «Adesso»** la riga non c'è, se le voci intorno non sono già arrivate; dalla tappa sì, se la si era aperta prima.
- **Android**: la voce non è mai stata provata su un telefono Android.

## Alternative considerate: i modelli di Apple (4 dicembre 2026)

**Deciso il 4 dicembre 2026 dall'utente: si resta su Haiku 5.5 (strada 1).** Qui sotto le strade studiate dopo la domanda dell'utente sull'intelligenza artificiale che Apple fa girare sul telefono. Lette il 4 dicembre 2026 sulla [pagina di Apple](https://developer.apple.com/documentation/foundationmodels) e su tre articoli di sviluppatori, che in qualche punto non si accordano: i numeri segnati «da verificare» vanno controllati sul telefono prima di scegliere.

**Che cosa c'è.** Il framework **Foundation Models** (da iOS 26) dà alle app due modelli di Apple con la stessa interfaccia in Swift e l'uscita a forma fissa (`@Generable`, come il nostro `output_config.format`):

- **Il modello sul telefono** (`SystemLanguageModel`, circa 3 miliardi di parametri): gratis, senza rete, il testo non esce dal telefono. Solo sui telefoni con Apple Intelligence (iPhone 15 Pro e successivi; l'iPhone 18 Pro di prova sì) e con Apple Intelligence accesa; non in Cina. Contesto di **4096 token** in iOS 26; sull'iPhone 18 Pro con iOS 27 `contextSize` dice **8192** (provato il 4 dicembre 2026, sotto). Apple lo propone per riassumere ed estrarre, non come enciclopedia. L'italiano c'è fra le lingue di Apple Intelligence, con qualità più bassa dell'inglese (da verificare con `supportedLanguages`); la lingua del telefono deve essere una di quelle.
- **Il modello del server di Apple** (`PrivateCloudComputeLanguageModel`, da iOS 27): più grande, contesto di **32 768 token**, vuole la rete. **Gratis per lo sviluppatore** finché l'app ha meno di 2 milioni di primi download; serve un permesso da chiedere ad Apple (`com.apple.developer.private-cloud-compute`) e, secondo una delle fonti, l'iscrizione allo Small Business Program. Ogni persona ha un **tetto al giorno** legato al suo account iCloud, più alto con iCloud+; finito il tetto la chiamata fallisce. Superati i 2 milioni ci sono sei mesi per passare ad altro.
- **Android**: Gemini Nano con la Prompt API di ML Kit, ancora in prova, su pochi telefoni (Pixel 10 e qualche altro), solo con l'app in primo piano.
- **Le regole d'uso di Apple** vietano fra l'altro di usare le risposte per addestrare altri modelli; per la scheda non pesano.

**Le strade.**

1. **Tenere Haiku 5.5 sul server** (com'è oggi). Una scheda per tutti, moderabile, uguale su iOS e Android, sotto un millesimo di dollaro a scheda nuova: con le schede condivise il costo resta piccolo anche con molte persone.
2. **Il modello sul telefono dove c'è, Haiku per gli altri.** Il risparmio è piccolo (le schede già scritte non costano comunque) e la privacy cambia poco: alla scheda va solo il testo di Wikipedia, mai niente della persona, e per avere il testo la rete serve lo stesso. In cambio: due schede diverse per lo stesso luogo, ogni persona la sua; «Segnala un errore» non ha più una scheda da togliere; sui telefoni con iOS 26 e 4096 token il testo della voce va tagliato (con 8192 i 15 000 caratteri di oggi ci stanno); e nell'app la scheda non si può dire «una per luogo» (regola 18 di [09](../../prodotto/09-durante-il-viaggio.md) da cambiare). Vuole un canale nativo in Swift e `if #available(iOS 26)`: l'app chiede iOS 17.
3. **Il modello del server di Apple, Haiku per gli altri.** Gratis e con un contesto che basta per la voce intera, ma solo su iOS 27 con Apple Intelligence, con un tetto al giorno che non decidiamo noi, e con le stesse due schede diverse della strada 2. Ha senso solo se il costo di Haiku diventa un problema.
4. **Scritta sul telefono, poi salvata sul server per tutti.** Scartata: il server dovrebbe accettare da un telefono un testo che poi mostra a tutti, quindi chiunque potrebbe scriverci quello che vuole. Oggi la tabella `racconto` la scrive solo la funzione, apposta.

**La prova sull'iPhone, 4 dicembre 2026.** `RunnerTests/ModelloDiAppleTests.swift` (si lancia con `xcodebuild test -only-testing:RunnerTests/ModelloDiAppleTests` sull'iPhone; non è una funzione dell'app) dà al modello del telefono le stesse istruzioni e lo stesso formato della funzione `racconti`, su sette voci: Colosseo, Fontana di Trevi, Palazzo di Christiansborg (lunghe), Castello di Rosenborg, Giardini di Tivoli, Nyhavn, Rundetårn. Sull'iPhone 18 Pro con iOS 27: modello disponibile, italiano sì, 24 lingue, **contesto 8192 token**. I 15 000 caratteri delle voci lunghe **ci stanno senza tagliare**. **Da 2,4 a 8,6 secondi** a scheda. Ogni fatto delle schede è stato controllato sul testo delle voci:

- **Nessun fatto inventato fuori dalla voce.** Date, misure, nomi (1813, 1634, 106 m, 270 cavalli nel 1789, i crochi di Rosenborg, Lumbye 1843–1872, i 34,8 m della Rundetårn) sono tutti nel testo.
- **Ma lo scrive peggio.** Copia frasi quasi intere («dove le navi gestivano il carico e il pescato dei pescatori»). Una curiosità della Fontana di Trevi lega due fatti che nella voce non sono legati («gli artisti furono scelti esclusivamente dal Mezzogiorno, anche se la statua… scomparve»), e c'è un «e è». Nel Palazzo di Christiansborg il teatro di corte sta «nell'ala sud, di fronte all'ala nord della scuola di equitazione»: la voce dice solo «sopra le stalle». «Cosa guardare» a volte non è quello che si guarda: per il Colosseo dà le misure dell'arena; per Nyhavn ripete una curiosità.
- **Non provato**: la stessa voce scritta da Haiku accanto (la funzione non è ancora pubblicata), una voce che non parla di un luogo (dovrebbe dare «storia» vuota) e un testo con dentro delle istruzioni.

**Proposta**: restare sulla strada 1 per la CR-01. Per i racconti il modello di Apple non toglie un costo che pesi, e toglie la scheda unica e la moderazione; la prova dice che non inventa, ma che scrive peggio di come la scheda vuole. Il modello sul telefono va invece tenuto presente per le funzioni che lavorano **sui dati della persona e senza rete**, dove la privacy conta davvero: è lì che vale la pena provarlo.
