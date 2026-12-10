# 03 — Documenti sul dispositivo

I documenti sono il dato più delicato che Trolley tocca — carte d'identità, passaporti, biglietti con nome e codice — e sono l'unica entità che **non lascia mai il telefono**. Questo capitolo esiste per rendere quella frase verificabile invece che dichiarata.

---

## Dove stanno

Nella cartella `Application Support/documenti` del contenitore dell'app, in una sottocartella per viaggio ([ADR-008](adr/008-documenti-sul-telefono.md)): entra nel backup come `Documents`, ma non compare mai nell'app File. Solo il percorso e i metadati finiscono nel database locale; il file sta sul disco.

Due proprietà vengono gratis dal sistema, e vanno **verificate invece che date per scontate**:

- il contenuto del contenitore dell'app è cifrato a riposo dal sistema operativo, legato al codice di sblocco del telefono;
- rientra nel backup di sistema, quindi cambiare telefono li porta con sé.

Se la verifica dicesse il contrario su una delle due piattaforme, la cifratura va aggiunta esplicitamente: è un requisito, non un vantaggio ereditato.

**Verificato su iOS il 3 ottobre 2026** (iPhone 18 Pro, iOS 27.0.1, prove in `ios/RunnerTests`): ogni documento prende esplicitamente la classe `complete`, più forte di quella predefinita, e resta nel backup; l'app rilegge entrambe le cose a ogni salvataggio e rifiuta il documento se non tornano. **Android, scritto il 25 novembre 2026 e non ancora verificato su un telefono** ([ADR-008](adr/008-documenti-sul-telefono.md)): Android non ha una protezione per file, ma cifra la memoria dell'app con le chiavi della persona (cifratura per file, obbligatoria da Android 10). Il documento è cifrato con il codice di sblocco e si legge dal primo sblocco dopo l'accensione: è meno di `complete`, quanto la classe predefinita di iOS. L'app controlla che la cifratura ci sia e che il file stia nella memoria giusta, e rifiuta il documento altrimenti. Il backup su Google **non** li porta, per scelta: si ferma a 25 MB per app e oltre non salva niente, nemmeno il resto. Li porta il passaggio da telefono a telefono (Android 12 e successivi), e il foglio di un documento nuovo lo dice.

---

## Le foto del racconto (CR-08)

Le foto del telefono per i momenti del racconto di un viaggio seguono la stessa regola: **non lasciano il telefono**. Non diventano documenti e non si copiano nel contenitore dell'app: il canale `trolley/foto` (PhotoKit su iOS, MediaStore su Android; `dati/foto.dart`) legge solo quando e dove sono state scattate e un'anteprima per mostrarle. Della scelta il telefono tiene solo gli identificativi del sistema, nelle impostazioni locali (`momenti:<viaggio>`), che si cancellano con il viaggio. L'immagine da condividere si disegna sul telefono e la manda la persona, dal foglio di condivisione del sistema.

## Le regole che vanno fatte rispettare dal codice

1. **Nessun percorso di codice invia un documento.** Non c'è un endpoint che li accetti: la protezione più forte è che il posto dove metterli non esista.
2. **L'entità `documento` non entra nella coda di sincronizzazione.** Va escluso esplicitamente, con un test che fallisce se qualcuno la aggiunge.
3. **Niente miniature o anteprime fuori dal contenitore**, nemmeno nella cache condivisa del sistema.
4. **Niente nella libreria foto.** Un documento acquisito con la fotocamera va nel contenitore, non nel rullino.
5. **Eliminare un documento elimina il file**, non solo la riga. E rimuovere un viaggio rimuove la sua cartella.
6. **Disinstallare l'app porta via i documenti.** È una conseguenza di dove stanno, e va detta alla persona quando carica il primo documento e nella schermata di chiusura account — non scoperta dopo.

---

## Casi da gestire

| Situazione | Comportamento |
|---|---|
| Spazio sul telefono esaurito | L'errore di sistema va tradotto in una frase comprensibile. Il documento non si salva a metà |
| File enorme | Si comprime se è un'immagine, si accetta com'è se è un PDF. Il limite è lo spazio del telefono, non una nostra quota |
| Il file originale viene spostato o cancellato fuori dall'app | Si copia sempre dentro il contenitore al momento dell'acquisizione. Non si conservano riferimenti a file altrui |
| Ripristino da backup su un telefono nuovo | I documenti tornano con il database, e i percorsi devono reggere un contenitore con un identificativo diverso: **mai salvare percorsi assoluti**, sempre relativi alla cartella dell'app |

L'ultima riga è l'errore classico di questa architettura, e si manifesta solo settimane dopo, sul telefono nuovo di qualcun altro.

---

## Cosa resta fuori

- Sincronizzazione fra i dispositivi della stessa persona
- Condivisione con i compagni di viaggio
- Copia di sicurezza gestita da noi
