/// «Raccontamelo» (CR-01; 09, regola 18; tela, 187–191): la scheda di un
/// luogo — la storia, tre curiosità, cosa guardare —, scritta da un modello
/// dalla voce di Wikipedia, con «Ascolta» e «Segnala un errore».
///
/// La prima volta per un luogo la scheda si scrive e resta per tutti; aperta
/// una volta, resta anche sul telefono e si rilegge senza rete.
library;

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../aspetto/elementi.dart';
import '../aspetto/pagina.dart';
import '../aspetto/piattaforma.dart';
import '../aspetto/tavolozza.dart';
import '../aspetto/testi.dart';
import '../dati/errori.dart';
import '../dati/racconti.dart';
import '../misurazione/misurazione.dart';
import '../servizi.dart';

/// Da dove si apre un racconto: per l'evento.
enum DaDoveRacconto {
  adesso('adesso'),
  tappa('tappa');

  const DaDoveRacconto(this.codice);

  final String codice;
}

/// La riga che apre un racconto (tela, 187 e 191): il libro giallo. Senza
/// rete si apre lo stesso: se la scheda è già sul telefono si legge, se no
/// lo dice la pagina.
class RigaRaccontamelo extends StatelessWidget {
  const RigaRaccontamelo({
    super.key,
    required this.titolo,
    required this.sottotitolo,
    required this.onTap,
  });

  final String titolo;
  final String sottotitolo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => RigaScheda(
    simbolo: Icons.menu_book_rounded,
    fondoSimbolo: Colori.sole,
    titolo: titolo,
    sottotitolo: sottotitolo,
    onTap: onTap,
  );
}

/// «Sei vicino al Palácio da Bolsa»: l'articolo non si sa, si dice «a».
String seiVicinoA(String titolo) => 'Sei vicino a $titolo';

/// La scheda (tela, 188), mentre si scrive (189).
class SchermataRacconto extends StatefulWidget {
  const SchermataRacconto({
    super.key,
    required this.viaggioId,
    required this.luogo,
    required this.da,
    this.metri,
  });

  final String viaggioId;
  final LuogoDaRaccontare luogo;
  final DaDoveRacconto da;

  /// Quanto si è lontani, da «Adesso».
  final double? metri;

  @override
  State<SchermataRacconto> createState() => _SchermataRaccontoState();
}

class _SchermataRaccontoState extends State<SchermataRacconto> {
  late Servizi _servizi;
  bool _avviato = false;

  Racconto? _racconto;
  bool _siScrive = false;
  String? _errore;
  bool _ascolta = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_avviato) return;
    _avviato = true;
    _servizi = Servizi.of(context);
    unawaited(_carica());
  }

  @override
  void dispose() {
    if (_ascolta) unawaited(_servizi.voce.ferma());
    super.dispose();
  }

  Future<void> _carica() async {
    final chiave = widget.luogo.chiave;
    final sulTelefono = RaccontiSulTelefono(_servizi.db);
    final letto = await sulTelefono.letto(chiave);
    if (!mounted) return;
    if (letto != null) {
      setState(() => _racconto = letto);
      await _misura('sul_telefono');
      return;
    }
    if (!_servizi.rete.disponibile) {
      setState(
        () => _errore =
            'Senza rete la scheda non si scrive: la prima volta ci vuole. '
            'Dopo resta sul telefono.',
      );
      await _misura('senza_rete');
      return;
    }
    setState(() => _siScrive = true);
    try {
      final (:racconto, :nuova) = await _servizi.racconti.scheda(chiave);
      await sulTelefono.ricorda(racconto);
      if (!mounted) return;
      setState(() => _racconto = racconto);
      await _misura(nuova ? 'scritto' : 'gia_scritto');
    } on ErroreTrolley catch (e) {
      if (!mounted) return;
      setState(() => _errore = e.messaggio);
      await _misura(
        e.codice == codiceTettoRacconti
            ? 'tetto'
            : e.serveLaRete
            ? 'senza_rete'
            : 'non_riuscito',
      );
    } finally {
      if (mounted) setState(() => _siScrive = false);
    }
  }

  Future<void> _misura(String esito) async {
    await _servizi.misurazione.registra(Eventi.raccontoAperto, {
      'viaggio_id': widget.viaggioId,
      'da': widget.da.codice,
      'esito': esito,
    });
    unawaited(_servizi.misurazione.invia());
  }

  Future<void> _ascoltaOFerma(Racconto r) async {
    final voce = _servizi.voce;
    if (_ascolta) {
      setState(() => _ascolta = false);
      await voce.ferma();
      return;
    }
    setState(() => _ascolta = true);
    unawaited(
      _servizi.misurazione.registra(Eventi.raccontoAscoltato, {
        'viaggio_id': widget.viaggioId,
      }),
    );
    await voce.leggi(r.daLeggere);
    if (mounted) setState(() => _ascolta = false);
  }

  Future<void> _segnala(Racconto r) async {
    final motivo = await apriFoglio<MotivoSegnalazione>(
      context,
      const _FoglioSegnala(),
    );
    if (motivo == null || !mounted) return;
    try {
      await _servizi.racconti.segnala(r.chiave, motivo);
      await _servizi.misurazione.registra(Eventi.raccontoSegnalato, {
        'viaggio_id': widget.viaggioId,
        'motivo': motivo.codice,
      });
      unawaited(_servizi.misurazione.invia());
      if (mounted) mostraMessaggio(context, 'Grazie: la guardiamo noi.');
    } on ErroreTrolley catch (e) {
      if (mounted) mostraMessaggio(context, e.messaggio, errore: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final r = _racconto;
    final sopra = [
      'Raccontamelo',
      if (widget.metri case final m?) 'a ${_distanza(m)} da te',
    ].join(' · ');
    return Pagina(
      corpo: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          mq.padding.top + Pagina.altezzaBarra,
          20,
          mq.padding.bottom + 32,
        ),
        children: [
          EtichettaSezione(sopra.toUpperCase(), colore: Colori.cobalto),
          TitoloPagina(r?.titolo ?? widget.luogo.titolo),
          const SizedBox(height: 14),
          if (r != null) ...[
            PulsanteGrande(
              etichetta: _ascolta ? 'Ferma la lettura' : 'Ascolta',
              colore: _ascolta ? Colori.cobalto : null,
              icona: _ascolta
                  ? icona(
                      ios: CupertinoIcons.pause_fill,
                      android: Icons.pause_rounded,
                    )
                  : icona(
                      ios: CupertinoIcons.speaker_2,
                      android: Icons.volume_up_rounded,
                    ),
              onPressed: () => _ascoltaOFerma(r),
            ),
            _Scheda(
              etichetta: 'La storia',
              child: Text(r.storia, style: _testo),
            ),
            if (r.curiosita.isNotEmpty)
              _Scheda(
                etichetta: r.curiosita.length == 3
                    ? 'Tre curiosità'
                    : 'Curiosità',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, c) in r.curiosita.indexed)
                      _Curiosita(numero: i + 1, testo: c),
                  ],
                ),
              ),
            if (r.guardare case final g?)
              _Scheda(
                etichetta: 'Cosa guardare',
                child: Text(g, style: _testo),
              ),
            _Piede(
              racconto: r,
              onFonte: () => _servizi.pagine.apriIndirizzo(Uri.parse(r.fonte)),
              onSegnala: () => _segnala(r),
            ),
          ] else if (_errore case final errore?)
            Avviso(icona: Icons.menu_book_rounded, testo: errore, errore: true)
          else if (_siScrive)
            const _SiScrive()
          else
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: IndicatoreAttivita()),
            ),
        ],
      ),
    );
  }
}

String _distanza(double metri) =>
    metri < 1000 ? '${(metri / 10).round() * 10} m' : '1 km';

final _testo = Testi.corpo.copyWith(color: Colori.inchiostro, height: 1.5);

class _Scheda extends StatelessWidget {
  const _Scheda({required this.etichetta, required this.child});

  final String etichetta;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colori.bianco,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          etichetta.toUpperCase(),
          style: Testi.sezione.copyWith(color: Colori.grafite),
        ),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}

class _Curiosita extends StatelessWidget {
  const _Curiosita({required this.numero, required this.testo});

  final int numero;
  final String testo;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Colori.sole,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$numero',
            style: Testi.titoli(12, spaziatura: 0, altezza: 1),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(testo, style: _testo)),
      ],
    ),
  );
}

/// Chi l'ha scritta e da dove, la licenza, e «Segnala un errore».
class _Piede extends StatelessWidget {
  const _Piede({
    required this.racconto,
    required this.onFonte,
    required this.onSegnala,
  });

  final Racconto racconto;
  final VoidCallback onFonte;
  final VoidCallback onSegnala;

  @override
  Widget build(BuildContext context) {
    final piccolo = Testi.didascalia.copyWith(
      color: Colori.grafite,
      height: 1.45,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 0),
      child: Column(
        children: [
          Text(
            'Scritta da un modello dalla voce di Wikipedia «${racconto.titolo}» '
            '(CC BY-SA): può sbagliare.',
            textAlign: TextAlign.center,
            style: piccolo,
          ),
          const SizedBox(height: 4),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 4,
            children: [
              _Collegamento(etichetta: 'Leggi la voce', onTap: onFonte),
              Text('·', style: piccolo),
              _Collegamento(etichetta: 'Segnala un errore', onTap: onSegnala),
            ],
          ),
        ],
      ),
    );
  }
}

class _Collegamento extends StatelessWidget {
  const _Collegamento({required this.etichetta, required this.onTap});

  final String etichetta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
        child: Text(
          etichetta,
          style: Testi.didascalia.copyWith(
            color: Colori.cobaltoScuro,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ),
  );
}

/// La prima volta: la scheda si sta scrivendo (tela, 189).
class _SiScrive extends StatelessWidget {
  const _SiScrive();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colori.bianco,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const SizedBox.square(dimension: 20, child: IndicatoreAttivita()),
            const SizedBox(width: 10),
            Text('Sto scrivendo la scheda', style: Testi.evidenza),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Dalla voce di Wikipedia: ci vogliono pochi secondi. La prima volta '
          'la scrive per tutti; dopo si apre subito, anche senza rete.',
          style: Testi.didascalia.copyWith(color: Colori.grafite),
        ),
        for (final larghezza in const [1.0, 0.92, 0.7])
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: larghezza,
            child: Container(
              margin: const EdgeInsets.only(top: 10),
              height: 12,
              decoration: BoxDecoration(
                color: Colori.nebbia,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
      ],
    ),
  );
}

/// «Cosa non va?» (tela, 190).
class _FoglioSegnala extends StatefulWidget {
  const _FoglioSegnala();

  @override
  State<_FoglioSegnala> createState() => _FoglioSegnalaState();
}

class _FoglioSegnalaState extends State<_FoglioSegnala> {
  MotivoSegnalazione _motivo = MotivoSegnalazione.fattoSbagliato;

  @override
  Widget build(BuildContext context) => Foglio(
    titolo: 'Cosa non va?',
    inBasso: AzioniFoglio(
      azione: PulsanteGrande(
        etichetta: 'Segnala',
        onPressed: () => Navigator.of(context).pop(_motivo),
      ),
    ),
    children: [
      for (final m in MotivoSegnalazione.values) ...[
        Gettone(
          etichetta: m.nome,
          scelto: m == _motivo,
          onTap: () => setState(() => _motivo = m),
        ),
        const SizedBox(height: 8),
      ],
      Text(
        'La guardiamo noi, e se serve la facciamo riscrivere. Non mandiamo il '
        'tuo nome a nessuno.',
        style: Testi.didascalia.copyWith(color: Colori.grafite),
      ),
    ],
  );
}
