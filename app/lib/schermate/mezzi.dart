/// Con i mezzi pubblici (CR-07, passo 3; 04, regola 37): i pezzi che la
/// guida usa quando il mezzo è «Con i mezzi» (tela, 164). La schermata è la
/// stessa della guida (`navigazione.dart`): la mappa live, l'intestazione
/// scura con il passo di adesso, la scheda in basso. Qui ci sono le parole
/// di un passo e il segno di una fermata.
///
/// I passi vengono dalle Routes API di Google, mostrati sopra la mappa:
/// scelta dell'utente del 28 novembre 2026, contro la lettura delle
/// condizioni europee di Google («No Use With any Map» per i passi delle
/// Routes API). È la domanda 33 per l'avvocato, da decidere prima di
/// pubblicare l'app (ADR-015).
library;

import 'package:flutter/material.dart';

import '../aspetto/elementi.dart';
import '../aspetto/formati.dart';
import '../aspetto/pagina.dart';
import '../aspetto/segni_mappa.dart';
import '../aspetto/testi.dart';
import '../aspetto/tavolozza.dart';
import '../dominio/mappa.dart';
import '../dominio/mezzi_pubblici.dart';

/// Da dove si è partiti coi mezzi, per `percorso_coi_mezzi` (07).
enum DaDoveMezzi { portami, guida }

/// «In metro», «In bus»: dal primo mezzo.
String titoloDelPercorso(PercorsoMezzi p) => switch (p.veicolo) {
  Veicolo.metro => 'In metro',
  Veicolo.bus => 'In bus',
  Veicolo.tram => 'In tram',
  Veicolo.treno => 'In treno',
  Veicolo.traghetto => 'In traghetto',
  Veicolo.altro || null => 'Con i mezzi',
};

String nomeVeicolo(Veicolo v) => switch (v) {
  Veicolo.metro => 'Metro',
  Veicolo.bus => 'Bus',
  Veicolo.tram => 'Tram',
  Veicolo.treno => 'Treno',
  Veicolo.traghetto => 'Traghetto',
  Veicolo.altro => 'Linea',
};

IconData iconaVeicolo(Veicolo v) => switch (v) {
  Veicolo.metro => Icons.subway_rounded,
  Veicolo.bus => Icons.directions_bus_rounded,
  Veicolo.tram => Icons.tram_rounded,
  Veicolo.treno => Icons.train_rounded,
  Veicolo.traghetto => Icons.directions_boat_rounded,
  Veicolo.altro => Icons.directions_transit_rounded,
};

String cambi(int n) => switch (n) {
  0 => 'senza cambi',
  1 => 'un cambio',
  _ => '$n cambi',
};

String fermate(int n) => n == 1 ? '1 fermata' : '$n fermate';

/// Il passo di adesso come lo dice l'intestazione della guida: l'icona, la
/// parte grande, il resto. A piedi: quanto, e fino a dove. Su una linea:
/// la linea, la direzione, le fermate, dove scendere, e fra quanto parte se
/// non è ancora partita.
({IconData icona, String grande, String sotto}) indicazioneDelPasso(
  PassoMezzi passo, {
  required DateTime adesso,
  required String tappa,
}) => switch (passo) {
  APiediFino() => (
    icona: Icons.directions_walk_rounded,
    grande: tempoAPiedi(passo.durata),
    sotto: 'A piedi fino a ${passo.verso ?? tappa} · ${distanza(passo.metri)}',
  ),
  SullaLinea() => (
    icona: iconaVeicolo(passo.veicolo),
    grande: switch (passo.partenza) {
      final t? when t.isAfter(adesso) =>
        '${passo.linea} fra ${durataBreve(_almenoUnMinuto(t.difference(adesso)))}'
            .trim(),
      _ => '${nomeVeicolo(passo.veicolo)} ${passo.linea}'.trim(),
    },
    sotto: [
      if (passo.direzione != null) 'Direzione ${passo.direzione}',
      if (passo.sali != null) 'da ${passo.sali}',
      if (passo.fermate != null) fermate(passo.fermate!),
      if (passo.scendi != null) 'scendi a ${passo.scendi}',
    ].join(' · '),
  ),
};

Duration _almenoUnMinuto(Duration d) =>
    d < const Duration(minutes: 1) ? const Duration(minutes: 1) : d;

/// Dove si cambia mezzo, sulla mappa (tela, 164): una pillola con il mezzo
/// che si prende da lì. Si sale su una linea: blu; si cambia linea: gialla;
/// si scende e si va a piedi: bianca.
class SegnoCambio extends StatelessWidget {
  const SegnoCambio({super.key, required this.cambio});

  final CambioDiMezzo cambio;

  static const lato = 76.0;

  /// Cosa cambia il disegno, per l'immagine sulla mappa.
  static String aspetto(CambioDiMezzo c) => switch (c.passo) {
    SullaLinea(:final veicolo, :final linea) =>
      'cambio|${veicolo.name}|$linea|${c.cambio}',
    APiediFino() => 'cambio|piedi',
  };

  @override
  Widget build(BuildContext context) {
    final p = cambio.passo;
    final (Color fondo, Color testo, Color bordo) = switch (p) {
      SullaLinea() when cambio.cambio => (
        Colori.sole,
        Colori.inchiostro,
        Colori.bianco,
      ),
      SullaLinea() => (Colori.cobalto, Colori.bianco, Colori.bianco),
      APiediFino() => (Colori.bianco, Colori.cobalto, Colori.cobalto),
    };
    final nome = p is SullaLinea ? p.linea : '';
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          height: 30,
          constraints: const BoxConstraints(minWidth: 30, maxWidth: lato),
          padding: EdgeInsets.only(left: 6, right: nome.isEmpty ? 6 : 9),
          decoration: BoxDecoration(
            color: fondo,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: bordo, width: 2.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                switch (p) {
                  SullaLinea(:final veicolo) => iconaVeicolo(veicolo),
                  APiediFino() => Icons.directions_walk_rounded,
                },
                size: 16,
                color: testo,
              ),
              if (nome.isNotEmpty) ...[
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: Testi.corpo.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      height: 1,
                      color: testo,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// «Tutti i passi» (tela, 176): il percorso intero in un foglio sopra la
/// guida, con l'ora di ogni passo, quello di adesso segnato, i cambi in
/// giallo.
class FoglioDeiPassi extends StatelessWidget {
  const FoglioDeiPassi({
    super.key,
    required this.percorso,
    required this.adesso,
    required this.passo,
    required this.numero,
    required this.tappa,
    required this.attribuzione,
  });

  final PercorsoMezzi percorso;
  final DateTime adesso;

  /// Il passo di adesso.
  final int passo;
  final int numero;
  final String tappa;
  final String attribuzione;

  @override
  Widget build(BuildContext context) {
    final p = percorso;
    final orari = p.orariDeiPassi(adesso);
    final arrivo = p.arrivo(adesso);
    var unaLinea = false;
    final righe = <Widget>[];
    for (final (i, passo) in p.passi.indexed) {
      final cambio = passo is SullaLinea && unaLinea;
      if (cambio) righe.add(_RigaCambio(passi: p.passi, linea: i));
      if (passo is SullaLinea) unaLinea = true;
      righe.add(
        _RigaPasso(
          ora: _ora(orari[i]),
          passo: passo,
          cambio: cambio,
          adesso: i == this.passo,
          tappa: tappa,
        ),
      );
    }
    righe.add(
      _RigaPasso.arrivo(ora: _ora(arrivo), numero: numero, tappa: tappa),
    );
    return Foglio(
      titolo: 'Fino a $tappa',
      inBasso: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            attribuzione,
            style: Testi.didascalia.copyWith(color: Colori.grafite),
          ),
          const SizedBox(height: 12),
          PulsanteGrande(
            etichetta: 'Chiudi',
            secondario: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      children: [
        Text(
          [
            durataBreve(arrivo.difference(adesso)),
            cambi(p.cambi),
            'arrivi alle ${_ora(arrivo)}',
          ].join(' · '),
          style: Testi.corpo.copyWith(color: Colori.ardesia),
        ),
        const SizedBox(height: 16),
        ...righe,
      ],
    );
  }

  static String _ora(DateTime d) =>
      ora(Duration(hours: d.hour, minutes: d.minute));
}

/// Un passo nel foglio: l'ora, il segno con il filo fino al passo dopo, cosa
/// si fa.
class _RigaPasso extends StatelessWidget {
  const _RigaPasso({
    required this.ora,
    required PassoMezzi this.passo,
    required this.cambio,
    required this.adesso,
    required this.tappa,
  }) : numero = null;

  const _RigaPasso.arrivo({
    required this.ora,
    required int this.numero,
    required this.tappa,
  }) : passo = null,
       cambio = false,
       adesso = false;

  final String ora;
  final PassoMezzi? passo;
  final bool cambio;
  final bool adesso;
  final int? numero;
  final String tappa;

  @override
  Widget build(BuildContext context) {
    final p = passo;
    final (String titolo, String sotto) = switch (p) {
      null => (tappa, 'Arrivi'),
      APiediFino() => (
        'A piedi',
        [
          'Fino a ${p.verso ?? tappa}',
          tempoAPiedi(p.durata),
          distanza(p.metri),
        ].join(' · '),
      ),
      SullaLinea() => (
        '${nomeVeicolo(p.veicolo)} ${p.linea}'.trim(),
        [
          if (p.direzione != null) 'Direzione ${p.direzione}',
          if (p.sali != null) 'da ${p.sali}',
          if (p.fermate != null) fermate(p.fermate!),
          if (p.scendi != null) 'scendi a ${p.scendi}',
        ].join(' · '),
      ),
    };
    final Widget segno = switch (p) {
      null => NumeroTappa(numero: numero!, segno: SegnoTappa.prossima),
      APiediFino() => _Tondo(
        icona: Icons.directions_walk_rounded,
        fondo: Colori.bianco,
        colore: Colori.cobalto,
        bordo: Colori.cenere,
      ),
      SullaLinea() => _Tondo(
        icona: iconaVeicolo(p.veicolo),
        fondo: cambio ? Colori.sole : Colori.cobalto,
        colore: cambio ? Colori.inchiostro : Colori.bianco,
      ),
    };
    final filo = switch (p) {
      null => null,
      APiediFino() => const _Filo(puntini: true, colore: Colori.piombo),
      SullaLinea() => _Filo(colore: cambio ? Colori.sole : Colori.cobalto),
    };
    return Semantics(
      container: true,
      label: [ora, titolo, sotto, if (adesso) 'adesso'].join(', '),
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 46,
              child: Padding(
                padding: const EdgeInsets.only(top: 7),
                child: Text(
                  ora,
                  textAlign: TextAlign.right,
                  style: Testi.secondario.copyWith(
                    color: Colori.inchiostro,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 36,
              child: Column(
                children: [
                  SizedBox.square(dimension: 36, child: Center(child: segno)),
                  if (filo != null) Expanded(child: filo),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 5, bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Text(
                          titolo,
                          style: Testi.evidenza.copyWith(
                            color: Colori.inchiostro,
                          ),
                        ),
                        if (adesso)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colori.cobaltoChiaro,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Adesso',
                              style: Testi.didascalia.copyWith(
                                color: Colori.cobaltoScuro,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (sotto.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        sotto,
                        style: Testi.secondario.copyWith(
                          color: Colori.grafite,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fra due linee (tela, 176): dove si cambia, da cosa a cosa, quanto si
/// aspetta.
class _RigaCambio extends StatelessWidget {
  const _RigaCambio({required this.passi, required this.linea});

  final List<PassoMezzi> passi;

  /// Il passo della linea su cui si cambia.
  final int linea;

  @override
  Widget build(BuildContext context) {
    final dopo = passi[linea] as SullaLinea;
    final prima = passi.sublist(0, linea).whereType<SullaLinea>().lastOrNull;
    final dove = prima?.scendi ?? dopo.sali;
    final attesa = attesaAlCambio(passi, linea);
    final da = prima == null
        ? null
        : prima.veicolo == dopo.veicolo
        ? 'dalla ${prima.linea} alla ${dopo.linea}'
        : 'da${_articolo(prima.veicolo)} a${_articolo(dopo.veicolo)} '
              '${dopo.linea}';
    final testo = [
      ?da,
      if (attesa != null && attesa > Duration.zero) durataBreve(attesa),
    ].join(', ');
    return Padding(
      padding: const EdgeInsets.only(left: 58, bottom: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colori.crema,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.swap_horiz_rounded,
              size: 20,
              color: Colori.senape,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: dove == null ? 'Cambi' : 'Cambi a $dove',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (testo.isNotEmpty) TextSpan(text: ' · $testo'),
                  ],
                ),
                style: Testi.secondario.copyWith(
                  color: Colori.senape,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// «lla metro», «l bus»: per «dalla metro», «dal bus», «alla metro».
  static String _articolo(Veicolo v) => switch (v) {
    Veicolo.metro => 'lla metro',
    Veicolo.bus => 'l bus',
    Veicolo.tram => 'l tram',
    Veicolo.treno => 'l treno',
    Veicolo.traghetto => 'l traghetto',
    Veicolo.altro => 'lla linea',
  };
}

class _Tondo extends StatelessWidget {
  const _Tondo({
    required this.icona,
    required this.fondo,
    required this.colore,
    this.bordo,
  });

  final IconData icona;
  final Color fondo;
  final Color colore;
  final Color? bordo;

  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    decoration: BoxDecoration(
      color: fondo,
      shape: BoxShape.circle,
      border: bordo == null ? null : Border.all(color: bordo!, width: 2),
    ),
    child: Icon(icona, size: 18, color: colore),
  );
}

/// Il filo fra un passo e il dopo: a puntini a piedi, pieno su una linea.
class _Filo extends StatelessWidget {
  const _Filo({required this.colore, this.puntini = false});

  final Color colore;
  final bool puntini;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: CustomPaint(
      size: const Size(5, 0),
      painter: _DipingiFilo(colore: colore, puntini: puntini),
    ),
  );
}

class _DipingiFilo extends CustomPainter {
  const _DipingiFilo({required this.colore, required this.puntini});

  final Color colore;
  final bool puntini;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final pennello = Paint()..color = colore;
    if (puntini) {
      for (var y = 1.5; y < size.height; y += 8) {
        canvas.drawCircle(Offset(x, y), 1.5, pennello);
      }
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 2.5, 0, 5, size.height),
          const Radius.circular(3),
        ),
        pennello,
      );
    }
  }

  @override
  bool shouldRepaint(_DipingiFilo vecchio) =>
      vecchio.colore != colore || vecchio.puntini != puntini;
}
