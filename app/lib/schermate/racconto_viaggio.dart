import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:share_plus/share_plus.dart';

import '../aspetto/elementi.dart';
import '../aspetto/formati.dart';
import '../aspetto/mezzi.dart';
import '../aspetto/movimento.dart';
import '../aspetto/pagina.dart';
import '../aspetto/piattaforma.dart';
import '../aspetto/tavolozza.dart';
import '../aspetto/testi.dart';
import '../aspetto/timbro.dart';
import '../dati/archivio.dart';
import '../dati/database.dart';
import '../dati/foto.dart';
import '../dati/lettura.dart';
import '../dominio/calendario.dart';
import '../dominio/chiusura.dart';
import '../dominio/racconto_viaggio.dart';
import '../dominio/stato_viaggio.dart';
import '../dominio/tappe.dart';
import '../dominio/traguardi.dart';
import '../dominio/valute.dart';
import '../misurazione/misurazione.dart';
import '../servizi.dart';
import 'riepilogo.dart';
import 'spese.dart';
import 'traguardi.dart';

/// Da dove si apre il racconto (evento `racconto_viaggio_aperto`).
enum DaDoveRacconto { chiusura, passaporto, notifica, riepilogo }

/// Apre il racconto di un viaggio chiuso (CR-08; 10, regola 10): alla
/// chiusura si apre da solo, al posto del riepilogo, che viene dopo.
Future<void> apriRaccontoViaggio(
  BuildContext context,
  String viaggioId, {
  required DaDoveRacconto da,
}) async {
  await Servizi.of(context).archivio.segnaRiepilogoVisto(viaggioId);
  if (!context.mounted) return;
  await apriAPienoSchermo<void>(
    context,
    SchermataRaccontoViaggio(viaggioId: viaggioId, da: da),
  );
}

/// Quello che il racconto mostra, letto una volta dalla copia.
class DatiRacconto {
  const DatiRacconto({
    required this.viaggio,
    required this.giorni,
    required this.tappe,
    required this.persone,
    required this.verificato,
    required this.presi,
    required this.novita,
  });

  final Viaggio viaggio;
  final int giorni;
  final List<TappaRaccontata> tappe;
  final int persone;
  final bool verificato;
  final List<Traguardo> presi;
  final Novita novita;

  NumeriDelViaggio get numeri => numeriDelViaggio(tappe);

  List<SchermataRacconto> get schermate =>
      schermateDelRacconto(verificato: verificato, traguardi: presi.length);

  String get dove {
    final d = viaggio.destinazione;
    return d == null
        ? titoloViaggio(viaggio)
        : [d.nome, if (d.citta != null) ?d.nomePaese].join(', ');
  }

  /// Il paese o la città nuovi, per la cartolina: «Portogallo».
  String? get nuovo {
    final d = viaggio.destinazione;
    if (novita.paeseNuovo) return d?.nomePaese;
    if (novita.cittaNuova) return d?.citta;
    return null;
  }
}

Future<DatiRacconto?> leggiRacconto(Archivio archivio, String viaggioId) async {
  final viaggio = await archivio.leggiViaggio(viaggioId);
  if (viaggio == null) return null;
  final giorni = await archivio.leggiGiorni(viaggioId);
  final tappe = await archivio.leggiTappe(viaggioId);
  final raccontate = <TappaRaccontata>[
    for (final g in giorni)
      for (final c in tappeDelGiorno(g, tappe))
        (
          id: c.tappa.id,
          titolo: c.tappa.titolo,
          giorno: g.finestra.data,
          inizio: c.inizio,
          fine: c.fine,
          fatta: c.tappa.statoTappa == StatoTappa.completata,
          saltata: c.tappa.statoTappa == StatoTappa.saltata,
          mezzo: c.tappa.mezzoTappa,
          posto: c.tappa.posto,
        ),
  ];
  final presenti = await archivio.leggiPresenti(viaggioId);
  final mia = await archivio.miaPartecipazione(viaggioId);
  final presi = {
    for (final t in await archivio.leggiTraguardi())
      if (t.viaggioId == viaggioId) ?Traguardo.leggi(t.tipo),
  };
  final oggi = DateTime.now();
  MetaChiusa? meta(Viaggio v) {
    final inizio = v.inizioRicordo;
    if (inizio == null) return null;
    return (
      id: v.id,
      inizio: inizio,
      paese: v.destinazionePaese,
      citta: v.destinazioneCitta,
    );
  }

  final questo = meta(viaggio);
  final chiusi = [
    for (final (_, v) in await archivio.mieiViaggi())
      if (v.statoA(oggi) == StatoViaggio.chiuso && v.eliminatoIl == null)
        ?meta(v),
  ];
  return DatiRacconto(
    viaggio: viaggio,
    giorni: giorni.length,
    tappe: raccontate,
    persone: presenti.length,
    verificato: mia?.verificato ?? false,
    presi: [
      for (final t in Traguardo.values)
        if (presi.contains(t)) t,
    ],
    novita: questo == null
        ? const Novita(paeseNuovo: false, cittaNuova: false, volte: 1)
        : novitaDelViaggio(questo, chiusi),
  );
}

/// Le foto del racconto: le scelte, o quelle proposte; vuoto senza permesso
/// o senza foto vicino alle tappe, e allora i momenti vengono dal programma.
class MomentiDelRacconto {
  const MomentiDelRacconto({required this.permesso, required this.foto});

  final PermessoFoto permesso;
  final List<String> foto;

  bool get conPermesso =>
      permesso == PermessoFoto.tutte || permesso == PermessoFoto.alcune;
}

Future<MomentiDelRacconto> leggiMomenti(
  Servizi servizi,
  DatiRacconto dati,
) async {
  final permesso = await servizi.foto.permesso();
  final conPermesso =
      permesso == PermessoFoto.tutte || permesso == PermessoFoto.alcune;
  final (inizio, fine) = (dati.viaggio.inizio, dati.viaggio.fine);
  if (!conPermesso || inizio == null || fine == null) {
    return MomentiDelRacconto(permesso: permesso, foto: const []);
  }
  final scelte = await servizi.archivio.momentiScelti(dati.viaggio.id);
  if (scelte != null) {
    return MomentiDelRacconto(permesso: permesso, foto: scelte);
  }
  final foto = await servizi.foto.scattateFra(inizio, fine);
  return MomentiDelRacconto(
    permesso: permesso,
    foto: fotoDaProporre(foto, dati.tappe, inizio: inizio, fine: fine),
  );
}

/// Il viaggio raccontato (tela, 194–200): schermate che scorrono come le
/// storie. Un tocco a destra va avanti, a sinistra torna indietro, tenendo
/// premuto si ferma; la X chiude. Si legge dalla copia, anche senza rete;
/// le foto dal telefono.
class SchermataRaccontoViaggio extends StatefulWidget {
  const SchermataRaccontoViaggio({
    super.key,
    required this.viaggioId,
    required this.da,
    this.durata = durataSchermata,
  });

  final String viaggioId;
  final DaDoveRacconto da;

  /// Quanto resta ogni schermata se non la si tocca; `null`: va avanti solo
  /// toccando (le prove).
  final Duration? durata;

  @override
  State<SchermataRaccontoViaggio> createState() =>
      _SchermataRaccontoViaggioState();
}

class _SchermataRaccontoViaggioState extends State<SchermataRaccontoViaggio>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tempo = AnimationController(
    vsync: this,
    duration: widget.durata ?? durataSchermata,
  )..addStatusListener(_finita);
  late Servizi _servizi;
  DatiRacconto? _dati;
  MomentiDelRacconto? _momenti;
  bool _letto = false;
  bool _avviata = false;
  int _qui = 0;
  int _piuAvanti = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _servizi = Servizi.of(context);
    if (_avviata) return;
    _avviata = true;
    unawaited(_leggi());
  }

  Future<void> _leggi() async {
    final dati = await leggiRacconto(_servizi.archivio, widget.viaggioId);
    if (!mounted) return;
    setState(() {
      _dati = dati;
      _letto = true;
    });
    if (dati == null) return;
    // Visto: la notifica del giorno dopo non serve più, e alla chiusura non
    // si riapre da solo.
    await _servizi.archivio.segnaRiepilogoVisto(widget.viaggioId);
    await _servizi.misurazione.registra(Eventi.raccontoViaggioAperto, {
      'viaggio_id': widget.viaggioId,
      'da': widget.da.name,
      'verificato': dati.verificato,
      'schermate': dati.schermate.length,
    });
    _parti();
    final momenti = await leggiMomenti(_servizi, dati);
    if (mounted) setState(() => _momenti = momenti);
  }

  List<SchermataRacconto> get _schermate => _dati?.schermate ?? const [];

  bool get _allaFine => _qui == _schermate.length - 1;

  void _parti() {
    if (_allaFine) {
      _tempo.value = 1;
      return;
    }
    if (widget.durata == null) {
      _tempo.value = 0;
      return;
    }
    _tempo.forward(from: 0);
  }

  void _finita(AnimationStatus stato) {
    if (stato == AnimationStatus.completed && !_allaFine) _avanti();
  }

  void _avanti() {
    if (_allaFine) return;
    setState(() {
      _qui++;
      if (_qui > _piuAvanti) _piuAvanti = _qui;
    });
    _parti();
  }

  void _indietro() {
    if (_qui == 0) {
      _parti();
      return;
    }
    setState(() => _qui--);
    _parti();
  }

  void _dallInizio() {
    setState(() => _qui = 0);
    _parti();
  }

  Future<void> _ferma(Future<void> Function() cosa) async {
    _tempo.stop();
    await cosa();
    if (!mounted) return;
    if (_allaFine) {
      _tempo.value = 1;
    } else if (widget.durata != null) {
      _tempo.forward();
    }
  }

  Future<void> _cambiaMomenti() => _ferma(() async {
    final dati = _dati;
    if (dati == null) return;
    final m = _momenti;
    if (m == null || !m.conPermesso) {
      final permesso = await _servizi.foto.chiediPermesso();
      await _servizi.misurazione.registra(Eventi.permessoFoto, {
        'esito': permesso.name,
      });
      final letti = await leggiMomenti(_servizi, dati);
      if (mounted) setState(() => _momenti = letti);
      if (!letti.conPermesso) return;
      if (letti.foto.isNotEmpty) return;
    }
    if (!mounted) return;
    final scelte = await apri<List<String>>(
      context,
      SchermataMomenti(dati: dati, scelte: _momenti?.foto ?? const []),
    );
    if (scelte == null || !mounted) return;
    setState(
      () => _momenti = MomentiDelRacconto(
        permesso: _momenti?.permesso ?? PermessoFoto.tutte,
        foto: scelte,
      ),
    );
  });

  Future<void> _condividi() => _ferma(() async {
    final dati = _dati;
    if (dati == null) return;
    await apri<void>(
      context,
      SchermataCondividiRacconto(dati: dati, foto: _momenti?.foto ?? const []),
    );
  });

  void _chiudi() => Navigator.of(context).pop();

  @override
  void dispose() {
    final dati = _dati;
    if (dati != null) {
      unawaited(
        _servizi.misurazione
            .registra(Eventi.raccontoViaggioVisto, {
              'viaggio_id': widget.viaggioId,
              'fino_a': _schermate[_piuAvanti].name,
              'foto': _momenti?.foto.length ?? 0,
            })
            .catchError((_) {}),
      );
    }
    _tempo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dati = _dati;
    if (dati == null) {
      return Pagina(
        corpo: Center(
          child: _letto
              ? Text(
                  'Questo viaggio non è sul telefono.',
                  style: Testi.corpo.copyWith(color: Colori.grafite),
                )
              : const IndicatoreAttivita(),
        ),
      );
    }
    final schermata = _schermate[_qui];
    final chiara =
        schermata == SchermataRacconto.apertura ||
        schermata == SchermataRacconto.finale;
    final fondo = chiara ? Colori.cobalto : Colori.inchiostro;
    final sopra = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: fondo,
        child: AnimatedContainer(
          duration: movimentoRidotto(context) ? Duration.zero : Ritmo.medio,
          color: fondo,
          child: Stack(
            children: [
              // Toccare a sinistra torna indietro, a destra va avanti; tenere
              // premuto ferma.
              if (schermata != SchermataRacconto.finale)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) =>
                        d.localPosition.dx <
                            MediaQuery.sizeOf(context).width * 0.3
                        ? _indietro()
                        : _avanti(),
                    onLongPressStart: (_) => _tempo.stop(),
                    onLongPressEnd: (_) {
                      if (widget.durata != null) _tempo.forward();
                    },
                  ),
                ),
              Positioned.fill(
                top: sopra + 72,
                child: IgnorePointer(
                  ignoring: false,
                  child: KeyedSubtree(
                    key: ValueKey(schermata),
                    child: switch (schermata) {
                      SchermataRacconto.apertura => _Apertura(dati: dati),
                      SchermataRacconto.numeri => _Numeri(dati: dati),
                      SchermataRacconto.momenti => _Momenti(
                        dati: dati,
                        momenti: _momenti,
                        onCambia: _cambiaMomenti,
                      ),
                      SchermataRacconto.traguardi => _Traguardi(dati: dati),
                      SchermataRacconto.finale => _Finale(
                        dati: dati,
                        foto: _momenti?.foto ?? const [],
                        onCondividi: _condividi,
                        onDallInizio: _dallInizio,
                        onRiepilogo: () => Navigator.of(context)
                            .pushReplacement(
                              RottaTrolley<void>(
                                builder: (_) => SchermataRiepilogo(
                                  viaggioId: dati.viaggio.id,
                                ),
                              ),
                            ),
                      ),
                    },
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 8,
                top: sopra + 8,
                child: _Barre(
                  quante: _schermate.length,
                  qui: _qui,
                  tempo: _tempo,
                  titolo:
                      '${dati.viaggio.destinazione?.nome ?? titoloViaggio(dati.viaggio)}'
                              '${dati.viaggio.inizio == null ? '' : ' · ${meseBreve(dati.viaggio.inizio!)} ${dati.viaggio.inizio!.year}'}'
                          .toUpperCase(),
                  onChiudi: _chiudi,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Le barre in alto, piene quelle viste; e la X.
class _Barre extends StatelessWidget {
  const _Barre({
    required this.quante,
    required this.qui,
    required this.tempo,
    required this.titolo,
    required this.onChiudi,
  });

  final int quante;
  final int qui;
  final Animation<double> tempo;
  final String titolo;
  final VoidCallback onChiudi;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        label: 'Schermata ${qui + 1} di $quante',
        child: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: AnimatedBuilder(
              animation: tempo,
              builder: (context, _) => Row(
                children: [
                  for (var i = 0; i < quante; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          minHeight: 3,
                          value: i < qui
                              ? 1
                              : i == qui
                              ? tempo.value
                              : 0,
                          color: Colori.bianco,
                          backgroundColor: Colori.bianco.withValues(alpha: 0.3),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      Row(
        children: [
          Expanded(
            child: Text(
              titolo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Testi.sezione.copyWith(
                color: Colori.bianco.withValues(alpha: 0.85),
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Chiudi il racconto',
            child: GestureDetector(
              onTap: onChiudi,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  icona(
                    ios: CupertinoIcons.xmark,
                    android: Icons.close_rounded,
                  ),
                  color: Colori.bianco,
                  size: 22,
                ),
              ),
            ),
          ),
        ],
      ),
    ],
  );
}

/// «tre», «due»: i numeri piccoli a parole, come si dicono.
String _aParole(int n) =>
    const [
      'zero',
      'un',
      'due',
      'tre',
      'quattro',
      'cinque',
      'sei',
      'sette',
      'otto',
      'nove',
      'dieci',
    ].elementAtOrNull(n) ??
    '$n';

/// 194 · L'apertura: il biglietto del viaggio.
class _Apertura extends StatelessWidget {
  const _Apertura({required this.dati});

  final DatiRacconto dati;

  @override
  Widget build(BuildContext context) {
    final v = dati.viaggio;
    final (inizio, fine) = (v.inizio, v.fine);
    final giorni = dati.giorni == 1
        ? 'Un giorno'
        : '${conMaiuscola(_aParole(dati.giorni))} giorni';
    final chi = switch (dati.persone) {
      <= 1 => 'da solo',
      2 => 'in due',
      final n => 'in ${_aParole(n)}',
    };
    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 40, 28, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              dati.persone > 1 ? 'IL VOSTRO VIAGGIO' : 'IL TUO VIAGGIO',
              style: Testi.sezione.copyWith(
                color: Colori.bianco.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 18),
            Stack(
              clipBehavior: Clip.none,
              children: [
                Text(
                  codiceViaggio(v),
                  style: Testi.codice(120).copyWith(color: Colori.bianco),
                ),
                if (dati.verificato)
                  const Positioned(
                    right: -4,
                    top: 150,
                    child: TimbroScritto('VERIFICATO', grande: true),
                  ),
              ],
            ).entra(context),
            const SizedBox(height: 16),
            Text(
              dati.dove,
              style: Testi.titoli(30).copyWith(color: Colori.bianco),
            ).entra(context, ritardo: Ritmo.passo),
            if (inizio != null && fine != null) ...[
              const SizedBox(height: 10),
              Text(
                '${intervalloDate(inizio, fine)} ${fine.year}',
                style: Testi.corpo.copyWith(
                  color: Colori.bianco.withValues(alpha: 0.9),
                  fontSize: 18,
                ),
              ).entra(context, ritardo: Ritmo.passo * 2),
            ],
            const SizedBox(height: 34),
            const _Tratteggio(),
            const SizedBox(height: 24),
            Text(
              '$giorni,\n$chi',
              style: Testi.titoli(
                20,
                altezza: 1.3,
              ).copyWith(color: Colori.bianco),
            ).entra(context, ritardo: Ritmo.passo * 3),
            const Spacer(),
            Center(
              child: Text(
                'Tocca per andare avanti',
                style: Testi.didascalia.copyWith(
                  color: Colori.bianco.withValues(alpha: 0.75),
                ),
              ),
            ),
            SizedBox(height: MediaQuery.paddingOf(context).bottom + 24),
          ],
        ),
      ),
    );
  }
}

class _Tratteggio extends StatelessWidget {
  const _Tratteggio({this.colore});

  final Color? colore;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, vincoli) {
      final pezzi = (vincoli.maxWidth / 10).floor();
      return Row(
        children: [
          for (var i = 0; i < pezzi; i++)
            Container(
              width: 6,
              height: 2,
              margin: const EdgeInsets.only(right: 4),
              color: colore ?? Colori.bianco.withValues(alpha: 0.45),
            ),
        ],
      );
    },
  );
}

/// 195 · I numeri.
class _Numeri extends StatelessWidget {
  const _Numeri({required this.dati});

  final DatiRacconto dati;

  @override
  Widget build(BuildContext context) {
    final n = dati.numeri;
    final mezzo = n.piuUsato;
    final metri = n.metriDelPiuUsato;
    final saltate = dati.tappe.where((t) => t.saltata).length;
    final giorni = dati.giorni == 1
        ? 'In un giorno'
        : 'In ${_aParole(dati.giorni)} giorni';
    final v = dati.viaggio;
    final dest = v.destinazione;
    return IgnorePointer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(28, 26, 28, 40),
        children: [
          Text(
            giorni,
            style: Testi.titolo.copyWith(color: Colori.bianco),
          ).entra(context),
          _Numero(
            etichetta: 'Tappe fatte',
            grande: '${n.fatte} di ${n.tappe}',
            sotto: saltate == 0
                ? 'nessuna saltata'
                : saltate == 1
                ? 'una saltata'
                : '$saltate saltate',
          ).entra(context, ritardo: Ritmo.passo),
          if (mezzo != null && metri != null)
            _Numero(
              etichetta: '${nomeMezzo(mezzo)} fra le tappe'.toUpperCase(),
              grande: distanzaInBreve(metri),
              sotto: 'il mezzo che hai usato di più',
              icona: iconaMezzo(mezzo),
            ).entra(context, ritardo: Ritmo.passo * 2),
          ConConto(
            viaggioId: v.id,
            builder: (context, c) => c == null || c.spese.isEmpty
                ? const SizedBox.shrink()
                : _Numero(
                    etichetta: 'Speso in tutto',
                    grande: scriviImporto(c.totale().centesimi, c.mia),
                    sotto: c.diviso
                        ? 'la tua parte '
                              '${scriviImporto(c.laMiaParte.centesimi, c.mia)}'
                        : null,
                  ),
          ).entra(context, ritardo: Ritmo.passo * 3),
          if (dati.nuovo case final nuovo?)
            _Numero(
              etichetta: 'Di nuovo',
              grande: nuovo,
              sotto: dati.novita.paeseNuovo && dati.novita.cittaNuova
                  ? 'e la città di ${dest?.citta ?? dest?.nome}'
                  : null,
            ).entra(context, ritardo: Ritmo.passo * 4)
          else
            _Numero(
              etichetta: 'Ancora una volta',
              grande: dest?.citta ?? dest?.nome ?? titoloViaggio(v),
              sotto: dati.novita.volte > 1
                  ? 'per la ${dati.novita.volte}ª volta'
                  : null,
            ).entra(context, ritardo: Ritmo.passo * 4),
        ],
      ),
    );
  }
}

class _Numero extends StatelessWidget {
  const _Numero({
    required this.etichetta,
    required this.grande,
    this.sotto,
    this.icona,
  });

  final String etichetta;
  final String grande;
  final String? sotto;
  final IconData? icona;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 16),
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(
          color: Colori.bianco.withValues(alpha: 0.2),
          width: 2,
        ),
      ),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                etichetta.toUpperCase(),
                style: Testi.sezione.copyWith(
                  color: Colori.bianco.withValues(alpha: 0.75),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                grande,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Testi.titoli(
                  34,
                  altezza: 1,
                  peso: 800,
                ).copyWith(color: Colori.bianco),
              ),
              if (sotto != null) ...[
                const SizedBox(height: 6),
                Text(
                  sotto!,
                  style: Testi.secondario.copyWith(
                    color: Colori.bianco.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (icona != null)
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colori.bianco.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icona, color: Colori.sole, size: 24),
          ),
      ],
    ),
  );
}

/// 196 e 198 · I momenti: le foto del telefono, o il programma.
class _Momenti extends StatelessWidget {
  const _Momenti({
    required this.dati,
    required this.momenti,
    required this.onCambia,
  });

  final DatiRacconto dati;
  final MomentiDelRacconto? momenti;
  final VoidCallback onCambia;

  @override
  Widget build(BuildContext context) {
    final m = momenti;
    final conFoto = m != null && m.foto.isNotEmpty;
    final basso = MediaQuery.paddingOf(context).bottom;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IgnorePointer(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 26, 28, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'I momenti',
                  style: Testi.titolo.copyWith(color: Colori.bianco),
                ),
                const SizedBox(height: 6),
                Text(
                  conFoto
                      ? 'Dalle tue foto di quei giorni, vicino alle tappe'
                      : 'Dal vostro programma',
                  style: Testi.secondario.copyWith(
                    color: Colori.bianco.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: IgnorePointer(
            child: m == null
                ? const SizedBox.shrink()
                : conFoto
                ? _Cartoline(foto: m.foto)
                : _DalProgramma(momenti: momentiDalProgramma(dati.tappe)),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, basso + 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PulsanteStoria(
                etichetta: m != null && m.conPermesso
                    ? 'Cambia i momenti'
                    : 'Aggiungi le tue foto',
                icona: icona(
                  ios: CupertinoIcons.photo,
                  android: Icons.photo_outlined,
                ),
                chiaro: !(m != null && m.conPermesso),
                onTap: onCambia,
              ),
              if (m == null || !m.conPermesso) ...[
                const SizedBox(height: 10),
                Text(
                  'Le foto restano sul telefono: Trolley le guarda solo '
                  'per proporle.',
                  textAlign: TextAlign.center,
                  style: Testi.didascalia.copyWith(
                    color: Colori.bianco.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Un pulsante sopra una storia: bianco, o velato.
class _PulsanteStoria extends StatelessWidget {
  const _PulsanteStoria({
    required this.etichetta,
    required this.onTap,
    this.icona,
    this.chiaro = false,
    this.contorno = false,
  });

  final String etichetta;
  final VoidCallback onTap;
  final IconData? icona;
  final bool chiaro;
  final bool contorno;

  @override
  Widget build(BuildContext context) => Premibile(
    onTap: onTap,
    etichetta: etichetta,
    child: Container(
      height: 52,
      decoration: BoxDecoration(
        color: chiaro
            ? Colori.bianco
            : contorno
            ? null
            : Colori.bianco.withValues(alpha: 0.16),
        border: contorno
            ? Border.all(color: Colori.bianco.withValues(alpha: 0.5), width: 2)
            : null,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icona != null) ...[
            Icon(
              icona,
              size: 20,
              color: chiaro ? Colori.inchiostro : Colori.bianco,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              etichetta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Testi.pulsante.copyWith(
                color: chiaro ? Colori.inchiostro : Colori.bianco,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// L'anteprima di una foto del telefono; un riquadro finché non arriva, o
/// se non c'è più.
class AnteprimaFoto extends StatefulWidget {
  const AnteprimaFoto({
    super.key,
    required this.id,
    this.raggio = 4,
    this.lato = 600,
  });

  final String id;
  final double raggio;
  final int lato;

  @override
  State<AnteprimaFoto> createState() => _AnteprimaFotoState();
}

class _AnteprimaFotoState extends State<AnteprimaFoto> {
  Future<Uint8List?>? _dati;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _dati ??= Servizi.of(context).foto.anteprima(widget.id, lato: widget.lato);
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(widget.raggio),
    child: FutureBuilder<Uint8List?>(
      future: _dati,
      builder: (context, letta) => switch (letta.data) {
        final dati? => Image.memory(
          dati,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          semanticLabel: 'Una tua foto del viaggio',
        ),
        null => Container(
          color: Colori.cenere,
          alignment: Alignment.center,
          child: Icon(
            icona(ios: CupertinoIcons.photo, android: Icons.photo_outlined),
            color: Colori.piombo,
          ),
        ),
      },
    ),
  );
}

/// Le foto come cartoline appoggiate, un po' storte (tela, 196).
class _Cartoline extends StatelessWidget {
  const _Cartoline({required this.foto});

  final List<String> foto;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, vincoli) {
      const posizioni = [
        (-6.0, 0.06, 0.06),
        (4.0, 0.42, 0.34),
        (-3.0, 0.1, 0.62),
      ];
      final w = vincoli.maxWidth * 0.52;
      return Stack(
        children: [
          for (final (i, id) in foto.take(massimoMomenti).indexed)
            Positioned(
              left: vincoli.maxWidth * posizioni[i].$2,
              top: vincoli.maxHeight * posizioni[i].$3,
              child: Transform.rotate(
                angle: posizioni[i].$1 * 3.14159 / 180,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
                  decoration: BoxDecoration(
                    color: Colori.bianco,
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x59000000),
                        blurRadius: 30,
                        offset: Offset(0, 14),
                      ),
                    ],
                  ),
                  child: SizedBox(
                    width: w,
                    height: w * 0.78,
                    child: AnteprimaFoto(id: id, raggio: 3),
                  ),
                ),
              ).entra(context, ritardo: Ritmo.passo * (i + 1) * 2),
            ),
        ],
      );
    },
  );
}

/// 198 · I momenti dal programma, senza le foto.
class _DalProgramma extends StatelessWidget {
  const _DalProgramma({required this.momenti});

  final List<MomentoDalProgramma> momenti;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
    children: [
      for (final (i, m) in momenti.indexed)
        Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.fromLTRB(16, 16, 18, 16),
          decoration: BoxDecoration(
            color: Colori.bianco,
            borderRadius: BorderRadius.circular(18),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 10,
                  decoration: BoxDecoration(
                    color: switch (m.tipo) {
                      TipoMomento.primaTappa => Colori.sole,
                      TipoMomento.giornoPiuPieno => Colori.cobalto,
                      TipoMomento.piuLontana => Colori.verde,
                    },
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(switch (m.tipo) {
                        TipoMomento.primaTappa => 'LA PRIMA TAPPA',
                        TipoMomento.giornoPiuPieno => 'IL GIORNO PIÙ PIENO',
                        TipoMomento.piuLontana => 'LA TAPPA PIÙ LONTANA',
                      }, style: Testi.sezione.copyWith(color: Colori.grafite)),
                      const SizedBox(height: 4),
                      Text(
                        m.tipo == TipoMomento.giornoPiuPieno
                            ? conMaiuscola(giornoDellaSettimana(m.giorno))
                            : m.titolo,
                        style: Testi.titoli(
                          18,
                          altezza: 1.2,
                        ).copyWith(color: Colori.inchiostro),
                      ),
                      const SizedBox(height: 4),
                      Text(switch (m.tipo) {
                        TipoMomento.primaTappa =>
                          '${giornoDellaSettimana(m.giorno)}'
                              '${m.inizio == null ? '' : ' alle ${ora(m.inizio!)}'}',
                        TipoMomento.giornoPiuPieno =>
                          '${_aParole(m.quante ?? 0)} tappe, '
                              'cominciando da ${m.titolo}',
                        TipoMomento.piuLontana =>
                          'a ${distanzaInBreve(m.metri ?? 0)} dalla prima',
                      }, style: Testi.secondario.copyWith(color: Colori.grafite)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ).entra(context, ritardo: Ritmo.passo * (i + 1)),
    ],
  );
}

/// 199 · I traguardi: il timbro cade, poi le medaglie una alla volta.
class _Traguardi extends StatelessWidget {
  const _Traguardi({required this.dati});

  final DatiRacconto dati;

  @override
  Widget build(BuildContext context) {
    final fermo = movimentoRidotto(context);
    Widget timbro = Transform.rotate(
      angle: -0.17,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Colori.sole, width: 4),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          'VERIFICATO',
          style: Testi.titoli(
            30,
            spaziatura: 0.08,
            peso: 800,
          ).copyWith(color: Colori.sole),
        ),
      ),
    );
    if (!fermo) {
      timbro = timbro
          .animate()
          .fadeIn(duration: Ritmo.breve)
          .scaleXY(
            begin: 1.8,
            end: 1,
            duration: Ritmo.medio,
            curve: Curves.easeIn,
          )
          .then()
          .shake(hz: 3, rotation: 0.02, duration: Ritmo.breve);
    }
    final presi = dati.presi.length;
    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 26, 28, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              presi == 1
                  ? 'Un traguardo'
                  : '${conMaiuscola(_aParole(presi))} traguardi',
              style: Testi.titolo.copyWith(color: Colori.bianco),
            ),
            const SizedBox(height: 6),
            Text(
              'Il viaggio è verificato: ogni giorno una tappa, segnata lì',
              style: Testi.secondario.copyWith(
                color: Colori.bianco.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 56),
            Center(child: timbro),
            const SizedBox(height: 56),
            Theme(
              data: Theme.of(context),
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: Colori.bianco),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 18,
                  children: [
                    for (final (i, t) in dati.presi.indexed)
                      SizedBox(
                        width: 100,
                        child: _MedagliaChiara(traguardo: t),
                      ).sboccia(
                        context,
                        ritardo: Ritmo.lungo * 2 + Ritmo.medio * i,
                      ),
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

/// Una medaglia presa, su fondo scuro.
class _MedagliaChiara extends StatelessWidget {
  const _MedagliaChiara({required this.traguardo});

  final Traguardo traguardo;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${traguardo.nome}, preso',
    child: ExcludeSemantics(
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colori.cobalto,
              border: Border.all(
                color: Colori.bianco.withValues(alpha: 0.5),
                width: 3,
                strokeAlign: -5,
              ),
            ),
            child: Icon(
              iconaTraguardo(traguardo),
              size: 34,
              color: Colori.bianco,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            traguardo.nome,
            textAlign: TextAlign.center,
            style: Testi.evidenza.copyWith(
              color: Colori.bianco,
              fontSize: 14,
              height: 1.25,
            ),
          ),
        ],
      ),
    ),
  );
}

/// 200 · Il finale: la cartolina, «Condividi», «Rivedi dall'inizio», e il
/// riepilogo con i saldi.
class _Finale extends StatelessWidget {
  const _Finale({
    required this.dati,
    required this.foto,
    required this.onCondividi,
    required this.onDallInizio,
    required this.onRiepilogo,
  });

  final DatiRacconto dati;
  final List<String> foto;
  final VoidCallback onCondividi;
  final VoidCallback onDallInizio;
  final VoidCallback onRiepilogo;

  @override
  Widget build(BuildContext context) {
    final basso = MediaQuery.paddingOf(context).bottom;
    final nome = dati.viaggio.destinazione?.nome ?? titoloViaggio(dati.viaggio);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 0),
          child: Text(
            '$nome, fatto.',
            style: Testi.titolo.copyWith(color: Colori.bianco),
          ),
        ),
        Expanded(
          child: Center(
            child: Cartolina(dati: dati, foto: foto).entra(context),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, basso + 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PulsanteStoria(
                etichetta: 'Condividi',
                icona: icona(
                  ios: CupertinoIcons.share,
                  android: Icons.ios_share_rounded,
                ),
                chiaro: true,
                onTap: onCondividi,
              ),
              const SizedBox(height: 10),
              _PulsanteStoria(
                etichetta: 'Rivedi dall\'inizio',
                contorno: true,
                onTap: onDallInizio,
              ),
              TextButton(
                onPressed: onRiepilogo,
                child: Text(
                  'Il riepilogo, con i saldi',
                  style: Testi.pulsante.copyWith(
                    color: Colori.bianco,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// La cartolina del viaggio (tela, 200 e 201): il biglietto, le foto
/// scelte, i numeri senza importi né orari né nomi (regola 13).
class Cartolina extends StatelessWidget {
  const Cartolina({super.key, required this.dati, required this.foto});

  final DatiRacconto dati;

  /// Vuoto: senza foto.
  final List<String> foto;

  @override
  Widget build(BuildContext context) {
    final v = dati.viaggio;
    final n = dati.numeri;
    final mezzo = n.piuUsato;
    final metri = n.metriDelPiuUsato;
    final inizio = v.inizio;
    final numeri = [
      (
        quanti(dati.giorni, 'giorno', 'giorni').split(' ').first,
        dati.giorni == 1 ? 'giorno' : 'giorni',
      ),
      ('${n.fatte}', n.fatte == 1 ? 'tappa' : 'tappe'),
      if (mezzo != null && metri != null)
        (distanzaInBreve(metri), mezzoInFrase(mezzo)),
    ];
    return Semantics(
      label: 'La cartolina del viaggio: ${dati.dove}',
      child: Container(
        width: 268,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colori.bianco,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x4D000000),
              blurRadius: 44,
              offset: Offset(0, 20),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (inizio != null)
                  Text(
                    '${nomiDeiMesi[inizio.month - 1]} ${inizio.year}'
                        .toUpperCase(),
                    style: Testi.sezione.copyWith(
                      color: Colori.grafite,
                      fontSize: 10,
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  codiceViaggio(v),
                  style: Testi.codice(52).copyWith(color: Colori.cobalto),
                ),
                const SizedBox(height: 4),
                Text(
                  dati.dove,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Testi.evidenza.copyWith(color: Colori.inchiostro),
                ),
                if (foto.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final (i, id)
                          in foto.take(massimoMomenti).indexed) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Expanded(
                          child: AspectRatio(
                            aspectRatio: 0.82,
                            child: AnteprimaFoto(id: id, raggio: 8, lato: 400),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                const _Tratteggio(colore: Colori.cenere),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final (grande, piccolo) in numeri)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              grande,
                              style: Testi.titoli(17)
                                  .copyWith(color: Colori.inchiostro),
                            ),
                            Text(
                              piccolo,
                              style: Testi.didascalia.copyWith(
                                color: Colori.grafite,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        dati.nuovo == null ? '' : 'Nuovo: ${dati.nuovo}',
                        style: Testi.evidenza.copyWith(
                          color: Colori.inchiostro,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Text(
                      'trolley',
                      style: Testi.titoli(
                        12,
                        spaziatura: 0.04,
                        peso: 800,
                      ).copyWith(color: Colori.inchiostro),
                    ),
                  ],
                ),
              ],
            ),
            if (dati.verificato)
              Positioned(
                right: -2,
                top: 10,
                child: Transform.rotate(
                  angle: -0.21,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colori.cobalto, width: 2.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'VERIFICATO',
                      style: Testi.titoli(
                        11,
                        spaziatura: 0.08,
                        peso: 800,
                      ).copyWith(color: Colori.cobalto),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 197 · Scegliere i momenti: fino a tre foto dei giorni del viaggio, per
/// giorno. Restano sul telefono; la scelta anche.
class SchermataMomenti extends StatefulWidget {
  const SchermataMomenti({super.key, required this.dati, required this.scelte});

  final DatiRacconto dati;
  final List<String> scelte;

  @override
  State<SchermataMomenti> createState() => _SchermataMomentiState();
}

class _SchermataMomentiState extends State<SchermataMomenti> {
  late final List<String> _scelte = [...widget.scelte];
  Future<List<FotoDelViaggio>>? _foto;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final (inizio, fine) = (
      widget.dati.viaggio.inizio,
      widget.dati.viaggio.fine,
    );
    _foto ??= inizio == null || fine == null
        ? Future.value(const [])
        : Servizi.of(context).foto.scattateFra(inizio, fine);
  }

  void _tocca(String id) => setState(() {
    if (_scelte.contains(id)) {
      _scelte.remove(id);
    } else if (_scelte.length < massimoMomenti) {
      _scelte.add(id);
    }
  });

  Future<void> _fatto() async {
    final servizi = Servizi.of(context);
    await servizi.archivio.scegliMomenti(widget.dati.viaggio.id, _scelte);
    await servizi.misurazione.registra(Eventi.momentiScelti, {
      'viaggio_id': widget.dati.viaggio.id,
      'foto': _scelte.length,
    });
    if (mounted) Navigator.of(context).pop(List<String>.of(_scelte));
  }

  @override
  Widget build(BuildContext context) => Pagina(
    titolo: 'I momenti',
    corpo: FutureBuilder<List<FotoDelViaggio>>(
      future: _foto,
      builder: (context, lette) {
        final foto = lette.data;
        if (foto == null) return const Center(child: IndicatoreAttivita());
        final perGiorno = <DateTime, List<FotoDelViaggio>>{};
        for (final f in foto) {
          final g = DateTime(f.scattata.year, f.scattata.month, f.scattata.day);
          perGiorno.putIfAbsent(g, () => []).add(f);
        }
        final giorni = perGiorno.keys.toList()..sort();
        return ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            MediaQuery.paddingOf(context).top + 64,
            20,
            MediaQuery.paddingOf(context).bottom + 110,
          ),
          children: [
            Text('I momenti', style: Testi.titolo),
            const SizedBox(height: 6),
            Text(
              'Scegline fino a tre. Sono le foto scattate in quei giorni: '
              'restano sul telefono, Trolley non le salva e non le manda.',
              style: Testi.secondario.copyWith(color: Colori.grafite),
            ),
            if (foto.isEmpty) ...[
              const SizedBox(height: 24),
              Text(
                'Nessuna foto di quei giorni su questo telefono.',
                style: Testi.corpo.copyWith(color: Colori.grafite),
              ),
            ],
            for (final g in giorni) ...[
              const SizedBox(height: 16),
              Text(
                nomeDelGiorno(g).toUpperCase(),
                style: Testi.sezione.copyWith(color: Colori.grafite),
              ),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 3,
                mainAxisSpacing: 9,
                crossAxisSpacing: 9,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final f in perGiorno[g]!)
                    _CellaFoto(
                      id: f.id,
                      numero: _scelte.contains(f.id)
                          ? _scelte.indexOf(f.id) + 1
                          : null,
                      onTap: () => _tocca(f.id),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    ),
    inBasso: Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.paddingOf(context).bottom + 20,
      ),
      child: PulsanteGrande(etichetta: 'Fatto', onPressed: _fatto),
    ),
  );
}

class _CellaFoto extends StatelessWidget {
  const _CellaFoto({
    required this.id,
    required this.numero,
    required this.onTap,
  });

  final String id;
  final int? numero;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final n = numero;
    return Semantics(
      button: true,
      selected: n != null,
      label: n == null ? 'Foto, non scelta' : 'Foto, scelta per $nª',
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: n == null
                    ? null
                    : Border.all(color: Colori.cobalto, width: 3),
              ),
              padding: EdgeInsets.all(n == null ? 0 : 3),
              child: AnteprimaFoto(id: id, raggio: 9, lato: 300),
            ),
            Positioned(
              right: 6,
              top: 6,
              child: Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: n == null
                      ? Colori.inchiostro.withValues(alpha: 0.25)
                      : Colori.cobalto,
                  border: Border.all(color: Colori.bianco, width: 2),
                ),
                child: n == null
                    ? null
                    : Text(
                        '$n',
                        style: Testi.titoli(12).copyWith(color: Colori.bianco),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 201 · L'immagine per le storie: cosa c'è e cosa no, «Con le foto», poi il
/// foglio di condivisione del telefono (regola 13).
class SchermataCondividiRacconto extends StatefulWidget {
  const SchermataCondividiRacconto({
    super.key,
    required this.dati,
    required this.foto,
  });

  final DatiRacconto dati;
  final List<String> foto;

  @override
  State<SchermataCondividiRacconto> createState() =>
      _SchermataCondividiRaccontoState();
}

class _SchermataCondividiRaccontoState
    extends State<SchermataCondividiRacconto> {
  final _immagine = GlobalKey();
  late bool _conFoto = widget.foto.isNotEmpty;
  bool _inCorso = false;

  /// L'immagine è 1080 × 1920: la si disegna a 270 × 480 e la si ingrandisce
  /// quattro volte.
  static const _lato = Size(270, 480);

  Future<void> _condividi() async {
    final servizi = Servizi.of(context);
    final scatola = context.findRenderObject() as RenderBox?;
    final origine = scatola == null
        ? null
        : scatola.localToGlobal(Offset.zero) & scatola.size;
    setState(() => _inCorso = true);
    try {
      // Le anteprime arrivano dal telefono: si aspetta che ci siano.
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final confine =
          _immagine.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (confine == null) return;
      final immagine = await confine.toImage(pixelRatio: 1080 / _lato.width);
      final png = await immagine.toByteData(format: ui.ImageByteFormat.png);
      immagine.dispose();
      if (png == null) return;
      final nome = codiceViaggio(widget.dati.viaggio).toLowerCase();
      final esito = await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              png.buffer.asUint8List(),
              mimeType: 'image/png',
              name: 'trolley-$nome.png',
            ),
          ],
          fileNameOverrides: ['trolley-$nome.png'],
          sharePositionOrigin: origine,
        ),
      );
      await servizi.misurazione.registra(Eventi.raccontoViaggioCondiviso, {
        'viaggio_id': widget.dati.viaggio.id,
        'con_foto': _conFoto && widget.foto.isNotEmpty,
        'esito': esito.status == ShareResultStatus.dismissed
            ? 'chiuso'
            : 'condiviso',
      });
    } finally {
      if (mounted) setState(() => _inCorso = false);
    }
  }

  Widget _voce(bool si, String testo) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          si
              ? icona(
                  ios: CupertinoIcons.check_mark,
                  android: Icons.check_rounded,
                )
              : icona(ios: CupertinoIcons.xmark, android: Icons.close_rounded),
          size: 18,
          color: si ? Colori.verde : Colori.pericolo,
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(testo, style: Testi.secondario)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Pagina(
    titolo: 'L\'immagine per le storie',
    corpo: ListView(
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.paddingOf(context).top + 64,
        20,
        MediaQuery.paddingOf(context).bottom + 150,
      ),
      children: [
        Text('L\'immagine per le storie', style: Testi.titoloFoglio),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 150,
              child: FittedBox(
                child: RepaintBoundary(
                  key: _immagine,
                  child: SizedBox.fromSize(
                    size: _lato,
                    child: ColoredBox(
                      color: Colori.cobalto,
                      child: Center(
                        child: Cartolina(
                          dati: widget.dati,
                          foto: _conFoto ? widget.foto : const [],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'C\'È',
                    style: Testi.sezione.copyWith(color: Colori.grafite),
                  ),
                  _voce(
                    true,
                    'Il viaggio, i giorni, le tappe fatte, la strada',
                  ),
                  _voce(
                    true,
                    widget.dati.verificato
                        ? 'I paesi nuovi e il timbro'
                        : 'I paesi nuovi',
                  ),
                  if (_conFoto && widget.foto.isNotEmpty)
                    _voce(true, 'Le foto che hai scelto'),
                  const SizedBox(height: 14),
                  Text(
                    'NON C\'È',
                    style: Testi.sezione.copyWith(color: Colori.grafite),
                  ),
                  _voce(false, 'Importi, orari, documenti'),
                  _voce(false, 'I nomi di chi era con te'),
                ],
              ),
            ),
          ],
        ),
        if (widget.foto.isNotEmpty) ...[
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
            decoration: BoxDecoration(
              color: Colori.bianco,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Con le foto', style: Testi.evidenza),
                      Text(
                        'Spento, l\'immagine ha solo il biglietto e i numeri',
                        style: Testi.didascalia.copyWith(color: Colori.grafite),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: _conFoto,
                  onChanged: (v) => setState(() => _conFoto = v),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
    inBasso: Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.paddingOf(context).bottom + 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PulsanteGrande(
            etichetta: 'Condividi',
            icona: icona(
              ios: CupertinoIcons.share,
              android: Icons.ios_share_rounded,
            ),
            inCorso: _inCorso,
            onPressed: _condividi,
          ),
          const SizedBox(height: 10),
          Text(
            'Si apre il foglio di condivisione del telefono: la mandi tu, '
            'dove vuoi.',
            textAlign: TextAlign.center,
            style: Testi.didascalia.copyWith(color: Colori.grafite),
          ),
        ],
      ),
    ),
  );
}

/// «Il racconto del viaggio», in un viaggio concluso (tela, 192).
class IngressoRacconto extends StatelessWidget {
  const IngressoRacconto({super.key, required this.viaggio});

  final Viaggio viaggio;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Premibile(
      onTap: () => apriRaccontoViaggio(
        context,
        viaggio.id,
        da: DaDoveRacconto.passaporto,
      ),
      scala: 0.98,
      etichetta:
          'Il racconto del viaggio. Le storie del viaggio, da rivedere e da '
          'condividere',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: Colori.cobalto,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colori.bianco.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icona(
                    ios: CupertinoIcons.play_rectangle,
                    android: Icons.slideshow_rounded,
                  ),
                  size: 22,
                  color: Colori.bianco,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Il racconto del viaggio',
                      style: Testi.evidenza.copyWith(color: Colori.bianco),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Le storie del viaggio, da rivedere e da condividere',
                      style: Testi.didascalia.copyWith(
                        color: Colori.bianco.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                icona(
                  ios: CupertinoIcons.chevron_right,
                  android: Icons.chevron_right_rounded,
                ),
                size: 16,
                color: Colori.bianco,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
