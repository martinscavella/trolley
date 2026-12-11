import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../aspetto/barra.dart';
import '../aspetto/biglietto.dart';
import '../aspetto/elementi.dart';
import '../aspetto/formati.dart';
import '../aspetto/mezzi.dart';
import '../aspetto/movimento.dart';
import '../aspetto/pagina.dart';
import '../aspetto/percorso.dart';
import '../aspetto/piattaforma.dart';
import '../aspetto/tavolozza.dart';
import '../aspetto/testi.dart';
import '../dati/archivio.dart';
import '../dati/in_tasca.dart';
import '../dati/database.dart';
import '../dati/lettura.dart';
import '../dati/posizione.dart';
import '../dominio/adesso.dart';
import '../dominio/apertura.dart';
import '../dominio/in_tasca.dart';
import '../dominio/calendario.dart';
import '../dominio/divisione.dart';
import '../dominio/documenti.dart';
import '../dominio/mappa.dart';
import '../dominio/orari.dart';
import '../dominio/stato_viaggio.dart';
import '../dominio/tappe.dart';
import '../dominio/tragitti.dart';
import '../dominio/valute.dart';
import '../misurazione/misurazione.dart';
import '../dati/errori.dart';
import '../dominio/racconti.dart';
import '../servizi.dart';
import 'dettaglio_tappa.dart';
import 'con_la_rete.dart';
import 'documenti.dart';
import 'gesti_mappa.dart';
import 'gesti_spesa.dart';
import 'gesti_tappa.dart';
import 'salta.dart';
import 'giornata.dart';
import 'permesso_posizione.dart';
import 'qui_vicino.dart';
import 'racconto.dart';
import 'spese.dart';
import 'tappa.dart';
import 'tragitto.dart';
import 'viaggio.dart';

/// Con un viaggio in corso l'app si apre su «adesso», non sull'elenco (09,
/// regola 1). Con due, si sceglie quale; la scelta vale fino a sera. Lo
/// chiama l'elenco dei viaggi, una volta, quando li ha letti dalla copia.
Future<void> apriAdessoSeServe(
  BuildContext context,
  List<ViaggioInElenco> viaggi, {
  DateTime Function() orologio = DateTime.now,
}) async {
  final oggi = orologio();
  final inCorso = [
    for (final v in viaggi)
      if (v.viaggio.statoA(oggi) == StatoViaggio.inCorso) v,
  ];
  if (inCorso.isEmpty) return;
  final scelto = await Servizi.of(context).archivio.viaggioSceltoOggi(oggi);
  if (!context.mounted) return;
  final id = viaggioDiAdesso(
    inCorso: [for (final v in inCorso) v.viaggio.id],
    sceltoOggi: scelto,
  );
  await apri<void>(
    context,
    id == null
        ? SchermataDueViaggi(viaggi: inCorso, orologio: orologio)
        : SchermataAdesso(viaggioId: id, orologio: orologio),
  );
}

/// Apre «adesso» di un viaggio in corso scelto a mano: dall'elenco, o fra due.
/// Sceglierlo vale fino a sera.
Future<void> apriAdesso(BuildContext context, String viaggioId) async {
  await Servizi.of(context).archivio
      .scegliViaggioDiOggi(viaggioId, DateTime.now());
  if (context.mounted) {
    await apri<void>(context, SchermataAdesso(viaggioId: viaggioId));
  }
}

/// L'ora di [adesso] come distanza dalla mezzanotte, come gli orari delle
/// tappe.
Duration oraDelGiorno(DateTime adesso) =>
    Duration(hours: adesso.hour, minutes: adesso.minute);

/// Le tre viste: adesso, la giornata di oggi, quella di domani.
enum _Vista { adesso, oggi, domani }

/// «Adesso», mentre il viaggio è in corso (09-durante-il-viaggio.md; tela,
/// 45–48): la tappa di adesso con «Fatta» e «Salta», cosa viene dopo e fra
/// quanto, il documento di questo momento; una spesa con un tocco e
/// l'importo, una tappa in più. Si legge dalla copia, e tutto quello che si
/// fa da qui sono gesti che funzionano senza rete (09, regole 3 e 4).
class SchermataAdesso extends StatefulWidget with ConLaBarra {
  const SchermataAdesso({
    super.key,
    required this.viaggioId,
    this.orologio = DateTime.now,
    this.daFuori,
  });

  final String viaggioId;

  /// Aperta da un pulsante fuori dall'app (tela, 203–210): appena ha la
  /// giornata fa quello che chiedeva, una volta.
  final ToccoDaFuori? daFuori;

  @override
  String? get viaggioInVista => viaggioId;

  /// L'ora di adesso; le prove la fissano.
  final DateTime Function() orologio;

  @override
  State<SchermataAdesso> createState() => _SchermataAdessoState();
}

class _SchermataAdessoState extends State<SchermataAdesso>
    with WidgetsBindingObserver {
  late Stream<Viaggio?> _viaggio;
  late Stream<List<Giorno>> _giorni;
  late Stream<List<Tappa>> _tappe;
  late Stream<List<Documento>> _documenti;
  late Stream<List<OperazioneInCoda>> _coda;
  Timer? _minuto;
  bool _avviata = false;

  /// Dove si è, a circa 100 metri, per il tragitto alla tappa (09, regola
  /// 14): resta sul telefono, e si segue solo finché «Adesso» è aperta.
  Coordinate? _qui;
  StreamSubscription<Coordinate>? _daLontano;
  _Vista _vista = _Vista.adesso;

  /// Le voci di Wikipedia intorno a [_qui] (CR-01; tela, 187), chieste di
  /// nuovo quando ci si sposta di un centinaio di metri; e dove le si è
  /// chieste.
  List<LuogoDaRaccontare> _luoghi = const [];
  Coordinate? _luoghiA;

  /// I luoghi già proposti in questa apertura: si contano una volta.
  final _proposti = <String>{};

  /// Il pulsante di fuori è già stato seguito.
  bool _daFuoriFatto = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_avviata) return;
    _avviata = true;
    final servizi = Servizi.of(context);
    final archivio = servizi.archivio;
    _viaggio = archivio.osservaViaggio(widget.viaggioId);
    _giorni = archivio.osservaGiorni(widget.viaggioId);
    _tappe = archivio.osservaTappe(widget.viaggioId);
    _documenti = servizi.documenti.osserva(widget.viaggioId);
    _coda = archivio.coda.osserva(widget.viaggioId);
    unawaited(segnaAperturaSenzaRete(context, 'adesso'));
    // Il primo giorno la posizione si chiede da qui, dicendo prima a cosa
    // serve; poi si guarda se si è sul posto (02, regola 7; tela, 58).
    WidgetsBinding.instance
      ..addObserver(this)
      ..addPostFrameCallback((_) => _guardaIlPosto(chiedi: true));
    // «Fra 25 minuti» cambia con l'orologio.
    _minuto = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _minuto?.cancel();
    unawaited(_daLontano?.cancel());
    super.dispose();
  }

  /// Tornando all'app si riguarda, senza richiedere niente: basta una volta
  /// sul posto per tutto il viaggio.
  @override
  void didChangeAppLifecycleState(AppLifecycleState stato) {
    if (stato == AppLifecycleState.resumed) unawaited(_guardaIlPosto());
  }

  Future<void> _guardaIlPosto({bool chiedi = false}) async {
    if (!mounted) return;
    final archivio = Servizi.of(context).archivio;
    final Viaggio? viaggio;
    try {
      viaggio = await archivio.leggiViaggio(widget.viaggioId);
    } on Object {
      return;
    }
    if (viaggio == null ||
        !mounted ||
        viaggio.statoA(widget.orologio()) != StatoViaggio.inCorso) {
      return;
    }
    await guardaIlPosto(
      context,
      viaggio: viaggio,
      chiedi: chiedi,
      orologio: widget.orologio,
    );
    await _seguiDaLontano();
  }

  /// Con il permesso, dove si è per il tragitto: si segue a grandi passi,
  /// di nuovo ogni 300 metri (09, regola 14). Senza, non si chiede qui: il
  /// tragitto parte dalla tappa prima.
  Future<void> _seguiDaLontano() async {
    if (_daLontano != null || !mounted) return;
    final posizione = Servizi.of(context).posizione;
    if (await posizione.permesso() != PermessoPosizione.concesso) return;
    if (_daLontano != null || !mounted) return;
    _daLontano = posizione.seguiDaLontano().listen((p) {
      if (!mounted) return;
      setState(() => _qui = p);
      unawaited(_cercaLuoghi(p));
    }, onError: (Object _) {});
  }

  /// Le voci intorno a [qui], se ci si è spostati da dove le si è chieste:
  /// con la rete, durante il viaggio. Senza, restano quelle di prima.
  Future<void> _cercaLuoghi(Coordinate qui) async {
    final servizi = Servizi.of(context);
    if (!servizi.racconti.disponibili || !servizi.rete.disponibile) return;
    final prima = _luoghiA;
    if (prima != null && distanzaInMetri(prima, qui) < 100) return;
    _luoghiA = qui;
    try {
      final luoghi = await servizi.racconti.vicini(qui);
      if (mounted) setState(() => _luoghi = luoghi);
    } on ErroreTrolley {
      _luoghiA = prima;
    }
  }

  /// «Sei vicino al …» si vede: si conta una volta per luogo.
  void _proposto(LuogoDaRaccontare luogo) {
    if (!_proposti.add(luogo.chiave)) return;
    unawaited(
      Servizi.of(context).misurazione
          .registra(Eventi.raccontoProposto, {'viaggio_id': widget.viaggioId}),
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<Viaggio?>(
    stream: _viaggio,
    builder: (context, viaggio) => StreamBuilder<List<Giorno>>(
      stream: _giorni,
      builder: (context, giorni) => StreamBuilder<List<Tappa>>(
        stream: _tappe,
        builder: (context, tappe) => StreamBuilder<List<Documento>>(
          stream: _documenti,
          builder: (context, documenti) =>
              StreamBuilder<List<OperazioneInCoda>>(
                stream: _coda,
                builder: (context, coda) {
                  final (v, g, t) = (viaggio.data, giorni.data, tappe.data);
                  if (v == null || g == null || t == null) {
                    return Pagina(
                      corpo: Center(
                        child:
                            viaggio.connectionState == ConnectionState.waiting
                            ? const IndicatoreAttivita()
                            : Text(
                                'Questo viaggio non è sul telefono.',
                                style: Testi.corpo.copyWith(
                                  color: Colori.grafite,
                                ),
                              ),
                      ),
                    );
                  }
                  return _pagina(
                    v,
                    g,
                    t,
                    documenti.data ?? const [],
                    coda.data ?? const [],
                  );
                },
              ),
        ),
      ),
    ),
  );

  Widget _pagina(
    Viaggio viaggio,
    List<Giorno> giorni,
    List<Tappa> tappe,
    List<Documento> documenti,
    List<OperazioneInCoda> coda,
  ) {
    final adesso = widget.orologio();
    final oggi = soloData(adesso);
    final domani = oggi.add(const Duration(days: 1));
    final indiceOggi = giorni.indexWhere((g) => g.finestra.data == oggi);
    final giornoOggi = indiceOggi < 0 ? null : giorni[indiceOggi];
    final giornoDomani = giorni
        .where((g) => g.finestra.data == domani)
        .firstOrNull;
    final gruppi = raggruppaPerElenco(documenti, giorni, adesso);
    List<Documento> delGruppo(TipoGruppo tipo) =>
        gruppi.where((g) => g.tipo == tipo).firstOrNull?.documenti ?? const [];
    final vista = _vista == _Vista.domani && giornoDomani == null
        ? _Vista.adesso
        : _vista;
    final luogo = viaggio.destinazione?.nome ?? titoloViaggio(viaggio);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _mettiInTasca(viaggio, giornoOggi, tappe, adesso, luogo);
      _seguiDaFuori(viaggio, giorni, tappe, giornoOggi);
    });

    final Widget contenuto = switch (vista) {
      _Vista.adesso => _VistaAdesso(
        viaggio: viaggio,
        giorni: giorni,
        tappe: tappe,
        giorno: giornoOggi,
        domani: giornoDomani,
        documentoDiAdesso: documentoDiAdesso<Documento>(
          diOggi: delGruppo(TipoGruppo.oggi),
          oraDi: (d) => d.momento,
          adesso: oraDelGiorno(adesso),
        ),
        documentoDiDomani: delGruppo(TipoGruppo.domani).firstOrNull,
        adesso: adesso,
        inCoda: coda.length,
        qui: _qui,
        vicinoA: _qui == null ? null : luogoVicino(_qui!, _luoghi),
        onProposto: _proposto,
      ),
      _Vista.oggi => _VistaGiorno(
        viaggio: viaggio,
        giorni: giorni,
        tappe: tappe,
        giorno: giornoOggi,
        oggi: true,
        adesso: adesso,
      ),
      _Vista.domani => _VistaGiorno(
        viaggio: viaggio,
        giorni: giorni,
        tappe: tappe,
        giorno: giornoDomani,
        oggi: false,
        adesso: adesso,
      ),
    };

    return Pagina(
      sinistra: const SizedBox.shrink(),
      azioni: [
        // La valigia della sezione Viaggi: il biglietto, in «I tuoi viaggi»,
        // è il codice d'invito.
        PulsanteTondo(
          icona: icona(
            ios: CupertinoIcons.briefcase,
            android: Icons.luggage_outlined,
          ),
          etichetta: 'Tutto il viaggio',
          onPressed: () =>
              apri<void>(context, SchermataViaggio(viaggioId: viaggio.id)),
        ),
      ],
      corpo: Builder(
        builder: (context) => ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            MediaQuery.paddingOf(context).top,
            20,
            BarraPrincipale.ingombro + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            _Testata(
              sopra: [
                luogo,
                if (giornoOggi != null)
                  'giorno ${indiceOggi + 1} di ${giorni.length}',
              ].join(' · ').toUpperCase(),
            ).entra(context),
            const SizedBox(height: 16),
            _SceltaVista(
              vista: vista,
              conDomani: giornoDomani != null,
              onCambio: (v) => setState(() => _vista = v),
            ).entra(context, ritardo: Ritmo.passo),
            _SenzaRete(viaggio: viaggio, adesso: adesso),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: movimentoRidotto(context) ? Duration.zero : Ritmo.breve,
              child: KeyedSubtree(key: ValueKey(vista), child: contenuto),
            ),
          ],
        ),
      ),
    );
  }
}

extension on _SchermataAdessoState {
  /// La giornata in tasca (tela, 203–207): quello che c'è qui in cima, sullo
  /// schermo bloccato. Si riscrive a ogni minuto e a ogni cambio; il
  /// telefono la aggiorna solo se è cambiata.
  void _mettiInTasca(
    Viaggio viaggio,
    Giorno? giorno,
    List<Tappa> tappe,
    DateTime adesso,
    String luogo,
  ) {
    final servizi = Servizi.of(context);
    if (giorno == null || viaggio.statoA(adesso) != StatoViaggio.inCorso) {
      unawaited(servizi.fuori.giornata(null));
      return;
    }
    final collocate = tappeDelGiorno(giorno, tappe);
    final tragitti = tragittiDelGiorno([
      for (final c in collocate)
        (
          id: c.tappa.id,
          inizio: c.inizio,
          fine: c.fine,
          saltata: c.tappa.statoTappa == StatoTappa.saltata,
          mezzo: c.tappa.mezzoTappa,
          posto: c.tappa.posto,
        ),
    ]);
    final oggi = soloData(adesso);
    Duration? chiude(Collocata<Tappa> c) {
      final placeId = c.tappa.placeId;
      final orari = placeId == null
          ? null
          : servizi.archivio.orari.orariDi(placeId)?.orari;
      if (orari == null || orari.sempre) return null;
      return aperturaDelGiorno(orari, oggi)
          .where((a) => a.apre <= c.inizio && c.inizio < a.chiude)
          .firstOrNull
          ?.chiude;
    }

    final qui = _qui;
    final vista = giornataInTasca(
      viaggioId: viaggio.id,
      luogo: luogo,
      oggi: oggi,
      adesso: oraDelGiorno(adesso),
      tappe: [
        for (final c in collocate)
          (
            id: c.tappa.id,
            titolo: c.tappa.titolo,
            inizio: c.inizio,
            durata: c.tappa.durata,
            daFare: c.tappa.statoTappa == StatoTappa.daFare,
            fatta: c.tappa.statoTappa == StatoTappa.completata,
            mezzo: c.tappa.mezzoTappa,
            metriDaPrima: tragitti
                .where((x) => x.aId == c.tappa.id)
                .firstOrNull
                ?.metri,
            metriDaQui: qui == null || c.tappa.posto == null
                ? null
                : distanzaInMetri(qui, c.tappa.posto!),
            chiude: chiude(c),
          ),
      ],
    );
    unawaited(servizi.fuori.giornata(vista, luogo: luogo));
  }

  /// Aperta da un pulsante fuori dall'app: «+ Spesa» apre il foglio della
  /// spesa (46), «Qui vicino» la ricerca, «Portami» e «Tutti i passi» la
  /// guida alla tappa.
  void _seguiDaFuori(
    Viaggio viaggio,
    List<Giorno> giorni,
    List<Tappa> tappe,
    Giorno? giorno,
  ) {
    final tocco = widget.daFuori;
    if (tocco == null || _daFuoriFatto) return;
    _daFuoriFatto = true;
    switch (tocco.azione) {
      case AzioneDaFuori.spesa:
        unawaited(
          apriFoglio<void>(context, FoglioSpesaVeloce(viaggio: viaggio)),
        );
      case AzioneDaFuori.vicino:
        unawaited(
          apriQuiVicinoDaAdesso(
            context,
            viaggio: viaggio,
            giorni: giorni,
            tappe: tappe,
            giorno: giorno,
            qui: _qui,
            adesso: widget.orologio(),
          ),
        );
      case AzioneDaFuori.portami || AzioneDaFuori.passi:
        final tappa = tappe.where((t) => t.id == tocco.tappaId).firstOrNull;
        if (tappa == null) return;
        final delGiorno = giorno == null
            ? const <Tappa>[]
            : [for (final c in tappeDelGiorno(giorno, tappe)) c.tappa];
        unawaited(
          portamiAllaTappa(
            context,
            viaggio: viaggio,
            tappa: tappa,
            numero: delGiorno.indexOf(tappa) + 1,
          ),
        );
    }
  }
}

/// «Qui vicino» intorno a dove si è (CR-03; tela, 182). Se il telefono non
/// lo sa ancora lo chiede una volta; senza, lo dice.
Future<void> apriQuiVicinoDaAdesso(
  BuildContext context, {
  required Viaggio viaggio,
  required List<Giorno> giorni,
  required List<Tappa> tappe,
  required Giorno? giorno,
  required Coordinate? qui,
  required DateTime adesso,
}) async {
  final posizione = Servizi.of(context).posizione;
  var dove = qui;
  if (dove == null &&
      await posizione.permesso() == PermessoPosizione.concesso) {
    dove = await posizione.qui();
  }
  if (!context.mounted) return;
  if (dove == null) {
    mostraMessaggio(
      context,
      'Senza la posizione non so che cosa c\'è intorno a te: aprilo da una '
      'tappa, sotto «Info».',
    );
    return;
  }
  final alle = Duration(hours: adesso.hour, minutes: adesso.minute);
  await apri<void>(
    context,
    SchermataQuiVicino(
      viaggio: viaggio,
      giorni: giorni,
      tappe: tappe,
      intorno: dove,
      da: DaDoveVicini.adesso,
      giornoId: giorno?.id,
      ora: alPasso(alle + passoOrario),
    ),
  );
}

/// Il posto e il giorno, e il titolo; senza rete, «Sei offline» accanto.
class _Testata extends StatelessWidget {
  const _Testata({required this.sopra});

  final String sopra;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(sopra, style: Testi.sezione.copyWith(color: Colori.cobalto)),
            const SizedBox(height: 6),
            Semantics(
              header: true,
              child: Text(
                'Adesso',
                style: Testi.titolo.copyWith(color: Colori.inchiostro),
              ),
            ),
          ],
        ),
      ),
      ConLaRete(
        builder: (context, rete) =>
            rete ? const SizedBox.shrink() : const SeiOffline(),
      ),
    ],
  );
}

/// Senza rete lo si dice una volta, con l'età della copia (09, regola 7 e
/// casi limite): quello che si fa parte da solo quando torna.
class _SenzaRete extends StatelessWidget {
  const _SenzaRete({required this.viaggio, required this.adesso});

  final Viaggio viaggio;
  final DateTime adesso;

  @override
  Widget build(BuildContext context) => ConLaRete(
    builder: (context, rete) => AnimatedSize(
      duration: Ritmo.medio,
      curve: Ritmo.curva,
      child: rete
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Avviso(
                icona: icona(
                  ios: CupertinoIcons.wifi_slash,
                  android: Icons.wifi_off,
                ),
                inizio: 'Sei offline.',
                testo:
                    'Stai vedendo la copia sul telefono, aggiornata '
                    '${quantoFa(viaggio.scaricatoIl, adesso)}. Quello che '
                    'fai parte da solo quando torna la rete.',
              ),
            ),
    ),
  );
}

/// Adesso, Oggi, Domani. L'ultimo giorno non c'è un domani.
class _SceltaVista extends StatelessWidget {
  const _SceltaVista({
    required this.vista,
    required this.conDomani,
    required this.onCambio,
  });

  final _Vista vista;
  final bool conDomani;
  final ValueChanged<_Vista> onCambio;

  @override
  Widget build(BuildContext context) {
    Widget voce(String nome, _Vista valore) {
      final scelta = vista == valore;
      return Expanded(
        child: Semantics(
          selected: scelta,
          child: Premibile(
            onTap: () => onCambio(valore),
            scala: 0.96,
            etichetta: nome,
            child: AnimatedContainer(
              duration: Ritmo.breve,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: scelta ? Colori.inchiostro : Colori.bianco,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                nome,
                style: Testi.secondario.copyWith(
                  color: scelta ? Colori.bianco : Colori.ardesia,
                  fontWeight: scelta ? FontWeight.w700 : FontWeight.w600,
                  height: 1,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colori.bianco,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          voce('Adesso', _Vista.adesso),
          const SizedBox(width: 4),
          voce('Oggi', _Vista.oggi),
          if (conDomani) ...[
            const SizedBox(width: 4),
            voce('Domani', _Vista.domani),
          ],
        ],
      ),
    );
  }
}

/// Le tre cose in un colpo d'occhio (09, regola 2), e i due gesti che
/// capitano in giro: una spesa, una tappa.
class _VistaAdesso extends StatelessWidget {
  const _VistaAdesso({
    required this.viaggio,
    required this.giorni,
    required this.tappe,
    required this.giorno,
    required this.domani,
    required this.documentoDiAdesso,
    required this.documentoDiDomani,
    required this.adesso,
    required this.inCoda,
    this.qui,
    this.vicinoA,
    this.onProposto,
  });

  final Viaggio viaggio;
  final List<Giorno> giorni;
  final List<Tappa> tappe;

  /// Il giorno del viaggio che è oggi.
  final Giorno? giorno;
  final Giorno? domani;
  final Documento? documentoDiAdesso;
  final Documento? documentoDiDomani;
  final DateTime adesso;

  /// Quanti gesti fatti senza rete aspettano di partire.
  final int inCoda;

  /// Dove si è, se il telefono lo sa.
  final Coordinate? qui;

  /// Il luogo da raccontare entro 150 metri (CR-01; tela, 187).
  final ({LuogoDaRaccontare luogo, double metri})? vicinoA;
  final ValueChanged<LuogoDaRaccontare>? onProposto;

  /// Le tappe di un giorno in ordine d'orario (04, regola 25).
  List<Tappa> _del(Giorno? g) => g == null
      ? const []
      : [for (final c in tappeDelGiorno(g, tappe)) c.tappa];

  /// «Qui vicino» intorno a dove si è (CR-03; tela, 182).
  Future<void> _apriQuiVicino(BuildContext context) => apriQuiVicinoDaAdesso(
    context,
    viaggio: viaggio,
    giorni: giorni,
    tappe: tappe,
    giorno: giorno,
    qui: qui,
    adesso: adesso,
  );

  /// Una tappa che c'è apre il suo dettaglio (tela, 156); una nuova, il
  /// foglio.
  Future<void> _apriTappa(BuildContext context, {Tappa? tappa}) => tappa != null
      ? apriLaTappa(context, viaggio: viaggio, tappa: tappa)
      : apriFoglio<String>(
          context,
          SchermataTappa(
            viaggio: viaggio,
            giorni: giorni,
            tappe: tappe,
            giornoId: giorno?.id,
          ),
        );

  @override
  Widget build(BuildContext context) {
    final delGiorno = _del(giorno);
    final ore = giorno == null
        ? const <String, Duration>{}
        : {
            for (final c in tappeDelGiorno(giorno!, tappe))
              c.tappa.id: c.inizio,
          };
    final stato = cosaSuccedeAdesso<Tappa>(
      tappe: delGiorno,
      oraDi: (t) => ore[t.id],
      durataDi: (t) => t.durata,
      daFare: (t) => t.statoTappa == StatoTappa.daFare,
      inizioGiornata: giorno?.finestra.inizio ?? Duration.zero,
      adesso: oraDelGiorno(adesso),
    );
    final corrente = stato.corrente;
    final dopo = stato.dopo;
    final delDomani = _del(domani);
    final senzaTappe = corrente == null;
    final oraAdesso = oraDelGiorno(adesso);

    // Fra una tappa e la dopo, il tragitto (CR-07): la pillola sulle righe,
    // e da dove si parte se il telefono non sa dove si è.
    final perId = {for (final t in delGiorno) t.id: t};
    final tragitti = giorno == null
        ? const <Tragitto>[]
        : tragittiDelGiorno([
            for (final c in tappeDelGiorno(giorno!, tappe))
              (
                id: c.tappa.id,
                inizio: c.inizio,
                fine: c.fine,
                saltata: c.tappa.statoTappa == StatoTappa.saltata,
                mezzo: c.tappa.mezzoTappa,
                posto: c.tappa.posto,
              ),
          ]);
    Tragitto? tragittoVerso(Tappa t) =>
        tragitti.where((x) => x.aId == t.id).firstOrNull;

    // Quando partire per la tappa che deve ancora cominciare (CR-05; 09,
    // regole 13 e 14): da dove si è, o dalla tappa prima.
    Partenza? partenza;
    String? da;
    if (corrente != null && stato.puntualita == Puntualita.inArrivo) {
      final t = corrente.tappa;
      final posto = t.posto;
      final prima = tragittoVerso(t);
      double? metri;
      if (qui != null && posto != null) {
        metri = distanzaInMetri(qui!, posto);
        da = 'da dove sei';
      } else if (prima != null) {
        metri = prima.metri;
        da = 'da ${perId[prima.daId]?.titolo ?? 'la tappa prima'}';
      }
      partenza = Partenza(
        inizio: corrente.orario.inizio,
        mezzo: t.mezzoTappa,
        metri: metri,
      );
    }
    final libero = partenza != null && !partenza.imminente(oraAdesso);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (corrente != null && libero) ...[
          _TempoLibero(
            partenza: partenza,
            tappa: corrente.tappa.titolo,
            da: da,
          ).entra(context, ritardo: Ritmo.passo),
          _Etichetta(
            'Prossima · alle ${ora(corrente.orario.inizio)} · fra '
            '${durataBreve(corrente.orario.inizio - oraAdesso)}',
          ),
          _RigaTappa(
            numero: delGiorno.indexOf(corrente.tappa) + 1,
            titolo: corrente.tappa.titolo,
            dettaglio: [
              ora(corrente.orario.inizio),
              if (corrente.tappa.tipoTappa != null)
                nomeTipo(corrente.tappa.tipoTappa!),
              durataBreve(corrente.tappa.durata),
            ].join(' · '),
            mezzo: corrente.tappa.mezzoTappa,
            stima: partenza.tragitto,
            onTap: () => _apriTappa(context, tappa: corrente.tappa),
          ),
        ] else if (corrente != null)
          _TappaDiAdesso(
            viaggio: viaggio,
            adesso: adesso,
            tappa: corrente.tappa,
            orario: corrente.orario,
            puntualita: stato.puntualita!,
            restano: stato.restano,
            finoAlle: stato.finoAlle,
            numero: delGiorno.indexOf(corrente.tappa) + 1,
            partenza: partenza,
            da: da,
            qui: qui,
            onApri: () => _apriTappa(context, tappa: corrente.tappa),
          ).entra(context, ritardo: Ritmo.passo)
        else
          _GiornataSenzaTappe(
            finita: stato.finita,
            onAggiungi: () => _apriTappa(context),
          ).entra(context, ritardo: Ritmo.passo),
        // Un luogo da raccontare, qui vicino (CR-01; tela, 187).
        if (giorno != null && vicinoA != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Builder(
              builder: (context) {
                final v = vicinoA!;
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => onProposto?.call(v.luogo),
                );
                return RigaRaccontamelo(
                  key: ValueKey('racconto-${v.luogo.chiave}'),
                  titolo: seiVicinoA(v.luogo.titolo),
                  sottotitolo: 'Raccontamelo: la storia e tre curiosità',
                  onTap: () => apri<void>(
                    context,
                    SchermataRacconto(
                      viaggioId: viaggio.id,
                      luogo: v.luogo,
                      da: DaDoveRacconto.adesso,
                      metri: v.metri,
                    ),
                  ),
                );
              },
            ),
          ),
        // Caffè, ristoranti e bar intorno (CR-03; tela, 181).
        if (giorno != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: ConLaRete(
              builder: (context, rete) => RigaQuiVicino(
                intorno: 'a te',
                rete: rete,
                onTap: () => _apriQuiVicino(context),
              ),
            ),
          ),
        if (dopo != null) ...[
          _Etichetta(
            stato.traQuanto == null
                ? 'Dopo'
                : 'Dopo · tra ${_traQuanto(stato.traQuanto!)}',
          ),
          _RigaTappa(
            numero: delGiorno.indexOf(dopo.tappa) + 1,
            titolo: dopo.tappa.titolo,
            dettaglio: [
              ora(dopo.orario.inizio),
              if (dopo.tappa.tipoTappa != null) nomeTipo(dopo.tappa.tipoTappa!),
              durataBreve(dopo.tappa.durata),
            ].join(' · '),
            mezzo: dopo.tappa.mezzoTappa,
            stima: tragittoVerso(dopo.tappa)?.stima(),
            onTap: () => _apriTappa(context, tappa: dopo.tappa),
          ),
        ],
        // Una giornata senza niente da fare guarda a domani (tela, 47).
        if (senzaTappe && domani != null && delDomani.isNotEmpty) ...[
          _Etichetta('Domani · ${giornoBreve(domani!.finestra.data)}'),
          _RigaTappa(
            numero: 1,
            titolo: delDomani.first.titolo,
            dettaglio: _riassuntoDelGiorno(domani!, delDomani),
            onTap: () => apri<void>(
              context,
              SchermataGiornata(viaggioId: viaggio.id, giornoId: domani!.id),
            ),
          ),
        ],
        if (!senzaTappe && documentoDiAdesso != null) ...[
          const _Etichetta('Il documento di adesso'),
          RigaDocumento(documento: documentoDiAdesso!),
        ] else if (senzaTappe &&
            (documentoDiAdesso ?? documentoDiDomani) != null) ...[
          _Etichetta(
            documentoDiAdesso != null
                ? 'Il documento di adesso'
                : 'Il documento di domani',
          ),
          RigaDocumento(documento: (documentoDiAdesso ?? documentoDiDomani)!),
        ],
        if (inCoda > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
            child: Row(
              children: [
                Icon(
                  icona(ios: CupertinoIcons.clock, android: Icons.schedule),
                  size: 16,
                  color: Colori.grafite,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    inCoda == 1
                        ? 'Una cosa fatta senza rete aspetta di partire'
                        : '$inCoda cose fatte senza rete aspettano di partire',
                    style: Testi.didascalia.copyWith(color: Colori.grafite),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: PulsanteGrande(
                etichetta: 'Spesa',
                icona: Icons.add_rounded,
                onPressed: () => apriFoglio<void>(
                  context,
                  FoglioSpesaVeloce(viaggio: viaggio),
                ),
              ),
            ),
            if (!senzaTappe) ...[
              const SizedBox(width: 12),
              Expanded(
                child: PulsanteGrande(
                  etichetta: 'Tappa',
                  icona: Icons.add_rounded,
                  secondario: true,
                  onPressed: () => _apriTappa(context),
                ),
              ),
            ],
          ],
        ).entra(context, ritardo: Ritmo.passo * 2),
      ],
    );
  }

  /// `9:00 · e altre 3 tappe, fino alle 16:00`.
  static String _riassuntoDelGiorno(Giorno giorno, List<Tappa> tappe) {
    final orari = tappeDelGiorno(giorno, tappe);
    final altre = tappe.length - 1;
    return [
      ora(orari.first.inizio),
      if (altre == 0)
        'fino alle ${ora(orari.last.fine)}'
      else
        'e ${altre == 1 ? 'un\'altra tappa' : 'altre $altre tappe'}, '
            'fino alle ${ora(orari.last.fine)}',
    ].join(' · ');
  }

  /// `25 minuti`, `un'ora`, `2 ore e 15 minuti`.
  static String _traQuanto(Duration d) {
    String minuti(int m) => m == 1 ? 'un minuto' : '$m minuti';
    final (h, m) = (d.inHours, d.inMinutes % 60);
    if (h == 0) return minuti(m);
    final ore = h == 1 ? 'un\'ora' : '$h ore';
    return m == 0 ? ore : '$ore e ${minuti(m)}';
  }
}

/// La tappa di adesso, sul cobalto: quando, cosa, e i due gesti da un tocco
/// (09, regola 10). Se il programma è indietro non rimprovera: dice da quando
/// era in programma e cosa resta.
///
/// Prima che cominci, quando è ora di partire (CR-05; tela, 178–180): fra
/// quanto, il tragitto da dove si è, «Portami» al posto di «Fatta»; se con il
/// mezzo scelto non si arriva, il più veloce che ci arriva (09, regola 17).
class _TappaDiAdesso extends StatelessWidget {
  const _TappaDiAdesso({
    required this.viaggio,
    required this.adesso,
    required this.tappa,
    required this.orario,
    required this.puntualita,
    required this.restano,
    required this.finoAlle,
    required this.numero,
    required this.onApri,
    this.partenza,
    this.da,
    this.qui,
  });

  final Viaggio viaggio;

  /// L'orologio di «Adesso», per il foglio di «Salta».
  final DateTime adesso;
  final Tappa tappa;
  final Orario orario;
  final Puntualita puntualita;
  final int restano;
  final Duration? finoAlle;

  /// Il suo numero nella giornata, per la guida.
  final int numero;
  final VoidCallback onApri;

  /// Quando partire, se deve ancora cominciare; `null` se è già il suo
  /// orario.
  final Partenza? partenza;

  /// Da dove si parte: «da dove sei», «da Livraria Lello».
  final String? da;

  /// Dove si è, per «Come ci vai?».
  final Coordinate? qui;

  @override
  Widget build(BuildContext context) {
    final p = partenza;
    final oraAdesso = oraDelGiorno(adesso);
    final alle = ora(orario.inizio);
    final quando = switch (puntualita) {
      Puntualita.inArrivo when p != null && p.giaQui =>
        'Alle $alle · fra ${durataBreve(orario.inizio - oraAdesso)}',
      Puntualita.inArrivo when p != null && p.fra(oraAdesso) > Duration.zero =>
        'Parti fra ${durataBreve(p.fra(oraAdesso))} · alle $alle',
      Puntualita.inArrivo when p != null => 'È ora di partire · alle $alle',
      Puntualita.inCorso => 'Ora · ${ora(orario.inizio)}–${ora(orario.fine)}',
      Puntualita.inArrivo => 'Alle ${ora(orario.inizio)}–${ora(orario.fine)}',
      Puntualita.indietro => 'In programma dalle ${ora(orario.inizio)}',
    }.toUpperCase();
    // Da partire: il tragitto al posto del dettaglio, e «Portami».
    final daPartire = p != null && !p.giaQui;
    final dettaglio = [
      if (tappa.tipoTappa != null) nomeTipo(tappa.tipoTappa!),
      durataBreve(tappa.durata),
      if (tappa.luogoNome?.trim().isNotEmpty ?? false) tappa.luogoNome!.trim(),
    ].join(' · ');
    final bianco = Colori.bianco.withValues(alpha: 0.9);
    Future<void> segna(StatoTappa stato) =>
        segnaLaTappa(context, viaggio: viaggio, tappa: tappa, stato: stato);
    final piuVeloce = p?.piuVeloce(oraAdesso);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: Colori.cobalto,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Premibile(
            onTap: onApri,
            scala: 0.98,
            etichetta: 'Apri ${tappa.titolo}',
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    quando,
                    style: Testi.sezione.copyWith(
                      color: Colori.bianco.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tappa.titolo,
                    style: Testi.titoloScheda.copyWith(
                      color: Colori.bianco,
                      fontSize: 24,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (p != null && p.giaQui)
                    Text(
                      'Sei già qui',
                      style: Testi.secondario.copyWith(color: bianco),
                    )
                  else if (daPartire && p.mezzo != null)
                    _TragittoDaQui(partenza: p, da: da)
                  else
                    Text(
                      dettaglio,
                      style: Testi.secondario.copyWith(color: bianco),
                    ),
                  if (puntualita == Puntualita.indietro &&
                      finoAlle != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      restano == 1
                          ? 'È l\'ultima di oggi.'
                          : 'Restano $restano tappe oggi, fino alle '
                                '${ora(finoAlle!)}.',
                      style: Testi.didascalia.copyWith(
                        color: Colori.bianco.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Senza mezzo: «Come ci vai?» (tela, 180).
          if (daPartire && p.mezzo == null) ...[
            const SizedBox(height: 10),
            _ComeCiVai(viaggio: viaggio, tappa: tappa, da: da, metri: p.metri),
          ],
          if (piuVeloce != null) ...[
            const SizedBox(height: 14),
            _PiuVeloce(
              viaggio: viaggio,
              tappa: tappa,
              partenza: p!,
              mezzo: piuVeloce,
              adesso: oraAdesso,
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: daPartire
                    ? _GestoTappa(
                        etichetta: 'Portami',
                        pieno: true,
                        icona: Icons.navigation_rounded,
                        colore: Colori.cobalto,
                        onTap: () => _portami(context, p),
                      )
                    : _GestoTappa(
                        etichetta: 'Fatta',
                        pieno: true,
                        onTap: () => segna(StatoTappa.completata),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _GestoTappa(
                  etichetta: 'Salta',
                  pieno: false,
                  // Chiede se rimandarla o saltarla e basta (tela, 152).
                  onTap: () => saltaLaTappa(
                    context,
                    viaggio: viaggio,
                    tappa: tappa,
                    adesso: adesso,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// «Portami» da «Adesso»: la guida, come dalla tappa; si conta
  /// `partito_da_adesso` (07), con il mezzo e se era già ora.
  Future<void> _portami(BuildContext context, Partenza p) async {
    final servizi = Servizi.of(context);
    unawaited(
      servizi.misurazione
          .registra(Eventi.partitoDaAdesso, {
            'viaggio_id': viaggio.id,
            'mezzo': p.mezzo?.codice ?? 'nessuno',
            'in_ritardo': p.nonArrivi(oraDelGiorno(adesso)),
          })
          .then((_) => servizi.misurazione.invia()),
    );
    await portamiAllaTappa(
      context,
      viaggio: viaggio,
      tappa: tappa,
      numero: numero,
    );
  }
}

/// «25 min a piedi da dove sei», con l'icona del mezzo.
class _TragittoDaQui extends StatelessWidget {
  const _TragittoDaQui({required this.partenza, this.da});

  final Partenza partenza;
  final String? da;

  @override
  Widget build(BuildContext context) {
    final mezzo = partenza.mezzo!;
    final tragitto = partenza.tragitto;
    final bianco = Colori.bianco.withValues(alpha: 0.9);
    return Row(
      children: [
        Icon(iconaMezzo(mezzo), size: 18, color: bianco),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            [
              if (tragitto != null)
                '${durataBreve(tragitto)} ${mezzoInFrase(mezzo)}'
              else
                nomeMezzo(mezzo),
              if (tragitto != null && da != null) ' $da',
            ].join(),
            style: Testi.secondario.copyWith(color: bianco),
          ),
        ),
      ],
    );
  }
}

/// «Come ci vai?» sul cobalto, quando la tappa non ha un mezzo (tela, 180):
/// i sei mezzi, e quello scelto resta nella tappa per tutti. Vuole la rete,
/// come cambiare una tappa: senza è spento, e lo dice.
class _ComeCiVai extends StatelessWidget {
  const _ComeCiVai({
    required this.viaggio,
    required this.tappa,
    this.da,
    this.metri,
  });

  final Viaggio viaggio;
  final Tappa tappa;
  final String? da;
  final double? metri;

  Future<void> _scegli(BuildContext context) async {
    final scelto = await apriFoglio<Mezzo>(
      context,
      FoglioMezzoDellaGuida(
        a: tappa.titolo,
        scelto: null,
        metri: metri,
        da: da,
      ),
    );
    if (scelto == null || !context.mounted) return;
    final servizi = Servizi.of(context);
    if (!await scriviIlMezzo(context, tappa, scelto)) return;
    unawaited(
      registraIlMezzo(
        servizi,
        viaggioId: viaggio.id,
        mezzo: scelto,
        prima: null,
        da: DaDove.adesso,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ConLaRete(
    builder: (context, rete) => Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _Gettone(
          etichetta: 'Come ci vai?',
          onTap: rete ? () => _scegli(context) : null,
        ),
        Text(
          [?da, if (!rete) 'senza rete non si sceglie'].join(' · '),
          style: Testi.didascalia.copyWith(
            color: Colori.bianco.withValues(alpha: 0.85),
          ),
        ),
      ],
    ),
  );
}

/// Con il mezzo scelto non si arriva in tempo: il più veloce che ci arriva,
/// da cambiare con un tocco (tela, 179). Non cambia niente da solo.
class _PiuVeloce extends StatelessWidget {
  const _PiuVeloce({
    required this.viaggio,
    required this.tappa,
    required this.partenza,
    required this.mezzo,
    required this.adesso,
  });

  final Viaggio viaggio;
  final Tappa tappa;
  final Partenza partenza;
  final Mezzo mezzo;
  final Duration adesso;

  Future<void> _cambia(BuildContext context) async {
    final servizi = Servizi.of(context);
    if (!await scriviIlMezzo(context, tappa, mezzo)) return;
    unawaited(
      registraIlMezzo(
        servizi,
        viaggioId: viaggio.id,
        mezzo: mezzo,
        prima: partenza.mezzo,
        da: DaDove.adesso,
        nonCiStava: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final arrivo = partenza.arrivo(adesso)!;
    final conQuesto = adesso + mezzo.stima(partenza.metri!);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: Colori.bianco.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ConLaRete(
        builder: (context, rete) => Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text:
                          '${nomeMezzo(partenza.mezzo!)} arrivi alle '
                          '${ora(arrivo)}.\n',
                    ),
                    TextSpan(
                      text:
                          '${nomeMezzo(mezzo)} ci sei alle '
                          '${ora(conQuesto)}.',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (!rete)
                      const TextSpan(
                        text: '\nSenza rete il mezzo non si cambia.',
                      ),
                  ],
                ),
                style: Testi.secondario.copyWith(color: Colori.bianco),
              ),
            ),
            const SizedBox(width: 12),
            _Gettone(
              etichetta: 'Vai ${mezzoInFrase(mezzo)}',
              icona: iconaMezzo(mezzo),
              onTap: rete ? () => _cambia(context) : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// Un gettone bianco sul cobalto; spento, mezzo trasparente.
class _Gettone extends StatelessWidget {
  const _Gettone({required this.etichetta, this.icona, this.onTap});

  final String etichetta;
  final IconData? icona;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    child: Premibile(
      onTap: onTap,
      scala: 0.95,
      etichetta: etichetta,
      child: Opacity(
        opacity: onTap == null ? 0.5 : 1,
        child: Container(
          height: 40,
          padding: EdgeInsets.fromLTRB(icona == null ? 14 : 10, 0, 14, 0),
          decoration: BoxDecoration(
            color: Colori.bianco,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icona != null) ...[
                Icon(icona, size: 18, color: Colori.cobalto),
                const SizedBox(width: 6),
              ],
              Text(
                etichetta,
                style: Testi.evidenza.copyWith(
                  color: Colori.cobalto,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Prima che sia ora di partire, in cima il tempo libero (tela, 177): fino a
/// quando, e per dove si parte dopo. Bianco: il cobalto è per quello che si
/// fa adesso.
class _TempoLibero extends StatelessWidget {
  const _TempoLibero({required this.partenza, required this.tappa, this.da});

  final Partenza partenza;
  final String tappa;
  final String? da;

  @override
  Widget build(BuildContext context) {
    final mezzo = partenza.mezzo;
    final tragitto = partenza.tragitto;
    final poi = partenza.giaQui
        ? 'Poi tocca a $tappa, e sei già lì.'
        : mezzo != null && tragitto != null
        ? 'Poi parti per $tappa: ${durataBreve(tragitto)} '
              '${mezzoInFrase(mezzo)}${da == null ? '' : ' $da'}.'
        : 'Poi parti per $tappa, alle ${ora(partenza.alle)}.';
    return Pannello(
      raggio: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icona(ios: CupertinoIcons.clock, android: Icons.schedule),
                size: 16,
                color: Colori.cobalto,
              ),
              const SizedBox(width: 8),
              Text(
                'TEMPO LIBERO',
                style: Testi.sezione.copyWith(color: Colori.cobalto),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Fino alle ${ora(partenza.alle)}',
            style: Testi.titoli(
              26,
              altezza: 1.15,
            ).copyWith(color: Colori.inchiostro),
          ),
          const SizedBox(height: 6),
          Text(poi, style: Testi.corpo.copyWith(color: Colori.ardesia)),
        ],
      ),
    );
  }
}

/// «Fatta», bianco con il testo verde e la spunta; «Salta», solo il bordo.
class _GestoTappa extends StatelessWidget {
  const _GestoTappa({
    required this.etichetta,
    required this.pieno,
    required this.onTap,
    this.icona = Icons.check_rounded,
    this.colore = Colori.verde,
  });

  final String etichetta;
  final bool pieno;
  final VoidCallback onTap;

  /// L'icona e il colore del gesto pieno: la spunta verde di «Fatta», la
  /// freccia cobalto di «Portami».
  final IconData icona;
  final Color colore;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Premibile(
      onTap: onTap,
      scala: 0.95,
      etichetta: etichetta,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: pieno ? Colori.bianco : null,
          borderRadius: BorderRadius.circular(16),
          border: pieno
              ? null
              : Border.all(
                  color: Colori.bianco.withValues(alpha: 0.6),
                  width: 2,
                ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (pieno) ...[
              Icon(icona, size: 22, color: colore),
              const SizedBox(width: 8),
            ],
            Text(
              etichetta,
              style: Testi.pulsante.copyWith(
                color: pieno ? colore : Colori.bianco,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Oggi senza niente da fare: libera, o già tutta segnata. Non sembra rotta
/// (09, casi limite): lo dice, e lascia aggiungere una tappa anche senza rete.
class _GiornataSenzaTappe extends StatelessWidget {
  const _GiornataSenzaTappe({required this.finita, required this.onAggiungi});

  final bool finita;
  final VoidCallback onAggiungi;

  @override
  Widget build(BuildContext context) => Pannello(
    raggio: 24,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: finita
                    ? Colori.verde.withValues(alpha: 0.12)
                    : Colori.crema,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                finita
                    ? Icons.check_rounded
                    : icona(
                        ios: CupertinoIcons.sun_max,
                        android: Icons.wb_sunny_outlined,
                      ),
                size: 22,
                color: finita ? Colori.verde : Colori.ocra,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                finita ? 'Per oggi è tutto' : 'Oggi niente in programma',
                style: Testi.titoli(
                  20,
                  altezza: 1.2,
                ).copyWith(color: Colori.inchiostro),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          finita
              ? 'Le tappe di oggi sono tutte segnate. Se ti viene un\'idea, '
                    'aggiungila: entra anche senza rete.'
              : 'Una giornata libera. Se ti viene un\'idea, aggiungila: entra '
                    'anche senza rete.',
          style: Testi.corpo.copyWith(color: Colori.ardesia),
        ),
        const SizedBox(height: 14),
        PulsanteGrande(
          etichetta: 'Aggiungi una tappa',
          icona: Icons.add_rounded,
          secondario: true,
          onPressed: onAggiungi,
        ),
      ],
    ),
  );
}

/// L'etichetta piccola sopra una riga: «DOPO · TRA 25 MINUTI».
class _Etichetta extends StatelessWidget {
  const _Etichetta(this.testo);

  final String testo;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
    child: Text(
      testo.toUpperCase(),
      style: Testi.sezione.copyWith(color: Colori.grafite),
    ),
  );
}

/// Una tappa in una riga: il suo numero nella giornata, il titolo, quando.
class _RigaTappa extends StatelessWidget {
  const _RigaTappa({
    required this.numero,
    required this.titolo,
    required this.dettaglio,
    required this.onTap,
    this.mezzo,
    this.stima,
  });

  final int numero;
  final String titolo;
  final String dettaglio;
  final VoidCallback onTap;

  /// Come ci si arriva e quanto ci vuole: la pillola del tragitto (tela,
  /// 177). Senza tutti e due, niente.
  final Mezzo? mezzo;
  final Duration? stima;

  @override
  Widget build(BuildContext context) => Premibile(
    onTap: onTap,
    scala: 0.98,
    etichetta: [
      '$titolo, $dettaglio',
      if (mezzo != null && stima != null)
        '${durataBreve(stima!)} ${mezzoInFrase(mezzo!)}',
    ].join(', '),
    child: ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colori.bianco,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Colori.inchiostro,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$numero',
                style: Testi.titoli(
                  14,
                  spaziatura: 0,
                  altezza: 1,
                ).copyWith(color: Colori.bianco),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titolo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Testi.evidenza.copyWith(color: Colori.inchiostro),
                  ),
                  Text(
                    dettaglio,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Testi.didascalia.copyWith(color: Colori.grafite),
                  ),
                ],
              ),
            ),
            if (mezzo != null && stima != null) ...[
              const SizedBox(width: 8),
              Container(
                height: 28,
                padding: const EdgeInsets.fromLTRB(8, 0, 10, 0),
                decoration: BoxDecoration(
                  color: Colori.cobalto.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(iconaMezzo(mezzo), size: 15, color: Colori.cobalto),
                    const SizedBox(width: 4),
                    Text(
                      durataBreve(stima!),
                      style: Testi.didascalia.copyWith(
                        color: Colori.cobalto,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
            ],
            Icon(
              icona(
                ios: CupertinoIcons.chevron_right,
                android: Icons.chevron_right,
              ),
              size: 16,
              color: Colori.grafite,
            ),
          ],
        ),
      ),
    ),
  );
}

/// «Oggi» e «Domani»: la giornata come percorso, da segnare con un tocco come
/// nella giornata (tela, 7), e la strada per aprirla per intero.
class _VistaGiorno extends StatelessWidget {
  const _VistaGiorno({
    required this.viaggio,
    required this.giorni,
    required this.tappe,
    required this.giorno,
    required this.oggi,
    required this.adesso,
  });

  final Viaggio viaggio;
  final List<Giorno> giorni;
  final List<Tappa> tappe;
  final Giorno? giorno;
  final bool oggi;

  /// L'orologio di «Adesso», per il foglio di «Salta».
  final DateTime adesso;

  @override
  Widget build(BuildContext context) {
    final g = giorno;
    if (g == null) {
      return Pannello(
        child: Text(
          'Oggi non è un giorno del viaggio.',
          style: Testi.corpo.copyWith(color: Colori.grafite),
        ),
      );
    }
    final collocate = tappeDelGiorno(g, tappe);
    final delGiorno = [for (final c in collocate) c.tappa];
    final orari = [for (final c in collocate) (inizio: c.inizio, fine: c.fine)];
    final prossima = oggi
        ? delGiorno.where((t) => t.statoTappa == StatoTappa.daFare).firstOrNull
        : null;
    Future<void> segna(Tappa t, StatoTappa stato) =>
        segnaLaTappa(context, viaggio: viaggio, tappa: t, stato: stato);
    Future<void> apriTappa(Tappa t) =>
        apriLaTappa(context, viaggio: viaggio, tappa: t);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
          child: Text(
            nomeDelGiorno(g.finestra.data),
            style: Testi.titoloSezione.copyWith(color: Colori.inchiostro),
          ),
        ),
        if (delGiorno.isEmpty)
          Pannello(
            child: Text(
              oggi
                  ? 'Oggi niente in programma: una giornata libera.'
                  : 'Domani niente in programma: una giornata libera.',
              style: Testi.corpo.copyWith(color: Colori.grafite),
            ),
          )
        else
          PercorsoTappe(
            punti: [
              for (final (i, t) in delGiorno.indexed)
                PuntoPercorso(
                  titolo: t.titolo,
                  dettaglio: [
                    ora(orari[i].inizio),
                    if (t.tipoTappa != null) nomeTipo(t.tipoTappa!),
                    durataBreve(t.durata),
                    if (t.statoTappa == StatoTappa.completata) 'fatta',
                    if (t.statoTappa == StatoTappa.saltata) 'saltata',
                  ].join(' · '),
                  aspetto: switch (t.statoTappa) {
                    StatoTappa.completata => AspettoPunto.completata,
                    StatoTappa.saltata => AspettoPunto.saltata,
                    StatoTappa.daFare when t.id == prossima?.id =>
                      AspettoPunto.prossima,
                    StatoTappa.daFare => AspettoPunto.daFare,
                  },
                  capsula: t.id == prossima?.id ? 'Adesso' : null,
                  etichetta: '${i + 1}, ${t.titolo}',
                  onApri: () => apriTappa(t),
                  onTocca: () => segna(
                    t,
                    t.statoTappa == StatoTappa.daFare
                        ? StatoTappa.completata
                        : StatoTappa.daFare,
                  ),
                  suggerimentoTocca: t.statoTappa == StatoTappa.daFare
                      ? 'segnarla fatta'
                      : 'riportarla da fare',
                  onTieni: () => t.statoTappa == StatoTappa.saltata
                      ? segna(t, StatoTappa.daFare)
                      : saltaLaTappa(
                          context,
                          viaggio: viaggio,
                          tappa: t,
                          adesso: adesso,
                        ),
                  suggerimentoTieni: t.statoTappa == StatoTappa.saltata
                      ? 'riportarla da fare'
                      : 'saltarla',
                ),
            ],
          ),
        const SizedBox(height: 16),
        PulsanteGrande(
          etichetta: 'La giornata intera',
          secondario: true,
          onPressed: () => apri<void>(
            context,
            SchermataGiornata(viaggioId: viaggio.id, giornoId: g.id),
          ),
        ),
      ],
    );
  }
}

/// Una spesa da «adesso»: un tocco e l'importo (09, regola 9; tela, 46). La
/// valuta della persona, oggi, pagata da lei per tutti quelli che sono nel
/// viaggio: il resto è già scelto, e si cambia dopo dalle spese. Si registra
/// anche senza rete.
class FoglioSpesaVeloce extends StatelessWidget {
  const FoglioSpesaVeloce({super.key, required this.viaggio});

  final Viaggio viaggio;

  @override
  Widget build(BuildContext context) => ConConto(
    viaggioId: viaggio.id,
    builder: (context, conto) => conto == null
        ? const SizedBox(
            height: 240,
            child: Center(child: IndicatoreAttivita()),
          )
        : _FoglioSpesaVeloce(viaggio: viaggio, conto: conto),
  );
}

class _FoglioSpesaVeloce extends StatefulWidget {
  const _FoglioSpesaVeloce({required this.viaggio, required this.conto});

  final Viaggio viaggio;
  final ContoViaggio conto;

  @override
  State<_FoglioSpesaVeloce> createState() => _FoglioSpesaVeloceState();
}

class _FoglioSpesaVeloceState extends State<_FoglioSpesaVeloce> {
  String _testo = '';
  bool _inCorso = false;

  String get _valuta => widget.conto.mia;
  int get _decimali => valutaDi(_valuta).decimali;
  int? get _centesimi => leggiImporto(_testo, decimali: _decimali);

  void _premi(String tasto) {
    final nuovo = conIlTasto(_testo, tasto, decimali: _decimali);
    if (nuovo == _testo) return;
    HapticFeedback.selectionClick();
    setState(() => _testo = nuovo);
  }

  Future<void> _registra() async {
    final centesimi = _centesimi;
    if (centesimi == null) return;
    final conto = widget.conto;
    setState(() => _inCorso = true);
    try {
      await registraLaSpesa(
        context,
        viaggio: widget.viaggio,
        centesimi: centesimi,
        valuta: _valuta,
        data: soloData(DateTime.now()),
        pagante: conto.diviso ? conto.io : null,
        quote: conto.diviso ? partiUguali(centesimi, conto.attivi) : const {},
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _inCorso = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final conto = widget.conto;
    final persone = conto.attivi.length;
    final gia = [
      'In ${nomeCortoValuta(_valuta).toLowerCase()}',
      'oggi',
      if (conto.diviso)
        persone == 2
            ? 'pagata da te per tutti e due'
            : 'pagata da te per tutti e $persone',
    ];
    final scritto = _testo.isEmpty ? '0' : _testo;
    final tasti = [
      for (var i = 1; i <= 9; i++) '$i',
      tastoVirgola,
      '0',
      tastoCancella,
    ];
    return Foglio(
      titolo: 'Una spesa',
      inBasso: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PulsanteGrande(
            etichetta: 'Registra',
            inCorso: _inCorso,
            onPressed: _centesimi == null ? null : _registra,
          ),
          const SizedBox(height: 10),
          Text(
            'Anche senza rete. Descrizione, valuta e per chi si cambiano '
            'dopo, dalle spese.',
            textAlign: TextAlign.center,
            style: Testi.didascalia.copyWith(color: Colori.grafite),
          ),
        ],
      ),
      children: [
        Text(
          '${gia.join(', ')}: il resto è già scelto.',
          style: Testi.secondario.copyWith(color: Colori.grafite),
        ),
        const SizedBox(height: 12),
        Semantics(
          liveRegion: true,
          label: _centesimi == null
              ? 'Nessun importo'
              : scriviImporto(_centesimi!, _valuta),
          child: ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      scritto,
                      style: Testi.titoli(52, spaziatura: 0, altezza: 1.1)
                          .copyWith(
                            color: _testo.isEmpty
                                ? Colori.piombo
                                : Colori.inchiostro,
                          ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  simboloValuta(_valuta),
                  style: Testi.titoloSezione.copyWith(
                    color: Colori.grafite,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 2,
          children: [
            for (final tasto in tasti)
              _Tasto(
                tasto: tasto,
                spento: tasto == tastoVirgola && _decimali == 0,
                onTap: () => _premi(tasto),
              ),
          ],
        ),
      ],
    );
  }
}

/// Un tasto del tastierino.
class _Tasto extends StatelessWidget {
  const _Tasto({
    required this.tasto,
    required this.spento,
    required this.onTap,
  });

  final String tasto;
  final bool spento;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final etichetta = switch (tasto) {
      tastoCancella => 'Cancella',
      tastoVirgola => 'Virgola',
      _ => tasto,
    };
    return Opacity(
      opacity: spento ? 0.3 : 1,
      child: Premibile(
        onTap: spento ? null : onTap,
        scala: 0.94,
        etichetta: etichetta,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colori.foschia,
            borderRadius: BorderRadius.circular(16),
          ),
          child: tasto == tastoCancella
              ? Icon(
                  icona(
                    ios: CupertinoIcons.delete_left,
                    android: Icons.backspace_outlined,
                  ),
                  size: 22,
                  color: Colori.inchiostro,
                )
              : Text(
                  tasto,
                  style: Testi.titoli(
                    22,
                    spaziatura: 0,
                    altezza: 1,
                    peso: 600,
                  ).copyWith(color: Colori.inchiostro),
                ),
        ),
      ),
    );
  }
}

/// Due viaggi in corso: quale apri (09, casi limite; tela, 49). La scelta vale
/// fino a sera; domani si richiede.
class SchermataDueViaggi extends StatelessWidget with ConLaBarra {
  const SchermataDueViaggi({
    super.key,
    required this.viaggi,
    this.orologio = DateTime.now,
  });

  final List<ViaggioInElenco> viaggi;
  final DateTime Function() orologio;

  Future<void> _scegli(BuildContext context, String viaggioId) async {
    await Servizi.of(context).archivio
        .scegliViaggioDiOggi(viaggioId, orologio());
    if (!context.mounted) return;
    await Navigator.of(context).pushReplacement(
      rotta<void>(SchermataAdesso(viaggioId: viaggioId, orologio: orologio)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final oggi = orologio();
    return Pagina(
      corpo: Builder(
        builder: (context) => ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            MediaQuery.paddingOf(context).top,
            20,
            MediaQuery.paddingOf(context).bottom + 32,
          ),
          children: [
            TitoloPagina(
              viaggi.length == 2
                  ? 'Due viaggi in corso'
                  : '${viaggi.length} viaggi in corso',
              sottotitolo:
                  'Quale apri? La scelta vale fino a stasera: domani te lo '
                  'richiediamo.',
            ).entra(context),
            for (final (i, v) in viaggi.indexed) ...[
              if (i > 0) const SizedBox(height: 14),
              _BigliettoInCorso(
                dati: v,
                oggi: oggi,
                colore: i == 0 ? Colori.cobalto : Colori.inchiostro,
                onTap: () => _scegli(context, v.viaggio.id),
              ).entra(context, ritardo: Ritmo.passo * (i + 1)),
            ],
            const SizedBox(height: 16),
            Text(
              'Gli altri viaggi restano in «Viaggi».',
              textAlign: TextAlign.center,
              style: Testi.didascalia.copyWith(color: Colori.grafite),
            ),
          ],
        ),
      ),
    );
  }
}

/// Un viaggio in corso fra cui scegliere: quante tappe ha oggi, e quanti
/// siete.
class _BigliettoInCorso extends StatelessWidget {
  const _BigliettoInCorso({
    required this.dati,
    required this.oggi,
    required this.colore,
    required this.onTap,
  });

  final ViaggioInElenco dati;
  final DateTime oggi;
  final Color colore;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final v = dati.viaggio;
    final archivio = Servizi.of(context).archivio;
    return StreamBuilder<List<Giorno>>(
      stream: archivio.osservaGiorni(v.id),
      builder: (context, giorni) => StreamBuilder<List<Tappa>>(
        stream: archivio.osservaTappe(v.id),
        builder: (context, tappe) {
          final giorno = (giorni.data ?? const <Giorno>[])
              .where((g) => g.finestra.data == soloData(oggi))
              .firstOrNull;
          final diOggi = [
            for (final t in tappe.data ?? const <Tappa>[])
              if (giorno != null && t.giornoId == giorno.id) t,
          ].length;
          final (inizio, fine) = (v.inizio, v.fine);
          final persone = dati.persone.length;
          return Biglietto(
            codice: codiceViaggio(v),
            nome: titoloViaggio(v),
            sinistra: descrizioneStato(StatoViaggio.inCorso).toUpperCase(),
            destra: inizio != null && fine != null
                ? 'GIORNO ${giorniDiCalendario(inizio, oggi)} '
                      'DI ${giorniDiCalendario(inizio, fine)}'
                : null,
            colore: colore,
            campi: [
              CampoMatrice('Oggi', quanti(diOggi, 'tappa', 'tappe')),
              CampoMatrice('Persone', '$persone'),
            ],
            onTap: onTap,
            etichetta: [
              titoloViaggio(v),
              'oggi ${quanti(diOggi, 'tappa', 'tappe')}',
              quanti(persone, 'persona', 'persone'),
            ].join(', '),
          );
        },
      ),
    );
  }
}
