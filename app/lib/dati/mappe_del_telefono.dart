/// Le Mappe del telefono (08-mappa.md, regola 6): dove si consegna una tappa
/// quando la guida di Trolley non c'è — senza rete, senza fornitore, oltre il
/// tetto di ADR-006 — o quando si va coi mezzi o in auto. Dalla guida, chi
/// preferisce apre Google Maps (tela, 163). Possono avere le
/// loro mappe scaricate. Dietro un'interfaccia, come ogni cosa che esce
/// dall'app (04-integrazioni.md).
library;

import 'dart:io';

import 'package:url_launcher/url_launcher.dart';

import '../dominio/mappa.dart';
import '../dominio/tragitti.dart';

abstract interface class MappeDelTelefono {
  /// Apre le Mappe con le indicazioni a piedi fino a [posto], o fino a
  /// [indirizzo] se il posto non si sa. [conGoogle]: Google Maps anche su
  /// iPhone, sul posto di Google [placeId] se c'è. `false` se non si sono
  /// aperte.
  Future<bool> portami({
    required String nome,
    Coordinate? posto,
    String? indirizzo,
    String? placeId,
    bool conGoogle = false,
    Mezzo mezzo = Mezzo.aPiedi,
  });

  /// Le app del [mezzo] che il telefono ha (CR-07; 04, regola 38; tela,
  /// 174): di noleggio per il monopattino, dei taxi per il taxi. Vuoto per
  /// gli altri mezzi, o se non ce n'è nessuna.
  Future<List<AppDelMezzo>> appPer(Mezzo mezzo);

  /// Apre [app]. `false` se non si è aperta.
  Future<bool> apri(AppDelMezzo app);
}

/// Un'app che porta col mezzo: il nome, e l'indirizzo che la apre. Quando
/// il fornitore non lo documenta se ne provano più d'uno ([anche]): vale il
/// primo che il telefono riconosce.
class AppDelMezzo {
  const AppDelMezzo(this.nome, this.indirizzo, {this.anche = const []});

  final String nome;
  final String indirizzo;
  final List<String> anche;

  List<String> get indirizzi => [indirizzo, ...anche];

  @override
  bool operator ==(Object other) =>
      other is AppDelMezzo &&
      other.nome == nome &&
      other.indirizzo == indirizzo;

  @override
  int get hashCode => Object.hash(nome, indirizzo);
}

/// Le app che si cercano, in quest'ordine: le più diffuse in Europa. Gli
/// indirizzi stanno anche in Info.plist (LSApplicationQueriesSchemes) e nel
/// manifesto di Android (queries): un'app non elencata lì non si vede. Un
/// indirizzo sbagliato fa solo mancare il tasto. Documentati: `uber://`,
/// `voiapp://` (docs.voiscooters.com); gli altri si provano sul telefono.
const appDeiMezzi = {
  Mezzo.taxi: [
    AppDelMezzo('Uber', 'uber://'),
    AppDelMezzo('Bolt', 'bolt://'),
    AppDelMezzo('FreeNow', 'freenow://'),
    AppDelMezzo('Cabify', 'cabify://'),
  ],
  Mezzo.monopattino: [
    AppDelMezzo('Lime', 'limebike://', anche: ['lime://']),
    AppDelMezzo('Dott', 'ridedott://', anche: ['dott://', 'dottapp://']),
    AppDelMezzo('Voi', 'voiapp://'),
    AppDelMezzo('Bird', 'bird://'),
  ],
};

/// Apple Mappe su iOS, Google Maps su Android.
class MappeDiSistema implements MappeDelTelefono {
  const MappeDiSistema();

  @override
  Future<List<AppDelMezzo>> appPer(Mezzo mezzo) async => [
    for (final app in appDeiMezzi[mezzo] ?? const <AppDelMezzo>[])
      if (await _riconosciuto(app) case final indirizzo?)
        AppDelMezzo(app.nome, indirizzo),
  ];

  /// Il primo indirizzo dell'app che il telefono sa aprire; `null` se
  /// nessuno: l'app non c'è.
  static Future<String?> _riconosciuto(AppDelMezzo app) async {
    for (final indirizzo in app.indirizzi) {
      try {
        if (await canLaunchUrl(Uri.parse(indirizzo))) return indirizzo;
      } on Object {
        continue;
      }
    }
    return null;
  }

  @override
  Future<bool> apri(AppDelMezzo app) async {
    try {
      return await launchUrl(
        Uri.parse(app.indirizzo),
        mode: LaunchMode.externalApplication,
      );
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> portami({
    required String nome,
    Coordinate? posto,
    String? indirizzo,
    String? placeId,
    bool conGoogle = false,
    Mezzo mezzo = Mezzo.aPiedi,
  }) async {
    final indirizzoWeb = indirizzoPerLeMappe(
      nome: nome,
      posto: posto,
      indirizzo: indirizzo,
      placeId: placeId,
      apple: !conGoogle && !Platform.isAndroid,
      mezzo: mezzo,
    );
    if (indirizzoWeb == null) return false;
    try {
      return await launchUrl(
        indirizzoWeb,
        mode: LaunchMode.externalApplication,
      );
    } on Object {
      return false;
    }
  }
}

/// Il link che apre le Mappe sulle indicazioni, a piedi se non si dice
/// [mezzo]. `null` se non c'è
/// né un posto né un indirizzo. Google Maps va dritto al posto di Google
/// [placeId], se c'è; il link apre l'app se c'è, altrimenti il sito.
Uri? indirizzoPerLeMappe({
  required String nome,
  Coordinate? posto,
  String? indirizzo,
  String? placeId,
  bool apple = true,
  Mezzo mezzo = Mezzo.aPiedi,
}) {
  final dove = posto != null
      ? '${posto.lat},${posto.lon}'
      : [nome, ?indirizzo].where((t) => t.trim().isNotEmpty).join(', ');
  if (posto == null && (indirizzo == null || indirizzo.trim().isEmpty)) {
    return null;
  }
  return apple
      ? Uri.https('maps.apple.com', '/', {
          'daddr': dove,
          'dirflg': switch (mezzo) {
            Mezzo.mezzi => 'r',
            Mezzo.auto || Mezzo.taxi => 'd',
            Mezzo.aPiedi || Mezzo.bici || Mezzo.monopattino => 'w',
          },
          if (posto != null) 'q': nome,
        })
      : Uri.https('www.google.com', '/maps/dir/', {
          'api': '1',
          'destination': dove,
          if (placeId != null && placeId.isNotEmpty)
            'destination_place_id': placeId,
          'travelmode': switch (mezzo) {
            Mezzo.mezzi => 'transit',
            Mezzo.auto || Mezzo.taxi => 'driving',
            Mezzo.bici || Mezzo.monopattino => 'bicycling',
            Mezzo.aPiedi => 'walking',
          },
        });
}
