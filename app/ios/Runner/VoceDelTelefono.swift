import AVFoundation
import Flutter
import UIKit

/// La voce del telefono (CR-01; tela, 188): «Ascolta» legge la scheda di un
/// luogo con la sintesi vocale di iOS. Il testo resta sul telefono. `leggi`
/// risponde quando ha finito, o quando la si ferma; una lettura nuova ferma
/// quella di prima.
final class VoceDelTelefono: NSObject, AVSpeechSynthesizerDelegate {
  private let sintesi = AVSpeechSynthesizer()
  private var inAttesa: FlutterResult?

  static func register(with registrar: FlutterPluginRegistrar) {
    let voce = VoceDelTelefono()
    voce.sintesi.delegate = voce
    let canale = FlutterMethodChannel(name: "trolley/voce", binaryMessenger: registrar.messenger())
    canale.setMethodCallHandler { chiamata, risultato in
      voce.gestisci(chiamata, risultato)
    }
    tenuta = voce
  }

  private static var tenuta: VoceDelTelefono?

  private func gestisci(_ chiamata: FlutterMethodCall, _ risultato: @escaping FlutterResult) {
    switch chiamata.method {
    case "leggi":
      guard let argomenti = chiamata.arguments as? [String: Any],
        let testo = argomenti["testo"] as? String
      else {
        risultato(FlutterError(code: "argomenti", message: nil, details: nil))
        return
      }
      let lingua = argomenti["lingua"] as? String ?? "it-IT"
      finisci()
      if sintesi.isSpeaking { sintesi.stopSpeaking(at: .immediate) }
      // Si sente anche con il telefono in silenzioso, e abbassa la musica.
      try? AVAudioSession.sharedInstance().setCategory(
        .playback, mode: .spokenAudio, options: [.duckOthers])
      try? AVAudioSession.sharedInstance().setActive(true)
      let frase = AVSpeechUtterance(string: testo)
      frase.voice = AVSpeechSynthesisVoice(language: lingua)
      inAttesa = risultato
      sintesi.speak(frase)
    case "ferma":
      sintesi.stopSpeaking(at: .immediate)
      finisci()
      risultato(nil)
    default:
      risultato(FlutterMethodNotImplemented)
    }
  }

  private func finisci() {
    inAttesa?(nil)
    inAttesa = nil
  }

  private func rilascia() {
    finisci()
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
    rilascia()
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
    rilascia()
  }
}
