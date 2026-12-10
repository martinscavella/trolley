/// La voce del telefono, per «Ascolta» (CR-01; tela, 188): legge un testo
/// in italiano con la sintesi vocale del sistema, sul telefono. Il testo
/// non esce dal telefono.
library;

import 'package:flutter/services.dart';

abstract interface class Voce {
  /// Legge [testo]; finisce quando ha finito di leggere, o quando la si
  /// ferma.
  Future<void> leggi(String testo);

  /// Smette di leggere.
  Future<void> ferma();
}

/// La sintesi vocale del sistema: AVSpeechSynthesizer su iOS, TextToSpeech
/// su Android (canale `trolley/voce`).
class VoceDelTelefono implements Voce {
  const VoceDelTelefono();

  static const _canale = MethodChannel('trolley/voce');

  @override
  Future<void> leggi(String testo) async {
    try {
      await _canale.invokeMethod<void>('leggi', {
        'testo': testo,
        'lingua': 'it-IT',
      });
    } on PlatformException {
      // Senza voce sul telefono non si legge: il testo resta da leggere.
    } on MissingPluginException {
      // Idem.
    }
  }

  @override
  Future<void> ferma() async {
    try {
      await _canale.invokeMethod<void>('ferma');
    } on PlatformException {
      // Niente da fermare.
    } on MissingPluginException {
      // Idem.
    }
  }
}
