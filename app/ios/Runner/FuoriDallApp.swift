import ActivityKit
import Flutter
import Foundation
import WidgetKit

/// Il canale `trolley/in_tasca` (lib/dati/in_tasca.dart): la giornata in
/// tasca sullo schermo bloccato, scritta dall'app, e i gesti fatti da lì
/// che aspettano la coda dell'app.
final class FuoriDallAppPlugin: NSObject, FlutterPlugin {
  private let canale: FlutterMethodChannel
  private var osservatore: NSObjectProtocol?

  init(canale: FlutterMethodChannel) {
    self.canale = canale
    super.init()
    // Un gesto dallo schermo bloccato, con l'app viva: lo si dice subito.
    osservatore = NotificationCenter.default.addObserver(
      forName: .gestoDaFuori, object: nil, queue: .main
    ) { [weak self] _ in
      self?.canale.invokeMethod("gesti", arguments: nil)
    }
  }

  deinit {
    if let osservatore { NotificationCenter.default.removeObserver(osservatore) }
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let canale = FlutterMethodChannel(
      name: "trolley/in_tasca", binaryMessenger: registrar.messenger())
    let istanza = FuoriDallAppPlugin(canale: canale)
    registrar.addMethodCallDelegate(istanza, channel: canale)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "disponibile":
      result(ActivityAuthorizationInfo().areActivitiesEnabled)
    case "mostra":
      let argomenti = call.arguments as? [String: Any]
      guard let testo = argomenti?["vista"] as? String, let vista = VistaInTasca.leggi(testo) else {
        result(FlutterError(code: "vista", message: "Vista non leggibile", details: nil))
        return
      }
      ricorda(luogo: argomenti?["luogo"] as? String)
      Task { result(await Self.mostra(vista)) }
    case "chiudi":
      ricorda(luogo: nil)
      Task {
        for a in Activity<GiornataInTasca>.activities {
          await a.end(nil, dismissalPolicy: .immediate)
        }
        result(nil)
      }
    case "gesti":
      result(Gruppo.prendiIGesti())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Il viaggio in corso, per «+ Spesa» nel Centro di Controllo.
  private func ricorda(luogo: String?) {
    guard Gruppo.luogo != luogo else { return }
    Gruppo.luogo = luogo
    if #available(iOS 18.0, *) {
      ControlCenter.shared.reloadAllControls()
    }
  }

  /// Aggiorna quella che c'è, o ne fa partire una: `true` se è nuova.
  private static func mostra(_ vista: VistaInTasca) async -> Bool {
    let contenuto = ActivityContent(
      state: GiornataInTasca.ContentState(vista: vista),
      staleDate: vista.scade
    )
    let tutte = Activity<GiornataInTasca>.activities
    if let prima = tutte.first(where: { $0.attributes.viaggio == vista.viaggio }) {
      await prima.update(contenuto)
      // Una sola alla volta: quelle di altri viaggi vanno via.
      for a in tutte where a.id != prima.id {
        await a.end(nil, dismissalPolicy: .immediate)
      }
      return false
    }
    for a in tutte {
      await a.end(nil, dismissalPolicy: .immediate)
    }
    guard ActivityAuthorizationInfo().areActivitiesEnabled else { return false }
    do {
      _ = try Activity.request(
        attributes: GiornataInTasca(viaggio: vista.viaggio),
        content: contenuto
      )
      return true
    } catch {
      return false
    }
  }
}
