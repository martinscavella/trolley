# Documentazione tecnica

Come è fatta l'app. È il documento che chi sviluppa — persona o agente — apre prima di scrivere codice, e che serve a evitare che ogni funzione reinventi le proprie regole.

Il comportamento atteso sta in [`../prodotto/`](../prodotto/); qui c'è come si realizza.

Lo stack è deciso: **Flutter**, un solo codice per iOS e Android. Il ragionamento e le alternative scartate sono in [ADR-001](adr/001-stack.md).

## Capitoli

| # | Capitolo | Contenuto |
|---|---|---|
| 00 | [Architettura](00-architettura.md) | Cosa gira sul telefono e cosa su un server, e perché. I confini |
| 01 | [Modello dati](01-modello-dati.md) | Entità, relazioni, stati, invarianti. La parte da cui dipende tutto il resto |
| 02 | [Sincronizzazione e offline](02-sincronizzazione-e-offline.md) | Cosa è essenziale senza rete, cosa è a scelta, come si risolvono i conflitti fra più autori |
| 03 | [Documenti sul dispositivo](03-documenti-sul-dispositivo.md) | Dove stanno, come sono protetti, cosa succede cambiando telefono |
| 04 | [Integrazioni](04-integrazioni.md) | Tasso di cambio, invio SMS, deep link differito, mappe. Per ciascuna: costo, limiti, comportamento senza rete |
| 05 | [Community e sicurezza](05-community-e-sicurezza.md) | Profili pubblici, ricerca, collegamenti, segnalazione e blocco lato dati |
| 06 | [Privacy e conformità](06-privacy-e-conformita.md) | Dati trattati, basi giuridiche, conservazione, età, cosa non esce mai dal telefono |
| 07 | [Misurazione](07-misurazione.md) | Eventi, dove finiscono, come si leggono contro le soglie delle ipotesi |

## ADR

Le decisioni architetturali che vale la pena motivare per iscritto vivono in `adr/`, una per file, con la forma: contesto, opzioni considerate, scelta, conseguenze.

- [**ADR-001** — Stack e piattaforma](adr/001-stack.md) ✅
- [**ADR-002** — Persistenza locale](adr/002-persistenza-locale.md) ✅
- [**ADR-003** — Backend](adr/003-backend.md) ✅
- [**ADR-004** — Deep link differito](adr/004-deep-link-differito.md) ✅
- [**ADR-005** — Dati geografici](adr/005-dati-geografici.md) ✅
- [**ADR-006** — Mappe, percorsi e il tetto alla spesa](adr/006-mappe-e-percorsi.md) ✅ *(Geoapify; il fornitore passa a Google con ADR-014)*
- [**ADR-007** — Interfaccia: componenti di sistema e Liquid Glass](adr/007-interfaccia-e-liquid-glass.md) ✅
- [**ADR-008** — Documenti sul telefono: dove, come si proteggono, come si leggono](adr/008-documenti-sul-telefono.md) ✅
- [**ADR-009** — Tassi di cambio: chi li scarica, da dove, come si usano](adr/009-tassi-di-cambio.md) ✅
- [**ADR-010** — Itinerario incollato: il formato del ritorno, la nota, l'elenco dei modelli](adr/010-itinerario-incollato.md) ✅
- [**ADR-011** — La verifica del numero di telefono](adr/011-verifica-del-telefono.md) ✅
- [**ADR-012** — Le notifiche, prima parte: i promemoria programmati dal telefono](adr/012-notifiche-locali.md) ✅
- [**ADR-013** — Le sezioni: una barra sola, una pila per sezione](adr/013-le-sezioni.md) ✅
- [**ADR-014** — Google Maps Platform al posto di Geoapify](adr/014-google-maps-platform.md) ✅ *(CR-06: passi 1–5 costruiti, il 5 è il rinnovo delle coordinate)*
- [**ADR-015** — I tragitti: il mezzo nella tappa, i tempi stimati da noi, Google quando si apre](adr/015-i-tragitti.md) *(CR-07: passo 1 costruito il 27 novembre 2026)*
- [**ADR-016** — I racconti dei luoghi: Wikipedia, Claude Haiku 5.5, una scheda per tutti](adr/016-i-racconti-dei-luoghi.md) *(CR-01, costruita il 30 novembre 2026)*
- [**ADR-017** — Fuori dall'app: la live activity senza push, i gesti dallo schermo bloccato nella coda](adr/017-fuori-dall-app.md) *(CR-13, costruita l'11 dicembre 2026)*
