/// «Qui vicino» (CR-03, passo 1; 08, regola 9; tela, 181–184): i caffè, i
/// ristoranti e i bar intorno a chi guarda — da «Adesso» — o intorno a una
/// tappa, dal suo dettaglio. Un elenco, mai una mappa: le condizioni europee
/// di Google non lasciano nomi e orari dei posti su una mappa (ADR-014).
///
/// Vuole la rete, come ogni cosa che chiede a Google: senza, la riga che
/// porta qui è spenta e dice perché. I locali si mostrano finché la pagina è
/// aperta, e non si tengono.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../aspetto/elementi.dart';
import '../aspetto/formati.dart';
import '../aspetto/movimento.dart';
import '../aspetto/pagina.dart';
import '../aspetto/tavolozza.dart';
import '../aspetto/testi.dart';
import '../dati/database.dart';
import '../dati/errori.dart';
import '../dati/mappe.dart';
import '../dominio/mappa.dart';
import '../dominio/orari.dart';
import '../dominio/vicini.dart';
import '../misurazione/misurazione.dart';
import '../servizi.dart';
import 'dettaglio_tappa.dart' show descriviApertura;
import 'gesti_mappa.dart';
import 'luogo.dart' show AttribuzioneGoogle;
import 'tappa.dart';

/// Da dove si apre «Qui vicino», per gli eventi (07).
enum DaDoveVicini {
  adesso('adesso'),
  tappa('tappa');

  const DaDoveVicini(this.codice);

  final String codice;
}

/// La riga che porta a «Qui vicino» (tela, 181 e 184). Senza rete è spenta,
/// e lo dice.
class RigaQuiVicino extends StatelessWidget {
  const RigaQuiVicino({
    super.key,
    required this.intorno,
    required this.rete,
    required this.onTap,
  });

  /// «a te», «a Rosenborg».
  final String intorno;
  final bool rete;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => RigaScheda(
    simbolo: Icons.local_cafe_rounded,
    titolo: 'Qui vicino',
    sottotitolo: rete
        ? 'Caffè, ristoranti e bar intorno $intorno'
        : 'Senza rete: i locali li chiede a Google',
    onTap: rete ? onTap : null,
  );
}

/// L'elenco (tela, 182). [intorno] è dove cercare: la tappa, o dove si è.
class SchermataQuiVicino extends StatefulWidget {
  const SchermataQuiVicino({
    super.key,
    required this.viaggio,
    required this.giorni,
    required this.tappe,
    required this.intorno,
    required this.da,
    this.nomeIntorno,
    this.giornoId,
    this.ora,
    this.orologio = DateTime.now,
  });

  final Viaggio viaggio;
  final List<Giorno> giorni;
  final List<Tappa> tappe;
  final Coordinate intorno;
  final DaDoveVicini da;

  /// Il nome della tappa intorno a cui si cerca; `null`: intorno a te.
  final String? nomeIntorno;

  /// Dove e quando proporre la tappa nuova, se un locale la diventa.
  final String? giornoId;
  final Duration? ora;
  final DateTime Function() orologio;

  @override
  State<SchermataQuiVicino> createState() => _SchermataQuiVicinoState();
}

class _SchermataQuiVicinoState extends State<SchermataQuiVicino> {
  late final Servizi _servizi = Servizi.of(context);
  late final ConsumoMappe _prima = _servizi.mappe.consumo;
  var _categoria = CategoriaVicini.tutto;

  /// Le risposte di ogni scelta: tornandoci non si richiede.
  final _trovati = <CategoriaVicini, List<LocaleVicino>>{};
  String? _errore;
  bool _cerco = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_trovati.isEmpty && !_cerco && _errore == null) unawaited(_cerca());
  }

  @override
  void dispose() {
    unawaited(
      registraConsumo(
        _servizi.misurazione,
        _servizi.mappe,
        viaggioId: widget.viaggio.id,
        prima: _prima,
      ),
    );
    super.dispose();
  }

  Future<void> _cerca() async {
    final categoria = _categoria;
    setState(() {
      _cerco = true;
      _errore = null;
    });
    try {
      final locali = await _servizi.mappe.vicini(
        viaggioId: widget.viaggio.id,
        intorno: widget.intorno,
        categoria: categoria,
      );
      if (!mounted) return;
      setState(() => _trovati[categoria] = locali);
      unawaited(
        _servizi.misurazione.registra(Eventi.quiVicinoCercato, {
          'viaggio_id': widget.viaggio.id,
          'da': widget.da.codice,
          'categoria': categoria.codice,
          'risultati': locali.length,
        }),
      );
    } on ErroreTrolley catch (e) {
      if (mounted) setState(() => _errore = e.messaggio);
    } catch (_) {
      if (mounted) {
        setState(() => _errore = 'Google non ha risposto: riprova fra poco.');
      }
    } finally {
      if (mounted) setState(() => _cerco = false);
    }
  }

  void _scegli(CategoriaVicini c) {
    if (c == _categoria) return;
    setState(() => _categoria = c);
    if (!_trovati.containsKey(c)) unawaited(_cerca());
  }

  Future<void> _apri(LocaleVicino locale) async {
    final scelta = await apriFoglio<_Azione>(
      context,
      _FoglioLocale(
        locale: locale,
        dettaglio: _dettaglio(locale),
        apertura: _apertura(locale),
        proposta: _proposta(locale),
      ),
    );
    if (scelta == null || !mounted) return;
    unawaited(
      _servizi.misurazione.registra(Eventi.localeVicinoScelto, {
        'viaggio_id': widget.viaggio.id,
        'da': widget.da.codice,
        'azione': scelta.name,
        'tipo': locale.tipo.name,
      }),
    );
    switch (scelta) {
      case _Azione.portami:
        await portamiAlLocale(context, viaggio: widget.viaggio, locale: locale);
      case _Azione.tappa:
        final p = tappaDalLocale(locale.tipo, _oraDellaTappa);
        await apriFoglio<String>(
          context,
          SchermataTappa(
            viaggio: widget.viaggio,
            giorni: widget.giorni,
            tappe: widget.tappe,
            giornoId: widget.giornoId,
            ora: widget.ora,
            dalLocale: (
              placeId: locale.id,
              posto: locale.posto,
              nome: locale.nome,
              titolo: p.titolo,
              tipo: p.tipo,
              durata: p.durata,
            ),
          ),
        );
    }
  }

  /// L'ora a cui si propone la tappa, per il suo nome: quella data, o
  /// adesso.
  Duration get _oraDellaTappa {
    if (widget.ora case final o?) return o;
    final adesso = widget.orologio();
    return Duration(hours: adesso.hour, minutes: adesso.minute);
  }

  /// «Diventa «Pranzo» alle 13:00. Il nome lo cambi tu.» (tela, 183)
  String _proposta(LocaleVicino l) {
    final p = tappaDalLocale(l.tipo, _oraDellaTappa);
    return 'Diventa «${p.titolo}» alle ${ora(alPasso(_oraDellaTappa))}, '
        'o all\'orario che c\'è. Il nome lo cambi tu.';
  }

  double _metri(LocaleVicino l) => distanzaInMetri(widget.intorno, l.posto);

  /// «Caffè · 150 m · 2 min a piedi».
  String _dettaglio(LocaleVicino l) {
    final m = _metri(l);
    return [
      l.tipo.nome,
      distanza(m),
      '${tempoAPiedi(aPiediPer(m))} a piedi',
    ].join(' · ');
  }

  ({String titolo, bool aperto})? _apertura(LocaleVicino l) {
    final a = descriviApertura(l.scheda, adesso: widget.orologio());
    return a == null ? null : (titolo: a.titolo, aperto: a.aperto);
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final locali = _trovati[_categoria];
    final intorno = widget.nomeIntorno == null
        ? 'Intorno a te'
        : 'Intorno a ${widget.nomeIntorno}';
    return Pagina(
      corpo: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          mq.padding.top + Pagina.altezzaBarra,
          20,
          mq.padding.bottom + 32,
        ),
        children: [
          EtichettaSezione(intorno, colore: Colori.cobalto),
          const TitoloPagina('Qui vicino'),
          _Categorie(scelta: _categoria, onScelta: _scegli),
          const SizedBox(height: 14),
          if (_errore case final errore?)
            Avviso(icona: Icons.cloud_off_rounded, testo: errore, errore: true)
          else if (locali == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: IndicatoreAttivita()),
            )
          else if (locali.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Qui intorno Google non conosce niente di aperto al pubblico '
                'per questa scelta.',
                textAlign: TextAlign.center,
                style: Testi.secondario.copyWith(color: Colori.grafite),
              ),
            )
          else
            AnimatedOpacity(
              opacity: _cerco ? 0.5 : 1,
              duration: movimentoRidotto(context) ? Duration.zero : Ritmo.breve,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                decoration: BoxDecoration(
                  color: Colori.bianco,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AttribuzioneGoogle(compatta: true),
                    for (final (i, l) in locali.indexed)
                      _RigaLocale(
                        key: ValueKey('locale-${l.id}'),
                        locale: l,
                        dettaglio: _dettaglio(l),
                        apertura: _apertura(l),
                        prima: i == 0,
                        onTap: () => _apri(l),
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            widget.nomeIntorno == null
                ? 'I più vicini prima, a piedi da dove sei. Toccane uno per '
                      'andarci o per aggiungerlo al viaggio.'
                : 'I più vicini prima, a piedi dalla tappa. Toccane uno per '
                      'andarci o per aggiungerlo al viaggio.',
            textAlign: TextAlign.center,
            style: Testi.didascalia.copyWith(color: Colori.grafite),
          ),
        ],
      ),
    );
  }
}

/// Quanto ci vuole a piedi per [metri] in linea d'aria, come la guida a
/// piedi della tela: la strada è un po' più lunga.
Duration aPiediPer(double metri) =>
    Duration(seconds: (metri * 1.3 / 4500 * 3600).round());

/// «Tutto», «Caffè», «Ristoranti», «Bar» (tela, 182).
class _Categorie extends StatelessWidget {
  const _Categorie({required this.scelta, required this.onScelta});

  final CategoriaVicini scelta;
  final ValueChanged<CategoriaVicini> onScelta;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: Colori.bianco,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        for (final (i, c) in CategoriaVicini.values.indexed) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: Semantics(
              selected: c == scelta,
              child: Premibile(
                onTap: () => onScelta(c),
                scala: 0.96,
                etichetta: c.nome,
                child: AnimatedContainer(
                  duration: Ritmo.breve,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c == scelta ? Colori.inchiostro : Colori.bianco,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    c.nome,
                    maxLines: 1,
                    style: Testi.secondario.copyWith(
                      color: c == scelta ? Colori.bianco : Colori.ardesia,
                      fontWeight: c == scelta
                          ? FontWeight.w700
                          : FontWeight.w600,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

/// «Aperto · fino alle 23:30»: aperto in verde, chiuso in grigio.
class _Apertura extends StatelessWidget {
  const _Apertura(this.apertura);

  final ({String titolo, bool aperto}) apertura;

  @override
  Widget build(BuildContext context) {
    final parti = apertura.titolo.split(' · ');
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: parti.first,
            style: TextStyle(
              color: apertura.aperto ? Colori.verde : Colori.grafite,
            ),
          ),
          if (parti.length > 1)
            TextSpan(text: ' · ${parti.skip(1).join(' · ')}'),
        ],
      ),
      style: Testi.didascalia.copyWith(
        color: Colori.inchiostro,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _RigaLocale extends StatelessWidget {
  const _RigaLocale({
    super.key,
    required this.locale,
    required this.dettaglio,
    required this.apertura,
    required this.prima,
    required this.onTap,
  });

  final LocaleVicino locale;
  final String dettaglio;
  final ({String titolo, bool aperto})? apertura;
  final bool prima;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Premibile(
    onTap: onTap,
    scala: 0.98,
    etichetta: [locale.nome, dettaglio, ?apertura?.titolo].join(', '),
    child: ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: prima
              ? null
              : const Border(
                  top: BorderSide(color: Colori.foschia, width: 1.5),
                ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    locale.nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Testi.evidenza.copyWith(color: Colori.inchiostro),
                  ),
                  Text(
                    dettaglio,
                    style: Testi.didascalia.copyWith(color: Colori.grafite),
                  ),
                  if (apertura case final a?) ...[
                    const SizedBox(height: 2),
                    _Apertura(a),
                  ],
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: Colori.grafite,
            ),
          ],
        ),
      ),
    ),
  );
}

enum _Azione { portami, tappa }

/// Un locale toccato (tela, 183): andarci, o farne una tappa.
class _FoglioLocale extends StatelessWidget {
  const _FoglioLocale({
    required this.locale,
    required this.dettaglio,
    required this.apertura,
    required this.proposta,
  });

  final LocaleVicino locale;
  final String dettaglio;
  final ({String titolo, bool aperto})? apertura;
  final String proposta;

  @override
  Widget build(BuildContext context) => Foglio(
    titolo: locale.nome,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              dettaglio,
              style: Testi.secondario.copyWith(color: Colori.grafite),
            ),
            if (apertura case final a?) ...[
              const SizedBox(height: 4),
              _Apertura(a),
            ],
            const SizedBox(height: 18),
            PulsanteGrande(
              etichetta: 'Portami lì',
              onPressed: () => Navigator.of(context).pop(_Azione.portami),
            ),
            const SizedBox(height: 10),
            PulsanteGrande(
              etichetta: 'Aggiungilo come tappa',
              secondario: true,
              onPressed: () => Navigator.of(context).pop(_Azione.tappa),
            ),
            const SizedBox(height: 12),
            Text(
              proposta,
              textAlign: TextAlign.center,
              style: Testi.didascalia.copyWith(color: Colori.grafite),
            ),
            const AttribuzioneGoogle(),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 12),
          ],
        ),
      ),
    ],
  );
}
