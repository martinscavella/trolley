import 'package:flutter_test/flutter_test.dart';
import 'package:trolley/dominio/mappa.dart';
import 'package:trolley/dominio/notifiche.dart';
import 'package:trolley/dominio/stato_viaggio.dart';
import 'package:trolley/dominio/tragitti.dart';

void main() {
  // Venerdì 16 ottobre 2026, a mezzogiorno.
  final adesso = DateTime(2026, 10, 16, 12);

  ViaggioPerLeNotifiche porto({
    StatoViaggio stato = StatoViaggio.definito,
    int mancano = 3,
    int diNessuno = 0,
    int documenti = 1,
    String? citta = 'Porto',
    List<({String id, DateTime data, int daSegnare})> giorni = const [],
  }) => ViaggioPerLeNotifiche(
    id: 'porto',
    stato: stato,
    citta: citta,
    // Giovedì 22.
    inizio: DateTime.utc(2026, 10, 22),
    fine: DateTime.utc(2026, 10, 25),
    mancano: mancano,
    diNessuno: diNessuno,
    documenti: documenti,
    giorni: giorni,
  );

  group('prima di partire', () {
    test('due giorni prima alle 18, se manca qualcosa; porta a Prima di '
        'partire', () {
      final [n] = notificheDa([porto()], adesso: adesso);
      expect(n.tipo, TipoNotifica.primaDiPartire);
      expect(n.quando, DateTime(2026, 10, 20, 18));
      expect(n.titolo, 'Si parte giovedì per Porto');
      expect(n.testo, 'Mancano 3 cose da mettere in valigia.');
      expect(n.dovePorta, (
        tipo: TipoNotifica.primaDiPartire,
        viaggioId: 'porto',
        giornoId: null,
      ));
    });

    test('se non manca niente, non c\'è niente da dire (14, regola 4)', () {
      expect(
        notificheDa([porto(mancano: 0, documenti: 2)], adesso: adesso),
        isEmpty,
      );
    });

    test('passate le 18 di due giorni prima, il giorno prima; poi più', () {
      final [n] = notificheDa([porto()], adesso: DateTime(2026, 10, 20, 19));
      expect(n.quando, DateTime(2026, 10, 21, 18));
      expect(n.titolo, 'Si parte domani per Porto');
      expect(
        notificheDa([porto()], adesso: DateTime(2026, 10, 21, 19)),
        isEmpty,
      );
    });

    test('le cose che mancano, in una frase sola; senza città il posto non '
        'si nomina', () {
      final [n] = notificheDa([
        porto(mancano: 1, diNessuno: 2, documenti: 0, citta: null),
      ], adesso: adesso);
      expect(n.titolo, 'Si parte giovedì');
      expect(
        n.testo,
        'Manca una cosa da mettere in valigia, 2 cose del viaggio non le '
        'porta nessuno e sul telefono non c\'è ancora nessun documento.',
      );
    });

    test('un viaggio già in corso non chiede più di partire', () {
      expect(
        notificheDa([porto(stato: StatoViaggio.inCorso)], adesso: adesso),
        isEmpty,
      );
    });
  });

  group('le tappe da segnare', () {
    final giorni = [
      (id: 'g1', data: DateTime.utc(2026, 10, 16), daSegnare: 2),
      (id: 'g2', data: DateTime.utc(2026, 10, 17), daSegnare: 0),
      (id: 'g3', data: DateTime.utc(2026, 10, 18), daSegnare: 1),
    ];

    test('alle 21 dei giorni in cui ne resta qualcuna, una volta per giorno; '
        'portano alla giornata', () {
      final notifiche = notificheDa([
        porto(stato: StatoViaggio.inCorso, giorni: giorni),
      ], adesso: adesso);
      expect(
        [for (final n in notifiche) n.quando],
        [DateTime(2026, 10, 16, 21), DateTime(2026, 10, 18, 21)],
      );
      expect(notifiche.first.titolo, "Com'è andata oggi a Porto?");
      expect(
        notifiche.first.testo,
        'Restano 2 tappe da segnare: fatta o saltata, un tocco ciascuna.',
      );
      expect(
        notifiche.last.testo,
        'Resta una tappa da segnare: fatta o saltata, basta un tocco.',
      );
      expect(notifiche.first.dovePorta.giornoId, 'g1');
      expect(notifiche.first.dovePorta.tipo, TipoNotifica.tappeDaSegnare);
    });

    test('passate le 21, quella di oggi non c\'è più', () {
      final notifiche = notificheDa([
        porto(stato: StatoViaggio.inCorso, giorni: giorni),
      ], adesso: DateTime(2026, 10, 16, 21, 30));
      expect([for (final n in notifiche) n.dovePorta.giornoId], ['g3']);
    });
  });

  group('le idee che scadono', () {
    ViaggioPerLeNotifiche idea(String id, DateTime scadenza, {String? citta}) =>
        ViaggioPerLeNotifiche(
          id: id,
          stato: StatoViaggio.idea,
          citta: citta,
          scadenza: scadenza,
        );

    test(
      'alle 10 del giorno in cui compare il sollecito; portano all\'idea',
      () {
        final [n] = notificheDa([
          idea('valencia', DateTime.utc(2026, 10, 31), citta: 'Valencia'),
        ], adesso: adesso);
        expect(n.quando, DateTime(2026, 10, 17, 10));
        expect(n.titolo, "Valencia è ancora un'idea?");
        expect(n.testo, 'Completa le date per sbloccare il resto.');
        expect(n.dovePorta, (
          tipo: TipoNotifica.ideaCheScade,
          viaggioId: 'valencia',
          giornoId: null,
        ));
      },
    );

    test('al massimo una al giorno in tutto, la prima a scadere per prima', () {
      final notifiche = notificheDa([
        idea('b', DateTime.utc(2026, 10, 31)),
        idea('a', DateTime.utc(2026, 10, 31)),
        idea('c', DateTime.utc(2026, 10, 30)),
      ], adesso: adesso);
      expect(
        [for (final n in notifiche) (n.dovePorta.viaggioId, n.quando.day)],
        [('c', 17), ('a', 18), ('b', 19)],
      );
      expect(notifiche.first.titolo, "Questo viaggio è ancora un'idea?");
    });

    test('chi la apre dopo che il sollecito è comparso la riceve lo stesso, '
        'finché l\'idea è viva', () {
      final [n] = notificheDa([
        idea('a', DateTime.utc(2026, 10, 20)),
      ], adesso: adesso);
      expect(n.quando, DateTime(2026, 10, 17, 10));
      expect(
        notificheDa([idea('a', DateTime.utc(2026, 10, 15))], adesso: adesso),
        isEmpty,
      );
    });

    test('mentre si è in viaggio aspetta la fine (14, casi limite)', () {
      final notifiche = notificheDa([
        porto(
          stato: StatoViaggio.inCorso,
          mancano: 0,
        ).copiaConDate(DateTime.utc(2026, 10, 16), DateTime.utc(2026, 10, 20)),
        idea('a', DateTime.utc(2026, 10, 20)),
      ], adesso: adesso);
      expect(
        [
          for (final n in notifiche)
            if (n.tipo == TipoNotifica.ideaCheScade) n.quando,
        ],
        [DateTime(2026, 10, 21, 10)],
      );
    });

    test('un periodo cambiato è un\'idea nuova: la chiave cambia', () {
      final [prima] = notificheDa([
        idea('a', DateTime.utc(2026, 10, 31)),
      ], adesso: adesso);
      final [dopo] = notificheDa([
        idea('a', DateTime.utc(2026, 11, 30)),
      ], adesso: adesso);
      expect(prima.chiave, isNot(dopo.chiave));
    });
  });

  group('il racconto, il giorno dopo la fine (CR-08)', () {
    ViaggioPerLeNotifiche fatto({
      StatoViaggio stato = StatoViaggio.inCorso,
      bool visto = false,
      bool importato = false,
    }) => ViaggioPerLeNotifiche(
      id: 'porto',
      stato: stato,
      citta: 'Porto',
      inizio: DateTime.utc(2026, 10, 14),
      fine: DateTime.utc(2026, 10, 16),
      importato: importato,
      raccontoVisto: visto,
    );

    test('alle 10 del giorno dopo; porta al racconto', () {
      final [n] = notificheDa([fatto()], adesso: adesso);
      expect(n.quando, DateTime(2026, 10, 17, 10));
      expect(n.titolo, 'Porto è finito: ecco il racconto');
      expect(n.testo, '3 giorni da rivedere, e da condividere.');
      expect(n.dovePorta.tipo, TipoNotifica.raccontoPronto);
    });

    test('anche se il viaggio è già chiuso, ma solo quel giorno', () {
      Iterable<Notifica> racconti(DateTime quando) => notificheDa([
        fatto(stato: StatoViaggio.chiuso),
      ], adesso: quando).where((n) => n.tipo == TipoNotifica.raccontoPronto);
      expect(racconti(DateTime(2026, 10, 17, 8)), hasLength(1));
      expect(racconti(DateTime(2026, 10, 18, 8)), isEmpty);
    });

    test('già visto, aggiunto a mano o spenta: niente', () {
      expect(notificheDa([fatto(visto: true)], adesso: adesso), isEmpty);
      expect(notificheDa([fatto(importato: true)], adesso: adesso), isEmpty);
      expect(
        notificheDa(
          [fatto()],
          adesso: adesso,
          spente: {TipoNotifica.raccontoPronto},
        ),
        isEmpty,
      );
    });
  });

  group('un anno fa', () {
    ViaggioPerLeNotifiche lisbona({bool importato = false}) =>
        ViaggioPerLeNotifiche(
          id: 'lisbona',
          stato: StatoViaggio.chiuso,
          citta: 'Lisbona',
          inizio: DateTime.utc(2025, 10, 6),
          fine: DateTime.utc(2025, 10, 17),
          importato: importato,
          traguardi: 3,
        );

    test('alle 10, un anno dopo l\'ultimo giorno; porta al riepilogo', () {
      final [n] = notificheDa([lisbona()], adesso: adesso);
      expect(n.quando, DateTime(2026, 10, 17, 10));
      expect(n.titolo, 'Un anno fa eri a Lisbona');
      expect(n.testo, '12 giorni, 3 traguardi.');
      expect(n.dovePorta.tipo, TipoNotifica.unAnnoFa);
    });

    test('arriva ancora per una settimana, se il telefono non ha potuto '
        'programmarla prima; poi più', () {
      final [n] = notificheDa([lisbona()], adesso: DateTime(2026, 10, 20, 12));
      expect(n.quando, DateTime(2026, 10, 21, 10));
      expect(
        notificheDa([lisbona()], adesso: DateTime(2026, 10, 25, 12)),
        isEmpty,
      );
    });

    test('non per un viaggio aggiunto a mano', () {
      expect(notificheDa([lisbona(importato: true)], adesso: adesso), isEmpty);
    });
  });

  group('per tutte', () {
    test('quelle spente non partono (14, regola 2)', () {
      final notifiche = notificheDa(
        [
          porto(
            giorni: [
              (id: 'g1', data: DateTime.utc(2026, 10, 22), daSegnare: 1),
            ],
          ),
        ],
        adesso: adesso,
        spente: {TipoNotifica.primaDiPartire},
      );
      expect(
        [for (final n in notifiche) n.tipo],
        [TipoNotifica.tappeDaSegnare],
      );
    });

    test('quelle già arrivate non ripartono: una volta sola', () {
      final [n] = notificheDa([porto()], adesso: adesso);
      expect(
        notificheDa([porto()], adesso: adesso, arrivate: {n.chiave}),
        isEmpty,
      );
    });

    test('mai di notte: fra le 10 e le 21', () {
      for (final t in TipoNotifica.values) {
        // Tranne l'ora di partire, che segue le tappe della persona.
        if (t == TipoNotifica.oraDiPartire) continue;
        expect(t.ora!.inHours, inInclusiveRange(10, 21));
      }
    });

    test('al massimo $massimoNotifiche, le più vicine, in ordine', () {
      final giorni = [
        for (var i = 0; i < 100; i++)
          (
            id: 'g$i',
            data: DateTime.utc(2026, 10, 17).add(Duration(days: i)),
            daSegnare: 1,
          ),
      ];
      final notifiche = notificheDa([
        porto(stato: StatoViaggio.inCorso, giorni: giorni),
      ], adesso: adesso);
      expect(notifiche, hasLength(massimoNotifiche));
      expect(notifiche.first.dovePorta.giornoId, 'g0');
      expect(notifiche.last.dovePorta.giornoId, 'g59');
    });
  });

  group('dove porta, dentro la notifica', () {
    test('va e torna', () {
      for (final d in <DovePorta>[
        (tipo: TipoNotifica.tappeDaSegnare, viaggioId: 'v', giornoId: 'g'),
        (tipo: TipoNotifica.unAnnoFa, viaggioId: 'v', giornoId: null),
      ]) {
        expect(leggiDovePorta(scriviDovePorta(d)), d);
      }
    });

    test('quello che non si riconosce non porta da nessuna parte', () {
      for (final testo in [null, '', 'altro|v', 'un_anno_fa', 'un_anno_fa|']) {
        expect(leggiDovePorta(testo), isNull, reason: testo);
      }
    });
  });
  group("l'ora di partire (CR-05, regola 15)", () {
    // Due posti a Porto a circa 800 m: Torre dos Clérigos e Ribeira.
    const torre = (lat: 41.1457, lon: -8.6146);
    const ribeira = (lat: 41.1405, lon: -8.6110);

    TappaPerLaPartenza tappa(
      String id, {
      required int dalle,
      int perOre = 1,
      bool daFare = true,
      bool saltata = false,
      Mezzo? mezzo = Mezzo.aPiedi,
      ({double lat, double lon})? posto = ribeira,
    }) => (
      id: id,
      titolo: id == 't' ? 'Torre dos Clérigos' : id,
      inizio: Duration(hours: dalle),
      fine: Duration(hours: dalle + perOre),
      daFare: daFare,
      saltata: saltata,
      mezzo: mezzo,
      posto: posto,
    );

    // Come lo legge la copia: a mezzanotte UTC.
    final giorno = DateTime.utc(2026, 10, 17);

    test('il tragitto dalla tappa prima, col mezzo scelto', () {
      final p = partenzeDelGiorno(
        giornoId: 'g',
        data: giorno,
        tappe: [
          tappa('t', dalle: 13, posto: torre),
          tappa('Ribeira', dalle: 15),
        ],
      ).single;
      expect(p.tappaId, 'Ribeira');
      expect(p.da, 'Torre dos Clérigos');
      expect(p.inizio, DateTime(2026, 10, 17, 15));
      expect(p.mezzo, Mezzo.aPiedi);
      expect(p.tragitto, Mezzo.aPiedi.stima(distanzaInMetri(torre, ribeira)));
    });

    test('senza tappa prima, mezzo o posto non si sa quando partire', () {
      List<PartenzaDaAvvisare> con(List<TappaPerLaPartenza> t) =>
          partenzeDelGiorno(giornoId: 'g', data: giorno, tappe: t);
      expect(con([tappa('Ribeira', dalle: 15)]), isEmpty);
      expect(
        con([
          tappa('t', dalle: 13, posto: torre),
          tappa('Ribeira', dalle: 15, mezzo: null),
        ]),
        isEmpty,
      );
      expect(
        con([tappa('t', dalle: 13, posto: null), tappa('Ribeira', dalle: 15)]),
        isEmpty,
      );
    });

    test('non per una tappa già segnata, né a 150 m dalla prima', () {
      expect(
        partenzeDelGiorno(
          giornoId: 'g',
          data: giorno,
          tappe: [
            tappa('t', dalle: 13, posto: torre),
            tappa('Ribeira', dalle: 15, daFare: false),
          ],
        ),
        isEmpty,
      );
      expect(
        partenzeDelGiorno(
          giornoId: 'g',
          data: giorno,
          tappe: [tappa('t', dalle: 13), tappa('Ribeira', dalle: 15)],
        ),
        isEmpty,
      );
    });

    test('una saltata non conta: si parte da quella prima', () {
      final p = partenzeDelGiorno(
        giornoId: 'g',
        data: giorno,
        tappe: [
          tappa('t', dalle: 11, posto: torre),
          tappa('Saltata', dalle: 13, saltata: true, daFare: false),
          tappa('Ribeira', dalle: 15),
        ],
      ).single;
      expect(p.da, 'Torre dos Clérigos');
    });

    ViaggioPerLeNotifiche conPartenza(DateTime inizio) => ViaggioPerLeNotifiche(
      id: 'porto',
      stato: StatoViaggio.inCorso,
      partenze: [
        (
          tappaId: 'r',
          giornoId: 'g',
          titolo: 'Ribeira',
          da: 'Torre dos Clérigos',
          inizio: inizio,
          mezzo: Mezzo.aPiedi,
          tragitto: const Duration(minutes: 15),
        ),
      ],
    );

    test('dieci minuti prima dell\'ora di partire, e porta ad Adesso', () {
      final n = notificheDa([
        conPartenza(DateTime(2026, 10, 16, 15)),
      ], adesso: adesso).single;
      expect(n.tipo, TipoNotifica.oraDiPartire);
      expect(n.quando, DateTime(2026, 10, 16, 14, 35));
      expect(n.titolo, 'Parti fra 10 min per Ribeira');
      expect(
        n.testo,
        '15 min a piedi da Torre dos Clérigos. Comincia alle 15:00.',
      );
      expect(n.dovePorta, (
        tipo: TipoNotifica.oraDiPartire,
        viaggioId: 'porto',
        giornoId: 'g',
      ));
    });

    test('a qualsiasi ora, ma mai quando è già passata', () {
      expect(
        notificheDa([
          conPartenza(DateTime(2026, 10, 17, 7)),
        ], adesso: adesso).single.quando,
        DateTime(2026, 10, 17, 6, 35),
      );
      expect(
        notificheDa([
          conPartenza(DateTime(2026, 10, 16, 12, 20)),
        ], adesso: adesso),
        isEmpty,
      );
    });

    test('si spegne da sola, e non riparte', () {
      final v = conPartenza(DateTime(2026, 10, 16, 15));
      expect(
        notificheDa([v], adesso: adesso, spente: {TipoNotifica.oraDiPartire}),
        isEmpty,
      );
      final n = notificheDa([v], adesso: adesso).single;
      expect(notificheDa([v], adesso: adesso, arrivate: {n.chiave}), isEmpty);
      // Se la tappa cambia ora, è un'altra notifica.
      expect(
        notificheDa(
          [conPartenza(DateTime(2026, 10, 16, 16))],
          adesso: adesso,
          arrivate: {n.chiave},
        ),
        hasLength(1),
      );
    });

    test('con i mezzi o in bici, nelle parole', () {
      final n = notificheDa([
        ViaggioPerLeNotifiche(
          id: 'porto',
          stato: StatoViaggio.inCorso,
          partenze: [
            (
              tappaId: 'r',
              giornoId: 'g',
              titolo: 'Serralves',
              da: 'Ribeira',
              inizio: DateTime(2026, 10, 16, 16),
              mezzo: Mezzo.mezzi,
              tragitto: const Duration(minutes: 70),
            ),
          ],
        ),
      ], adesso: adesso).single;
      expect(n.testo, '1 h 10 con i mezzi da Ribeira. Comincia alle 16:00.');
      expect(n.quando, DateTime(2026, 10, 16, 14, 40));
    });
  });
}

extension on ViaggioPerLeNotifiche {
  ViaggioPerLeNotifiche copiaConDate(DateTime inizio, DateTime fine) =>
      ViaggioPerLeNotifiche(
        id: id,
        stato: stato,
        citta: citta,
        inizio: inizio,
        fine: fine,
        mancano: mancano,
        documenti: documenti,
      );
}
