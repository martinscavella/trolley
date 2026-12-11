import 'dart:async';

import 'package:adaptive_platform_ui/adaptive_platform_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'aspetto/elementi.dart';
import 'aspetto/movimento.dart';
import 'aspetto/piattaforma.dart';
import 'aspetto/tema.dart';
import 'dati/database.dart';
import 'dati/destinazioni.dart';
import 'dati/errori.dart';
import 'dati/in_tasca.dart';
import 'dati/lettura.dart';
import 'dati/sul_posto.dart';
import 'dominio/adesso.dart';
import 'dominio/notifiche.dart';
import 'dominio/stato_viaggio.dart';
import 'misurazione/misurazione.dart';
import 'schermate/accesso.dart';
import 'schermate/adesso.dart';
import 'schermate/benvenuto.dart';
import 'schermate/notifiche.dart';
import 'schermate/nuovo_profilo.dart';
import 'schermate/sezioni.dart';
import 'schermate/viaggio.dart';
import 'servizi.dart';

enum _Fase { caricamento, accesso, profilo, pronto, errore }

/// Da dove è arrivato un codice d'invito. Finisce negli eventi: serve a sapere
/// quanto lavora il link e quanto il codice digitato.
enum ViaInvito { link, codice }

class TrolleyApp extends StatefulWidget {
  const TrolleyApp({super.key});

  @override
  State<TrolleyApp> createState() => _TrolleyAppState();
}

class _TrolleyAppState extends State<TrolleyApp> with WidgetsBindingObserver {
  final _navigatore = GlobalKey<NavigatorState>();

  late Servizi _servizi;
  StreamSubscription<AuthState>? _accesso;
  StreamSubscription<String>? _codici;
  StreamSubscription<DovePorta>? _toccate;
  StreamSubscription<void>? _gestiDaFuori;
  StreamSubscription<ToccoDaFuori>? _daFuori;
  bool _avviato = false;

  _Fase _fase = _Fase.caricamento;

  /// L'avvio animato si vede tutto, una volta per ogni apertura da spenta:
  /// fino alla fine resta la schermata d'avvio, anche se la fase è già decisa.
  bool _avvioFinito = false;

  /// Un invito arrivato prima che la persona potesse entrare: si tiene finché
  /// non ha un accesso e un profilo, poi si apre da solo.
  (String, ViaInvito)? _invitoInAttesa;
  bool _invitoInCorso = false;

  /// Una notifica toccata prima che la persona fosse dentro: si apre appena
  /// entra.
  DovePorta? _notificaInAttesa;

  /// Un pulsante fuori dall'app toccato prima che la persona fosse dentro.
  ToccoDaFuori? _toccoInAttesa;

  static const _chiaveIngressoCompletato = 'primo_ingresso_completato';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _servizi = Servizi.of(context);
    if (_avviato) return;
    _avviato = true;
    _accesso = _servizi.supabase.auth.onAuthStateChange.listen(
      (_) => _valutaFase(),
    );
    _codici = _servizi.ingresso.codici.listen(
      (codice) => _riceviInvito(codice, ViaInvito.link),
    );
    _toccate = _servizi.promemoria.toccate.listen(_apriNotifica);
    // Fuori dall'app (tela, 203–210): i gesti dallo schermo bloccato vanno
    // nella coda appena l'app gira, e i pulsanti la aprono al loro posto.
    _gestiDaFuori = _servizi.fuori.telefono.gestiArrivati.listen(
      (_) => unawaited(_svuotaDaFuori()),
    );
    _daFuori = _servizi.fuori.telefono.tocchi.listen(_apriDaFuori);
    WidgetsBinding.instance.addObserver(this);
    // Non si aspetta il primo evento dell'accesso per uscire dal caricamento.
    unawaited(_valutaFase());
  }

  @override
  void dispose() {
    _accesso?.cancel();
    _codici?.cancel();
    _toccate?.cancel();
    _gestiDaFuori?.cancel();
    _daFuori?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _valutaFase() async {
    if (_servizi.supabase.auth.currentSession == null) {
      _cambiaFase(_Fase.accesso);
      // Chi è uscito non riceve i promemoria dei suoi viaggi.
      unawaited(_servizi.promemoria.ripianifica().catchError((_) {}));
      return;
    }
    var profilo = await _servizi.archivio.profiloLocale();
    if (profilo == null) {
      try {
        profilo = await _servizi.archivio.scaricaProfilo();
      } on ErroreTrolley {
        _cambiaFase(_Fase.errore);
        return;
      }
    }
    if (profilo == null) {
      _cambiaFase(_Fase.profilo);
      return;
    }
    await _entra();
  }

  Future<void> _entra() async {
    _cambiaFase(_Fase.pronto);
    await _servizi.db
        .into(_servizi.db.impostazioni)
        .insertOnConflictUpdate(
          ImpostazioniCompanion.insert(
            chiave: _chiaveIngressoCompletato,
            valore: DateTime.now().toUtc().toIso8601String(),
          ),
        );
    unawaited(_servizi.misurazione.invia());
    // Se c'è la parte pubblica per questa persona: la barra lo ricorda, e
    // mostra Community (5.3). Senza rete resta quello che si sapeva.
    unawaited(_servizi.partePubblica.stato().then((_) {}, onError: (_) {}));
    // I promemoria seguono la copia da qui in poi (14-notifiche.md).
    unawaited(_servizi.promemoria.avvia().catchError((_) {}));
    // La copia la aggiorna l'elenco dei viaggi, che compare adesso.
    if (_invitoInAttesa != null) await _apriInvito();
    if (_notificaInAttesa case final dove?) _apriNotifica(dove);
    unawaited(_svuotaDaFuori());
    if (_toccoInAttesa case final tocco?) _apriDaFuori(tocco);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState stato) {
    if (stato == AppLifecycleState.resumed && _fase == _Fase.pronto) {
      unawaited(_svuotaDaFuori());
    }
  }

  /// «Fatta» e «Salta» toccati sullo schermo bloccato: nella coda, all'ora in
  /// cui sono stati fatti; e dove si era conta per essere sul posto.
  Future<void> _svuotaDaFuori() async {
    if (_fase != _Fase.pronto) return;
    try {
      final messi = await _servizi.fuori.svuota(
        archivio: _servizi.archivio,
        sulPosto: (viaggio, qui) => controllaSulPosto(
          viaggio: viaggio,
          archivio: _servizi.archivio,
          posizione: _servizi.posizione,
          elenco: ElencoDestinazioni.carica,
          da: qui,
        ),
      );
      if (messi > 0) unawaited(_servizi.archivio.coda.svuota());
    } on Object {
      // Restano nel telefono: si riprova alla prossima apertura.
    }
  }

  /// Un pulsante fuori dall'app: «+ Spesa», «Portami», «Qui vicino», «Tutti
  /// i passi» aprono «Adesso» del viaggio, che fa il resto.
  Future<void> _apriDaFuori(ToccoDaFuori tocco) async {
    final navigatore = _navigatore.currentState;
    if (_fase != _Fase.pronto || navigatore == null) {
      _toccoInAttesa = tocco;
      return;
    }
    _toccoInAttesa = null;
    unawaited(
      _servizi.misurazione.registra(Eventi.toccatoDaFuori, {
        'azione': tocco.azione.name,
      }),
    );
    var viaggioId = tocco.viaggioId;
    if (viaggioId == null) {
      // «+ Spesa» dal Centro di Controllo: il viaggio in corso, o quello
      // scelto oggi fra due; senza, l'elenco dei viaggi (tela, 210).
      final oggi = DateTime.now();
      final viaggi = await _servizi.archivio.osservaViaggiInElenco().first;
      final inCorso = [
        for (final v in viaggi)
          if (v.viaggio.statoA(oggi) == StatoViaggio.inCorso) v.viaggio.id,
      ];
      viaggioId = viaggioDiAdesso(
        inCorso: inCorso,
        sceltoOggi: await _servizi.archivio.viaggioSceltoOggi(oggi),
      );
    }
    final pagina = viaggioId == null
        ? null
        : SchermataAdesso(viaggioId: viaggioId, daFuori: tocco);
    if (SchermataSezioni.aperta case final sezioni?) {
      if (pagina != null) sezioni.apriNeiViaggi(pagina);
      return;
    }
    navigatore.popUntil((r) => r.isFirst);
    if (pagina != null) navigatore.push(rotta<void>(pagina));
  }

  /// Una notifica toccata porta al suo posto (14, regola 7).
  void _apriNotifica(DovePorta dove) {
    final navigatore = _navigatore.currentState;
    if (_fase != _Fase.pronto || navigatore == null) {
      _notificaInAttesa = dove;
      return;
    }
    _notificaInAttesa = null;
    apriDaNotifica(navigatore, dove);
  }

  void _cambiaFase(_Fase fase) {
    if (!mounted || _fase == fase) return;
    setState(() => _fase = fase);
    if (fase != _Fase.pronto) {
      _navigatore.currentState?.popUntil((r) => r.isFirst);
    }
  }

  Future<void> _riceviInvito(String codice, ViaInvito via) async {
    if (_invitoInCorso && _invitoInAttesa?.$1 == codice) return;

    // Un codice che arriva prima che la persona sia mai entrata dall'app su questo
    // telefono è un'installazione portata da un invito (ADR-004).
    final ingressoCompletato =
        await (_servizi.db.select(_servizi.db.impostazioni)
              ..where((i) => i.chiave.equals(_chiaveIngressoCompletato)))
            .getSingleOrNull();
    if (ingressoCompletato == null) {
      await _servizi.misurazione.registra(Eventi.installazioneDaInvito, {
        'via': via.name,
      });
    }

    _invitoInAttesa = (codice, via);
    if (_fase == _Fase.pronto) {
      await _apriInvito();
    } else if (mounted) {
      setState(() {});
    }
  }

  Future<void> _apriInvito() async {
    final invito = _invitoInAttesa;
    if (invito == null || _invitoInCorso) return;
    final (codice, via) = invito;
    _invitoInCorso = true;
    try {
      final (:viaggioId, :giaDentro) = await _servizi.archivio.accettaInvito(
        codice,
      );
      _invitoInAttesa = null;
      // Chi arriva adesso trova il viaggio completo e qualcosa di suo da fare
      // (03, regola 9); chi c'era già ritrova il viaggio e basta.
      if (!giaDentro) await _servizi.archivio.segnaBenvenuto(viaggioId);
      await _servizi.misurazione.registra(Eventi.viaggioCorrettoAperto, {
        'via': via.name,
        'gia_dentro': giaDentro,
      });
      unawaited(_servizi.misurazione.invia());
      final pagina = SchermataViaggio(viaggioId: viaggioId);
      if (SchermataSezioni.aperta case final sezioni?) {
        sezioni.apriNeiViaggi(pagina);
      } else {
        _navigatore.currentState
          ?..popUntil((r) => r.isFirst)
          ..push(rotta<void>(pagina));
      }
    } on ErroreTrolley catch (e) {
      // Senza rete l'invito resta in attesa e si riprova al prossimo ingresso;
      // un codice sbagliato invece si scarta, e la persona lo sa.
      if (!e.serveLaRete) _invitoInAttesa = null;
      final contesto = _navigatore.currentState?.overlay?.context;
      if (contesto != null && contesto.mounted) {
        mostraMessaggio(contesto, e.messaggio, errore: true);
      }
    } finally {
      _invitoInCorso = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final invitoInAttesa = _invitoInAttesa != null;
    final fase = _avvioFinito ? _fase : _Fase.caricamento;
    return AdaptiveApp(
      title: 'Trolley',
      navigatorKey: _navigatore,
      themeMode: ThemeMode.light,
      materialLightTheme: temaMaterialChiaro,
      materialDarkTheme: temaMaterialScuro,
      cupertinoLightTheme: temaCupertinoChiaro,
      cupertinoDarkTheme: temaCupertinoScuro,
      locale: const Locale('it'),
      supportedLocales: const [Locale('it')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // Fra una fase e l'altra (avvio, accesso, profilo, viaggi) si dissolve.
      home: AnimatedSwitcher(
        duration: Ritmo.lungo,
        switchInCurve: Ritmo.curva,
        switchOutCurve: Curves.easeIn,
        child: KeyedSubtree(
          key: ValueKey(fase),
          child: switch (fase) {
            _Fase.caricamento => SchermataAvvio(
              pronta: _fase != _Fase.caricamento,
              onAnimazioneFinita: () {
                if (mounted) setState(() => _avvioFinito = true);
              },
            ),
            _Fase.accesso => SchermataAccesso(invitoInAttesa: invitoInAttesa),
            _Fase.profilo => SchermataNuovoProfilo(
              invitoInAttesa: invitoInAttesa,
              onCreato: _entra,
            ),
            _Fase.pronto => SchermataSezioni(
              onCodice: (codice) => _riceviInvito(codice, ViaInvito.codice),
            ),
            _Fase.errore => SchermataSenzaRete(onRiprova: _valutaFase),
          },
        ),
      ),
    );
  }
}
