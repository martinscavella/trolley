import CoreLocation
import Flutter
import Photos
import UIKit

/// Le foto del telefono, per i momenti del racconto del viaggio (CR-08; 10,
/// regola 11). Come i documenti non lasciano il telefono: si leggono solo
/// quando e dove sono state scattate, e un'anteprima per mostrarle. Niente
/// si copia o si salva.
///
///   permesso, chiediPermesso → "nonChiesto" | "tutte" | "alcune" | "negato"
///   scattate {da, a} (ms)    → [{id, il (ms), lat?, lon?}]
///   anteprima {id, lato}     → JPEG, o nil
final class FotoDelTelefono {
  static func register(with registrar: FlutterPluginRegistrar) {
    let canale = FlutterMethodChannel(name: "trolley/foto", binaryMessenger: registrar.messenger())
    canale.setMethodCallHandler { chiamata, risultato in
      gestisci(chiamata, risultato)
    }
  }

  private static func nome(_ stato: PHAuthorizationStatus) -> String {
    switch stato {
    case .authorized: return "tutte"
    case .limited: return "alcune"
    case .denied, .restricted: return "negato"
    case .notDetermined: return "nonChiesto"
    @unknown default: return "negato"
    }
  }

  private static func gestisci(_ chiamata: FlutterMethodCall, _ risultato: @escaping FlutterResult) {
    switch chiamata.method {
    case "permesso":
      risultato(nome(PHPhotoLibrary.authorizationStatus(for: .readWrite)))
    case "chiediPermesso":
      PHPhotoLibrary.requestAuthorization(for: .readWrite) { stato in
        DispatchQueue.main.async { risultato(nome(stato)) }
      }
    case "scattate":
      guard let argomenti = chiamata.arguments as? [String: Any],
        let da = argomenti["da"] as? Int, let a = argomenti["a"] as? Int
      else {
        risultato(FlutterError(code: "argomenti", message: nil, details: nil))
        return
      }
      DispatchQueue.global(qos: .userInitiated).async {
        let elenco = scattate(
          da: Date(timeIntervalSince1970: Double(da) / 1000),
          a: Date(timeIntervalSince1970: Double(a) / 1000))
        DispatchQueue.main.async { risultato(elenco) }
      }
    case "anteprima":
      guard let argomenti = chiamata.arguments as? [String: Any],
        let id = argomenti["id"] as? String
      else {
        risultato(FlutterError(code: "argomenti", message: nil, details: nil))
        return
      }
      let lato = argomenti["lato"] as? Int ?? 600
      anteprima(id: id, lato: lato) { dati in
        DispatchQueue.main.async {
          risultato(dati.map { FlutterStandardTypedData(bytes: $0) })
        }
      }
    default:
      risultato(FlutterMethodNotImplemented)
    }
  }

  /// Solo le foto (non i video né le schermate), fra [da] e [a]: quando e
  /// dove. Con l'accesso limitato, solo quelle che la persona ha scelto.
  private static func scattate(da: Date, a: Date) -> [[String: Any]] {
    let stato = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    guard stato == .authorized || stato == .limited else { return [] }
    let opzioni = PHFetchOptions()
    opzioni.predicate = NSPredicate(
      format: "creationDate >= %@ AND creationDate < %@ AND (mediaSubtypes & %d) == 0",
      da as NSDate, a as NSDate, PHAssetMediaSubtype.photoScreenshot.rawValue)
    opzioni.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
    let trovate = PHAsset.fetchAssets(with: .image, options: opzioni)
    var elenco: [[String: Any]] = []
    trovate.enumerateObjects { foto, _, _ in
      guard let il = foto.creationDate else { return }
      var riga: [String: Any] = [
        "id": foto.localIdentifier,
        "il": Int(il.timeIntervalSince1970 * 1000),
      ]
      if let dove = foto.location?.coordinate, CLLocationCoordinate2DIsValid(dove) {
        riga["lat"] = dove.latitude
        riga["lon"] = dove.longitude
      }
      elenco.append(riga)
    }
    return elenco
  }

  private static func anteprima(id: String, lato: Int, finito: @escaping (Data?) -> Void) {
    guard let foto = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil).firstObject
    else {
      finito(nil)
      return
    }
    let opzioni = PHImageRequestOptions()
    opzioni.deliveryMode = .highQualityFormat
    opzioni.resizeMode = .fast
    // Se la foto è solo su iCloud, la si scarica: a vederla è la persona.
    opzioni.isNetworkAccessAllowed = true
    let corto = CGFloat(max(64, min(lato, 2000)))
    let w = CGFloat(foto.pixelWidth)
    let h = CGFloat(foto.pixelHeight)
    let scala = corto / max(1, min(w, h))
    let misura = CGSize(width: w * scala, height: h * scala)
    PHImageManager.default().requestImage(
      for: foto, targetSize: misura, contentMode: .aspectFill, options: opzioni
    ) { immagine, _ in
      finito(immagine?.jpegData(compressionQuality: 0.82))
    }
  }
}
