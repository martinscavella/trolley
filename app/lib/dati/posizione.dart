/// La posizione del telefono (08-mappa.md, regole 3 e 7): il puntino sulla
/// mappa mentre il viaggio è in corso, e la guida verso una tappa. Dietro
/// un'interfaccia, così le prove la sostituiscono.
///
/// Non lascia mai il telefono: non si scrive, non si manda al server, non va
/// negli eventi. Al fornitore di mappe arriva solo come partenza di un
/// percorso chiesto dalla persona; per la verifica del viaggio si confronta
/// qui con la meta, e al server va solo l'esito (dati/sul_posto.dart). Si
/// chiede solo «mentre si usa l'app»: in sottofondo la usa solo la guida di
/// Google, mentre ti guida (ADR-014); qui mai.
///
/// La bussola (dove punta il telefono, per il cono del puntino nella guida)
/// passa da un canale nostro: BussolaDelTelefono, in Swift e in Kotlin.
library;

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../dominio/mappa.dart';

enum PermessoPosizione {
  /// Si può usare.
  concesso,

  /// Non l'ha ancora chiesto nessuno: la prima volta lo chiede iOS.
  daChiedere,

  /// La persona ha detto di no: non si insiste (08, casi limite).
  negato,

  /// La localizzazione del telefono è spenta.
  spenta,
}

abstract interface class Posizione {
  Future<PermessoPosizione> permesso();

  /// Chiede il permesso, se non è già stato chiesto: iOS lo chiede una volta
  /// sola, e dopo un no risponde no senza mostrare niente.
  Future<PermessoPosizione> chiedi();

  /// Le posizioni man mano che ci si muove, finché qualcuno ascolta.
  Stream<Coordinate> segui();

  /// Dove si è a circa 100 metri, di nuovo ogni volta che ci si sposta di
  /// 300, finché qualcuno ascolta: per il tragitto da dove si è in
  /// «Adesso» (09, regola 14). Costa meno batteria di [segui].
  Stream<Coordinate> seguiDaLontano();

  /// Dove punta il telefono, in gradi dal nord in senso orario, finché
  /// qualcuno ascolta. Niente se il telefono non ha la bussola.
  Stream<double> direzione();

  /// Dov'è il telefono adesso, all'ingrosso: per la verifica del viaggio
  /// basta la città (dominio/verifica.dart). `null` se non si sa in pochi
  /// secondi, o senza permesso.
  Future<Coordinate?> qui();

  /// Apre le impostazioni dell'app, dove si concede il permesso dopo un no.
  Future<bool> apriImpostazioni();
}

/// Il telefono vero, con geolocator.
class PosizioneDelTelefono implements Posizione {
  const PosizioneDelTelefono();

  @override
  Future<PermessoPosizione> permesso() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return PermessoPosizione.spenta;
    }
    return _traduci(await Geolocator.checkPermission());
  }

  @override
  Future<PermessoPosizione> chiedi() async {
    final adesso = await permesso();
    if (adesso != PermessoPosizione.daChiedere) return adesso;
    return _traduci(await Geolocator.requestPermission());
  }

  static const _bussola = EventChannel('trolley/bussola');

  @override
  Stream<double> direzione() => _bussola
      .receiveBroadcastStream()
      .where((g) => g is num)
      .map((g) => (g as num).toDouble())
      // Senza bussola, o senza il canale: niente cono, nient'altro.
      .handleError((Object _) {});

  @override
  Stream<Coordinate> segui() async* {
    // Quella che il telefono sa già, se è di adesso: la strada parte subito,
    // senza aspettare il primo segnale.
    try {
      final ultima = await Geolocator.getLastKnownPosition();
      if (ultima != null &&
          DateTime.now().difference(ultima.timestamp) < _fresca &&
          ultima.accuracy <= 100) {
        yield (lat: ultima.latitude, lon: ultima.longitude);
      }
    } on Object {
      // Non la sa: si aspetta il segnale.
    }
    yield* Geolocator.getPositionStream(
      locationSettings: AppleSettings(
        accuracy: LocationAccuracy.best,
        // Chi cammina: iOS sa che non si va in auto.
        activityType: ActivityType.fitness,
        distanceFilter: 4,
        // Mai in pausa: a telefono fermo iOS la metterebbe prima ancora della
        // prima posizione, e non la riprende da solo. «Portami» restava a
        // cercare dove si è, finché un'altra app non accendeva il GPS.
        pauseLocationUpdatesAutomatically: false,
        // Mai in sottofondo: l'app ha il permesso solo per la guida di
        // Google (ADR-014, passo 4), e questa libreria, se c'è, lo usa da
        // sola. Uscendo dall'app la mappa smette di sapere dove sei.
        allowBackgroundLocationUpdates: false,
      ),
    ).map((p) => (lat: p.latitude, lon: p.longitude));
  }

  @override
  Stream<Coordinate> seguiDaLontano() async* {
    try {
      final ultima = await Geolocator.getLastKnownPosition();
      if (ultima != null &&
          DateTime.now().difference(ultima.timestamp) < _recente &&
          ultima.accuracy <= 300) {
        yield (lat: ultima.latitude, lon: ultima.longitude);
      }
    } on Object {
      // Non la sa: si aspetta il segnale.
    }
    yield* Geolocator.getPositionStream(
      locationSettings: AppleSettings(
        accuracy: LocationAccuracy.medium,
        distanceFilter: 300,
        pauseLocationUpdatesAutomatically: false,
        allowBackgroundLocationUpdates: false,
      ),
    ).map((p) => (lat: p.latitude, lon: p.longitude));
  }

  /// Quanto vecchia può essere una posizione già nota per il tragitto.
  static const _recente = Duration(minutes: 10);

  /// Quanto vecchia può essere una posizione già nota per partire da lì.
  static const _fresca = Duration(minutes: 1);

  @override
  Future<Coordinate?> qui() async {
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: AppleSettings(
          // La città, non la via: più in fretta, e con meno batteria.
          accuracy: LocationAccuracy.low,
          timeLimit: const Duration(seconds: 15),
          allowBackgroundLocationUpdates: false,
        ),
      );
      return (lat: p.latitude, lon: p.longitude);
    } on Object {
      return null;
    }
  }

  @override
  Future<bool> apriImpostazioni() => Geolocator.openAppSettings();

  static PermessoPosizione _traduci(LocationPermission p) => switch (p) {
    LocationPermission.always ||
    LocationPermission.whileInUse => PermessoPosizione.concesso,
    LocationPermission.denied => PermessoPosizione.daChiedere,
    LocationPermission.deniedForever ||
    LocationPermission.unableToDetermine => PermessoPosizione.negato,
  };
}
