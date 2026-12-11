# 10 — Chiusura e ricordo

## A cosa serve

Far sì che un viaggio lasci qualcosa invece di svanire. È la fase su cui poggia il ritorno fra un viaggio e l'altro — con un'avvertenza scritta nelle decisioni: i traguardi sono **una cartolina, non un motore**, e non vanno caricati di un'aspettativa che non possono sostenere.

---

## Schermate

- **Riepilogo di chiusura** — cosa è successo, quanto si è speso, cosa si è guadagnato
- **Passaporto** — tutti i viaggi, in ordine
- **Mappamondo** — paesi e città visitati, grattati
- **Traguardi** — cosa si è sbloccato e cosa manca

---

## Regole di comportamento

1. **Un viaggio si chiude da solo alla data di fine**, o a mano prima.
2. **La chiusura mostra un riepilogo**: giorni, tappe fatte, spesa totale e propria, saldi rimasti, paesi e città nuovi.
3. **Un viaggio chiuso è *verificato*** secondo la regola del [capitolo 02](02-il-viaggio.md): una tappa per ogni giorno, l'app aperta sul posto con la geolocalizzazione attiva, e tutte le tappe marcate come completate o saltate durante il viaggio.
4. **Solo i viaggi verificati assegnano i traguardi pieni.** Gli altri si chiudono normalmente e riempiono il passaporto, ma non sbloccano niente.
5. **Il mappamondo si gratta con qualunque viaggio chiuso**, verificato o no, importato compreso. È il ricordo, non il merito. Non spiega come si usa: si gira, si allarga e si gratta col dito senza frasi che lo dicano (CR-11, 11 dicembre 2026).
6. **I viaggi importati sono marcati visibilmente come tali**, ovunque compaiano. Un traguardo verificato e uno dichiarato non devono somigliarsi: è quel segno a proteggere il valore di entrambi.
7. **Traguardi e mappamondo non sono mai limitati dal piano.** Un profilo di viaggiatore mutilato dal gratuito non sarebbe esponibile.
8. **Niente si cancella da solo.** Un viaggio chiuso resta per sempre, in qualunque piano. Lo elimina solo chi ci è rimasto da solo, se lo vuole ([02](02-il-viaggio.md), regola 13).
9. **A un anno dalla chiusura arriva un promemoria gentile** — "un anno fa eri a Lisbona" — che intercetta la persona nel momento in cui sta ripensando a partire.

### Il viaggio raccontato

Chiesto dall'utente dopo Copenaghen (CR-08, [decisioni](../decisioni/prodotto.md#le-richieste-dopo-copenaghen-25-novembre-2026)), da costruire.

10. **Ogni viaggio chiuso ha il suo racconto**, in stile Wrapped: schermate che scorrono come le storie — i numeri del viaggio (giorni, tappe fatte, chilometri dai tragitti, il mezzo più usato, la spesa, i paesi e le città nuovi), i momenti, i traguardi, e una schermata finale. **Alla chiusura si apre da solo**, al posto del riepilogo, che viene dopo l'ultima schermata con i saldi; poi si riapre dal viaggio nel passaporto. Il giorno dopo la fine, se non l'ha ancora visto, la persona riceve una notifica che lo apre ([14](14-notifiche.md)). Niente musica, per ora.
11. **I momenti sono foto del telefono**: con il permesso alle foto, Trolley ne propone alcune scattate nei giorni del viaggio e vicino alle tappe, e la persona le cambia. **Le foto non lasciano mai il telefono**, come i documenti ([03](../tecnico/03-documenti-sul-dispositivo.md)): né il server né la copia le conoscono. Senza permesso, i momenti vengono dal programma (la prima tappa, il giorno più pieno, la tappa più lontana).
12. **I traguardi, con le loro animazioni, solo se il viaggio è verificato** (regola 4). Un viaggio non verificato ha il suo racconto senza quella schermata, e non si dice cosa mancava.
13. **Si condivide**: l'ultima schermata diventa un'immagine verticale per le storie, che la persona manda dove vuole dal foglio di condivisione del telefono. Senza dati sensibili: niente importi esatti, orari, documenti o nomi degli altri; delle foto solo quelle scelte.
14. **È gratuito**, come traguardi e mappamondo (regola 7).

**Costruito il 4 dicembre 2026** (tela, 192–202). Le storie scorrono da sole ogni sei secondi; un tocco a destra va avanti, a sinistra indietro, tenendo premuto si fermano; il finale aspetta. I numeri: le tappe fatte e saltate, la strada fatta con il mezzo più usato (dalla stima dei tragitti, ADR-015), la spesa con la propria parte, il paese o la città nuovi. I momenti: fino a tre foto scattate nei giorni del viaggio entro 500 m da una tappa non saltata, una per giorno finché ce ne sono; senza permesso o senza foto, la prima tappa, il giorno più pieno e la tappa più lontana. La cartolina e l'immagine da condividere (1080 × 1920) hanno il biglietto, i giorni, le tappe fatte, la strada, il paese nuovo, il timbro se verificato e le foto scelte, con un interruttore per toglierle. Le regole in `dominio/racconto_viaggio.dart`.

---

## Casi limite

| Situazione | Comportamento |
|---|---|
| Il viaggio non supera la verifica | Si chiude lo stesso, senza rimproveri. Non si spiega cosa sarebbe servito: sarebbe un invito a barare |
| Quasi nessuna chiusura fallisce la verifica | Non è un problema dell'utente, è la regola che è troppo generosa. Si stringe, ed è una metrica sorvegliata |
| Quasi nessuna chiusura **supera** la verifica | È il rischio opposto, e con questa regola è il più probabile: se i traguardi non li prende nessuno, l'economia dei premi muore prima di nascere. Va sorvegliato dal primo giorno, e la leva è aiutare a marcare le tappe, non ammorbidire la regola |
| Un viaggio importato si sovrappone a uno vero | Convivono. Il mappamondo non conta due volte la stessa città |
| Un viaggio importato aggiunto per sbaglio | Lo si cambia o lo si toglie: l'ha aggiunto a mano chi guarda. Un viaggio vero chiuso invece resta (regola 8) |
| Un viaggio importato in un paese mai visto con l'app | Il paese è sul mappamondo, già colorato: non si gratta. Grattare è il premio di un viaggio fatto |
| Il viaggio è durato un giorno | Si chiude e vale 1,0 punti viaggio. È esattamente il comportamento che si vuole incoraggiare |

---

## Cosa resta fuori

- Il passaporto da mostrare agli altri: resta personale. Si condivide solo l'immagine del racconto (regola 13)
- Le foto del viaggio dentro Trolley: il racconto le legge dal telefono e non le conserva (regola 11)
- Traguardi a tempo o stagionali
