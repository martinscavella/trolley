import Flutter
import GoogleMaps
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // I promemoria toccati, e quelli che arrivano con l'app aperta, passano
    // dal plugin delle notifiche (14-notifiche.md).
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    // La mappa di Google (ADR-014): la chiave legata all'app, scritta in
    // Info.plist da Flutter/Chiavi.xcconfig (tool/scrivi_chiavi.dart).
    if let chiave = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String,
      !chiave.isEmpty, !chiave.hasPrefix("$(")
    {
      GMSServices.provideAPIKey(chiave)
    }
    // Il logo di Google in basso a destra, su ogni mappa (scelta
    // dell'utente): la mappa lo mette dalla parte opposta se va da destra a
    // sinistra. Cambia solo dove stanno i suoi controlli, tutti spenti tranne
    // il logo; i nomi sulla mappa restano come sono.
    GMSMapView.appearance().semanticContentAttribute = .forceRightToLeft
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // I documenti sul telefono: protezione, pagine dei PDF, foto (ADR-008).
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "DocumentiDelTelefono") {
      DocumentiDelTelefono.register(with: registrar)
    }
    // La bussola, per il cono del puntino nella guida.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "BussolaDelTelefono") {
      BussolaDelTelefono.register(with: registrar)
    }
    // La voce, per «Ascolta» nei racconti dei luoghi.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "VoceDelTelefono") {
      VoceDelTelefono.register(with: registrar)
    }
    // Le foto, per i momenti del racconto del viaggio: non lasciano il telefono.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "FotoDelTelefono") {
      FotoDelTelefono.register(with: registrar)
    }
    // La giornata in tasca, sullo schermo bloccato (tela, 203–210).
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "FuoriDallApp") {
      FuoriDallAppPlugin.register(with: registrar)
    }
  }
}
