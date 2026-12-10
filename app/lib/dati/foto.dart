/// Le foto del telefono, per i momenti del racconto (CR-08; 10, regola 11;
/// tela, 196–198). Come i documenti (03), **non lasciano mai il telefono**:
/// Trolley chiede al sistema quando e dove sono state scattate, per
/// proporre quelle dei giorni del viaggio vicino alle tappe, e le loro
/// anteprime, per mostrarle. Non le copia, non le salva, non le manda:
/// della scelta tiene solo gli identificativi, sul telefono.
library;

import 'package:flutter/services.dart';

import '../dominio/racconto_viaggio.dart';

/// Il permesso alle foto: [alcune] è «Accesso limitato» di iOS.
enum PermessoFoto { nonChiesto, tutte, alcune, negato }

abstract interface class FotoDelTelefono {
  Future<PermessoFoto> permesso();

  /// Chiede il permesso; lo si fa solo da «Aggiungi le tue foto» (tela,
  /// 198), mai all'apertura del racconto.
  Future<PermessoFoto> chiediPermesso();

  /// Le foto scattate fra [inizio] e [fine] (giorni compresi), dal sistema:
  /// solo quando e dove. Vuoto senza permesso.
  Future<List<FotoDelViaggio>> scattateFra(DateTime inizio, DateTime fine);

  /// L'anteprima di una foto, lunga [lato] pixel sul lato corto; `null` se
  /// la foto non c'è più o non si vede.
  Future<Uint8List?> anteprima(String id, {int lato = 600});
}

/// Le foto del sistema: PhotoKit su iOS, MediaStore su Android (canale
/// `trolley/foto`).
class FotoDelSistema implements FotoDelTelefono {
  const FotoDelSistema();

  static const _canale = MethodChannel('trolley/foto');

  static PermessoFoto _leggi(String? s) => switch (s) {
    'tutte' => PermessoFoto.tutte,
    'alcune' => PermessoFoto.alcune,
    'negato' => PermessoFoto.negato,
    _ => PermessoFoto.nonChiesto,
  };

  @override
  Future<PermessoFoto> permesso() async {
    try {
      return _leggi(await _canale.invokeMethod<String>('permesso'));
    } on PlatformException {
      return PermessoFoto.negato;
    } on MissingPluginException {
      return PermessoFoto.negato;
    }
  }

  @override
  Future<PermessoFoto> chiediPermesso() async {
    try {
      return _leggi(await _canale.invokeMethod<String>('chiediPermesso'));
    } on PlatformException {
      return PermessoFoto.negato;
    } on MissingPluginException {
      return PermessoFoto.negato;
    }
  }

  @override
  Future<List<FotoDelViaggio>> scattateFra(
    DateTime inizio,
    DateTime fine,
  ) async {
    // Dall'inizio del primo giorno alla fine dell'ultimo, nell'ora del
    // telefono: le date della copia sono giorni, non istanti.
    final da = DateTime(inizio.year, inizio.month, inizio.day);
    final a = DateTime(fine.year, fine.month, fine.day + 1);
    try {
      final righe =
          await _canale.invokeListMethod<Map<Object?, Object?>>('scattate', {
            'da': da.millisecondsSinceEpoch,
            'a': a.millisecondsSinceEpoch,
          }) ??
          const [];
      return [
        for (final r in righe)
          if (r['id'] case final String id)
            if (r['il'] case final int il)
              (
                id: id,
                scattata: DateTime.fromMillisecondsSinceEpoch(il),
                posto: switch ((r['lat'], r['lon'])) {
                  (final num lat, final num lon) => (
                    lat: lat.toDouble(),
                    lon: lon.toDouble(),
                  ),
                  _ => null,
                },
              ),
      ];
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  @override
  Future<Uint8List?> anteprima(String id, {int lato = 600}) async {
    try {
      return await _canale.invokeMethod<Uint8List>('anteprima', {
        'id': id,
        'lato': lato,
      });
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}

/// Senza foto: i momenti vengono dal programma. Per le prove, e per dove il
/// canale non c'è.
class FotoAssenti implements FotoDelTelefono {
  const FotoAssenti();

  @override
  Future<PermessoFoto> permesso() async => PermessoFoto.nonChiesto;

  @override
  Future<PermessoFoto> chiediPermesso() async => PermessoFoto.negato;

  @override
  Future<List<FotoDelViaggio>> scattateFra(DateTime a, DateTime b) async =>
      const [];

  @override
  Future<Uint8List?> anteprima(String id, {int lato = 600}) async => null;
}
