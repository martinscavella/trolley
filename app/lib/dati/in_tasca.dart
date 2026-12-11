/// Fuori dall'app (punti aperti, «Le live activity»; tela, 203–210): la
/// giornata in tasca sullo schermo bloccato e nella Dynamic Island, e
/// «+ Spesa» nel Centro di Controllo. Solo iPhone: ActivityKit e i
/// controlli sono di iOS.
///
/// La live activity la scrive l'app quando gira (dominio/in_tasca.dart);
/// «Fatta» e «Salta» toccati sullo schermo bloccato li fa il telefono, che
/// legge la posizione e li tiene nel gruppo di app finché l'app non li
/// mette nella sua coda (regola 7): da qui passano tutti i gesti. I pulsanti
/// che aprono l'app arrivano come link `trolley://fuori/...`.
library;

import 'dart:async';
import 'dart:convert';

import 'package:app_links/app_links.dart';
import 'package:flutter/services.dart';

import '../dominio/in_tasca.dart';
import '../dominio/mappa.dart';
import '../dominio/tappe.dart';
import '../misurazione/misurazione.dart';
import 'archivio.dart';
import 'database.dart';
import 'lettura.dart';

/// «Fatta» o «Salta» toccato sullo schermo bloccato, che aspetta l'app.
typedef GestoDaFuori = ({
  String viaggioId,
  String tappaId,
  StatoTappa stato,
  DateTime il,

  /// Dove si era, se il telefono l'ha saputo in tempo: conta per essere
  /// sul posto (02, regola 7), e non esce dal telefono.
  Coordinate? qui,
});

/// I pulsanti fuori dall'app che la aprono.
enum AzioneDaFuori { spesa, portami, vicino, passi }

typedef ToccoDaFuori = ({
  AzioneDaFuori azione,
  String? viaggioId,
  String? tappaId,
});

/// Legge `trolley://fuori/portami?v=VIAGGIO&t=TAPPA`; `null` se non è un
/// link di fuori dall'app.
ToccoDaFuori? leggiToccoDaFuori(Uri link) {
  if (link.scheme != 'trolley' || link.host != 'fuori') return null;
  final nome = link.pathSegments.where((s) => s.isNotEmpty).firstOrNull;
  final azione = AzioneDaFuori.values.where((a) => a.name == nome).firstOrNull;
  if (azione == null) return null;
  String? p(String k) {
    final v = link.queryParameters[k];
    return v == null || v.isEmpty ? null : v;
  }

  return (azione: azione, viaggioId: p('v'), tappaId: p('t'));
}

/// Legge un gesto come lo scrive il telefono; `null` se è rovinato.
GestoDaFuori? leggiGestoDaFuori(Map<Object?, Object?> m) {
  final viaggio = m['viaggio'], tappa = m['tappa'], stato = m['stato'];
  final il = m['il'];
  if (viaggio is! String || tappa is! String || il is! num) return null;
  final s = switch (stato) {
    'fatta' => StatoTappa.completata,
    'salta' => StatoTappa.saltata,
    _ => null,
  };
  if (s == null) return null;
  final lat = m['lat'], lon = m['lon'];
  return (
    viaggioId: viaggio,
    tappaId: tappa,
    stato: s,
    il: DateTime.fromMillisecondsSinceEpoch((il * 1000).round()),
    qui: lat is num && lon is num
        ? (lat: lat.toDouble(), lon: lon.toDouble())
        : null,
  );
}

/// Il telefono, per la giornata in tasca.
abstract interface class TelefonoInTasca {
  /// Il telefono sa mostrarla: un iPhone, con le live activity permesse.
  Future<bool> disponibile();

  /// Mostra [vista], o chiude la live activity se è `null`. `true` se ne è
  /// partita una nuova. [luogo] è il viaggio in corso per «+ Spesa» nel
  /// Centro di Controllo (tela, 210).
  Future<bool> mostra(VistaInTasca? vista, {String? luogo});

  /// I gesti fatti dallo schermo bloccato, che il telefono dimentica.
  Future<List<GestoDaFuori>> prendiIGesti();

  /// Il telefono dice che è arrivato un gesto.
  Stream<void> get gestiArrivati;

  /// I pulsanti che hanno aperto l'app.
  Stream<ToccoDaFuori> get tocchi;
}

/// Senza il telefono (Android, le prove): non si mostra niente.
class TelefonoSenzaTasca implements TelefonoInTasca {
  const TelefonoSenzaTasca();

  @override
  Future<bool> disponibile() async => false;

  @override
  Future<bool> mostra(VistaInTasca? vista, {String? luogo}) async => false;

  @override
  Future<List<GestoDaFuori>> prendiIGesti() async => const [];

  @override
  Stream<void> get gestiArrivati => const Stream.empty();

  @override
  Stream<ToccoDaFuori> get tocchi => const Stream.empty();
}

/// ActivityKit, attraverso il canale `trolley/in_tasca` (FuoriDallApp.swift).
class TelefonoConLaTasca implements TelefonoInTasca {
  TelefonoConLaTasca({AppLinks? links}) : _links = links ?? AppLinks() {
    _canale.setMethodCallHandler((chiamata) async {
      if (chiamata.method == 'gesti') _gesti.add(null);
    });
  }

  static const _canale = MethodChannel('trolley/in_tasca');
  final AppLinks _links;
  final _gesti = StreamController<void>.broadcast();

  @override
  Future<bool> disponibile() async {
    try {
      return await _canale.invokeMethod<bool>('disponibile') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> mostra(VistaInTasca? vista, {String? luogo}) async {
    try {
      if (vista == null) {
        await _canale.invokeMethod<void>('chiudi');
        return false;
      }
      return await _canale.invokeMethod<bool>('mostra', {
            'vista': jsonEncode(vista.toJson()),
            'luogo': ?luogo,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<List<GestoDaFuori>> prendiIGesti() async {
    try {
      final righe = await _canale.invokeListMethod<Object?>('gesti') ?? [];
      return [
        for (final r in righe)
          if (r is Map) ?leggiGestoDaFuori(r),
      ];
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  @override
  Stream<void> get gestiArrivati => _gesti.stream;

  @override
  Stream<ToccoDaFuori> get tocchi => _links.uriLinkStream
      .map(leggiToccoDaFuori)
      .where((t) => t != null)
      .cast();
}

/// La giornata in tasca nell'app: quale vista mostrare (quella della
/// giornata, o coi mezzi mentre li si segue), se la persona l'ha spenta, e
/// i gesti fatti fuori da mettere nella coda.
class FuoriDallApp {
  FuoriDallApp(this._db, {required this.telefono, required this.misurazione});

  final DatabaseLocale _db;
  final TelefonoInTasca telefono;
  final Misurazione misurazione;

  static const _chiaveSpenta = 'in_tasca_spenta';

  VistaInTasca? _giornata;
  String? _luogo;
  VistaInTasca? _mezzi;
  String? _mostrata;

  /// Accesa finché la persona non la spegne dal profilo.
  Future<bool> accesa() async {
    final riga = await (_db.select(
      _db.impostazioni,
    )..where((i) => i.chiave.equals(_chiaveSpenta))).getSingleOrNull();
    return riga == null;
  }

  /// Dal profilo, «Sullo schermo bloccato». Spenta, si chiude subito.
  Future<void> accendi(bool accesa) async {
    if (accesa) {
      await (_db.delete(
        _db.impostazioni,
      )..where((i) => i.chiave.equals(_chiaveSpenta))).go();
    } else {
      await _db
          .into(_db.impostazioni)
          .insertOnConflictUpdate(
            ImpostazioniCompanion.insert(chiave: _chiaveSpenta, valore: 'si'),
          );
    }
    await misurazione.registra(Eventi.giornataInTascaImpostata, {
      'accesa': accesa,
    });
    _mostrata = null;
    await _aggiorna();
  }

  /// La vista della giornata a [luogo], da «Adesso»; `null` quando non
  /// c'è niente.
  Future<void> giornata(VistaInTasca? vista, {String? luogo}) async {
    _giornata = vista;
    _luogo = luogo;
    await _aggiorna();
  }

  /// Coi mezzi, su una linea: la vista dei mezzi al posto della giornata;
  /// `null` quando si scende o si chiude la guida.
  Future<void> mezzi(VistaInTasca? vista) async {
    _mezzi = vista;
    await _aggiorna();
  }

  Future<void> _aggiorna() async {
    final vista = await accesa() ? _mezzi ?? _giornata : null;
    final testo = vista == null ? '' : jsonEncode(vista.toJson());
    if (testo == _mostrata) return;
    _mostrata = testo;
    final nuova = await telefono.mostra(vista, luogo: _luogo);
    if (nuova && vista != null) {
      await misurazione.registra(Eventi.giornataInTascaAvviata, {
        'viaggio_id': vista.viaggioId,
        'coi_mezzi': vista.tipo == TipoInTasca.mezzi,
      });
    }
  }

  /// Mette nella coda i gesti fatti dallo schermo bloccato, all'ora in cui
  /// sono stati fatti, e guarda se dove si era conta per essere sul posto.
  /// Restituisce quanti.
  Future<int> svuota({
    required Archivio archivio,
    required Future<void> Function(Viaggio viaggio, Coordinate qui) sulPosto,
  }) async {
    final gesti = await telefono.prendiIGesti();
    var messi = 0;
    for (final g in gesti) {
      final viaggio = await archivio.leggiViaggio(g.viaggioId);
      if (viaggio == null) continue;
      final durante = segnataDuranteIlViaggio(viaggio.statoA(g.il));
      await archivio.coda.segnaTappa(
        tappaId: g.tappaId,
        viaggioId: g.viaggioId,
        stato: g.stato,
        duranteIlViaggio: durante,
        il: g.il,
      );
      await misurazione.registra(Eventi.tappaMarcata, {
        'viaggio_id': g.viaggioId,
        'durante_il_viaggio': durante,
        'da': 'schermo_bloccato',
      });
      if (g.qui case final qui?) await sulPosto(viaggio, qui);
      messi++;
    }
    if (messi > 0) _mostrata = null;
    return messi;
  }
}
