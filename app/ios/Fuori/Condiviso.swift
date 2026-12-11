import ActivityKit
import AppIntents
import CoreLocation
import Foundation

// Fuori dall'app (tela, 203–210): quello che l'app e l'estensione dei widget
// hanno in comune. La vista la scrive l'app (lib/dominio/in_tasca.dart);
// qui si legge, si mostra e, dopo un gesto dallo schermo bloccato, si passa
// a quella già scritta per dopo.

/// Il gruppo di app: l'app e l'estensione leggono gli stessi dati. I gesti
/// fatti dallo schermo bloccato aspettano qui che l'app li metta nella coda.
enum Gruppo {
  static let id = "group.com.aionlabs.trolley"
  static var difetti: UserDefaults { UserDefaults(suiteName: id) ?? .standard }

  /// Il viaggio in corso, per «+ Spesa» nel Centro di Controllo.
  static var luogo: String? {
    get { difetti.string(forKey: "luogo") }
    set { difetti.set(newValue, forKey: "luogo") }
  }

  static func aggiungiGesto(_ gesto: [String: Any]) {
    var gesti = difetti.array(forKey: "gesti") as? [[String: Any]] ?? []
    gesti.append(gesto)
    difetti.set(gesti, forKey: "gesti")
  }

  static func prendiIGesti() -> [[String: Any]] {
    let gesti = difetti.array(forKey: "gesti") as? [[String: Any]] ?? []
    difetti.removeObject(forKey: "gesti")
    return gesti
  }
}

/// Una vista della giornata in tasca, come la scrive l'app: le chiavi corte
/// di `VistaInTasca.toJson()`.
struct VistaInTasca: Codable, Hashable {
  var tipo: String
  var viaggio: String
  var tappa: String?
  var sopra: String
  var titolo: String
  var grande: String?
  var conto: Date?
  var alle: String?
  var prima: String?
  var riga: String?
  var mezzo: String?
  var chiude: Bool?
  var linea: String?
  var fermate: Int?
  var fermata: Int?
  var isola: String?
  var azioni: [String]?
  var scade: Date?
  var poi: [VistaInTasca]?
  var dopo: [VistaInTasca]?

  enum CodingKeys: String, CodingKey {
    case tipo = "ti", viaggio = "v", tappa = "t", sopra = "s", titolo = "n"
    case grande = "g", conto = "c", alle = "a", prima = "p", riga = "r"
    case mezzo = "m", chiude = "k", linea = "l", fermate = "f", fermata = "fi"
    case isola = "i", azioni = "az", scade = "sc", poi, dopo = "d"
  }

  func ha(_ azione: String) -> Bool { azioni?.contains(azione) ?? false }

  /// Quella da mostrare: scaduta, la vista che viene dopo nel tempo.
  func adesso(scaduta: Bool) -> VistaInTasca {
    scaduta ? (poi?.first ?? self) : self
  }

  static func leggi(_ testo: String) -> VistaInTasca? {
    let lettore = JSONDecoder()
    lettore.dateDecodingStrategy = .secondsSince1970
    return try? lettore.decode(VistaInTasca.self, from: Data(testo.utf8))
  }
}

struct GiornataInTasca: ActivityAttributes {
  struct ContentState: Codable, Hashable {
    var vista: VistaInTasca
  }

  var viaggio: String
}

/// «Fatta» o «Salta» toccato sullo schermo bloccato o nella Dynamic Island.
/// Gira nell'app, anche chiusa: legge dove si è, tiene il gesto nel gruppo
/// per la coda dell'app (regola 7), e mostra subito la vista già scritta
/// per dopo.
struct SegnaTappa: LiveActivityIntent {
  static var title: LocalizedStringResource = "Segna la tappa"
  static var isDiscoverable: Bool = false

  @Parameter(title: "Viaggio") var viaggio: String
  @Parameter(title: "Tappa") var tappa: String
  @Parameter(title: "Gesto") var gesto: String

  init() {}

  init(viaggio: String, tappa: String, gesto: String) {
    self.viaggio = viaggio
    self.tappa = tappa
    self.gesto = gesto
  }

  func perform() async throws -> some IntentResult {
    let qui = await Posizione.leggi()
    var riga: [String: Any] = [
      "viaggio": viaggio,
      "tappa": tappa,
      "stato": gesto,
      "il": Date().timeIntervalSince1970,
    ]
    if let qui {
      riga["lat"] = qui.coordinate.latitude
      riga["lon"] = qui.coordinate.longitude
    }
    Gruppo.aggiungiGesto(riga)
    NotificationCenter.default.post(name: .gestoDaFuori, object: nil)

    for attivita in Activity<GiornataInTasca>.activities {
      let scaduta = attivita.content.staleDate.map { $0 <= Date() } ?? false
      let ora = attivita.content.state.vista.adesso(scaduta: scaduta)
      guard ora.tappa == tappa, var dopo = ora.dopo?.first else { continue }
      if let titolo = dopo.prima {
        dopo.prima = (gesto == "fatta" ? "Fatta: " : "Saltata: ") + titolo
      }
      let contenuto = ActivityContent(
        state: GiornataInTasca.ContentState(vista: dopo),
        staleDate: dopo.scade
      )
      if dopo.tipo == "finita" {
        await attivita.end(contenuto, dismissalPolicy: .after(Date().addingTimeInterval(30 * 60)))
      } else {
        await attivita.update(contenuto)
      }
    }
    return .result()
  }
}

extension Notification.Name {
  static let gestoDaFuori = Notification.Name("trolley.gestoDaFuori")
}

/// Dove si è, una volta, con il permesso che l'app ha già: al massimo otto
/// secondi, poi senza.
@MainActor
final class Posizione: NSObject, CLLocationManagerDelegate {
  private let manager = CLLocationManager()
  private var attesa: CheckedContinuation<CLLocation?, Never>?
  private static var vive: [Posizione] = []

  static func leggi() async -> CLLocation? {
    let p = Posizione()
    vive.append(p)
    let esito = await p.chiedi()
    vive.removeAll { $0 === p }
    return esito
  }

  private func chiedi() async -> CLLocation? {
    let stato = manager.authorizationStatus
    guard stato == .authorizedWhenInUse || stato == .authorizedAlways else { return nil }
    manager.delegate = self
    manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    return await withCheckedContinuation { c in
      attesa = c
      manager.requestLocation()
      Task {
        try? await Task.sleep(for: .seconds(8))
        self.finisci(nil)
      }
    }
  }

  private func finisci(_ posizione: CLLocation?) {
    attesa?.resume(returning: posizione)
    attesa = nil
  }

  nonisolated func locationManager(_ m: CLLocationManager, didUpdateLocations l: [CLLocation]) {
    let ultima = l.last
    Task { @MainActor in self.finisci(ultima) }
  }

  nonisolated func locationManager(_ m: CLLocationManager, didFailWithError e: Error) {
    Task { @MainActor in self.finisci(nil) }
  }
}
