import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

// Fuori dall'app (tela, 203–210): la giornata in tasca sullo schermo
// bloccato e nella Dynamic Island, e «+ Spesa» nel Centro di Controllo.
// Lo stile è quello dei biglietti: il cobalto per quello che si fa adesso,
// il sole per i numeri e i segni.

@main
struct FuoriDallApp: WidgetBundle {
  var body: some Widget {
    GiornataLive()
    if #available(iOS 18.0, *) {
      ControlloSpesa()
    }
  }
}

private enum Colori {
  static let cobalto = Color(red: 0x2B / 255, green: 0x4A / 255, blue: 0xCB / 255)
  static let sole = Color(red: 0xFF / 255, green: 0xCF / 255, blue: 0x4A / 255)
  static let inchiostro = Color(red: 0x15 / 255, green: 0x19 / 255, blue: 0x2B / 255)
}

/// Il simbolo del mezzo, o della linea coi mezzi pubblici.
private func simbolo(_ mezzo: String?) -> String {
  switch mezzo {
  case "a_piedi": return "figure.walk"
  case "bici": return "bicycle"
  case "monopattino": return "scooter"
  case "auto", "taxi": return "car.fill"
  case "bus": return "bus.fill"
  case "treno": return "train.side.front.car"
  case "traghetto": return "ferry.fill"
  case "mezzi", "metro", "tram", "altro": return "tram.fill"
  default: return "clock"
  }
}

private func link(_ azione: String, _ v: VistaInTasca) -> URL {
  var c = URLComponents()
  c.scheme = "trolley"
  c.host = "fuori"
  c.path = "/\(azione)"
  c.queryItems = [URLQueryItem(name: "v", value: v.viaggio)]
  if let t = v.tappa { c.queryItems?.append(URLQueryItem(name: "t", value: t)) }
  return c.url!
}

struct GiornataLive: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: GiornataInTasca.self) { ctx in
      SchermoBloccato(vista: ctx.state.vista.adesso(scaduta: ctx.isStale))
        .activityBackgroundTint(Colori.cobalto)
        .activitySystemActionForegroundColor(.white)
    } dynamicIsland: { ctx in
      let v = ctx.state.vista.adesso(scaduta: ctx.isStale)
      return DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Image(systemName: v.tipo == "ora" ? "clock" : simbolo(v.mezzo))
            .font(.title3.weight(.semibold))
            .foregroundStyle(.white)
            .frame(width: 40, height: 40)
            .background(Circle().fill(Colori.cobalto))
        }
        DynamicIslandExpandedRegion(.trailing) {
          VStack(alignment: .trailing, spacing: 0) {
            if let grande = v.grande {
              Text(grande.lowercased()).font(.caption2).foregroundStyle(.white.opacity(0.75))
            }
            NumeroGrande(vista: v, dimensione: 22)
          }
        }
        DynamicIslandExpandedRegion(.center) {
          VStack(alignment: .leading, spacing: 2) {
            Text(v.titolo).font(.headline).lineLimit(1)
            if let riga = v.riga {
              Text(riga).font(.caption).foregroundStyle(.white.opacity(0.75)).lineLimit(1)
            }
          }
          .frame(maxWidth: .infinity, alignment: .leading)
        }
        DynamicIslandExpandedRegion(.bottom) {
          Pulsanti(vista: v)
        }
      } compactLeading: {
        if let linea = v.linea {
          Linea(nome: linea, piccola: true)
        } else {
          Image(systemName: v.tipo == "ora" || v.tipo == "libero" ? "clock" : simbolo(v.mezzo))
            .foregroundStyle(Colori.sole)
        }
      } compactTrailing: {
        NumeroIsola(vista: v)
      } minimal: {
        Image(systemName: v.tipo == "ora" ? "clock" : simbolo(v.mezzo))
          .foregroundStyle(Colori.sole)
      }
      .keylineTint(Colori.sole)
    }
  }
}

/// A destra nell'isola chiusa: il conto alla rovescia, o una parola corta.
private struct NumeroIsola: View {
  let vista: VistaInTasca

  var body: some View {
    Group {
      if let conto = vista.conto, conto > Date() {
        Text(timerInterval: Date()...conto, countsDown: true)
          .monospacedDigit()
          .frame(maxWidth: 52)
      } else {
        Text(vista.isola ?? "")
      }
    }
    .font(.system(.subheadline, design: .rounded).weight(.bold))
    .foregroundStyle(Colori.sole)
  }
}

/// Il numero grande: il conto alla rovescia, o l'ora ferma.
private struct NumeroGrande: View {
  let vista: VistaInTasca
  let dimensione: CGFloat

  var body: some View {
    Group {
      if let conto = vista.conto, conto > Date() {
        Text(timerInterval: Date()...conto, countsDown: true).monospacedDigit()
      } else {
        Text(vista.alle ?? "")
      }
    }
    .font(.system(size: dimensione, weight: .bold, design: .rounded))
    .foregroundStyle(Colori.sole)
  }
}

private struct Linea: View {
  let nome: String
  var piccola = false

  var body: some View {
    Text(nome)
      .font(.system(size: piccola ? 13 : 15, weight: .heavy))
      .foregroundStyle(Colori.inchiostro)
      .padding(.horizontal, piccola ? 7 : 10)
      .frame(height: piccola ? 22 : 30)
      .background(Capsule().fill(Colori.sole))
  }
}

/// Sullo schermo bloccato (tela, 203, 206, 207, 208): il cobalto con la
/// riga in alto, il numero grande o il segno, la tappa, i pulsanti.
private struct SchermoBloccato: View {
  let vista: VistaInTasca

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack(spacing: 8) {
        Text("TR")
          .font(.system(size: 9, weight: .heavy, design: .rounded))
          .foregroundStyle(Colori.cobalto)
          .frame(width: 22, height: 22)
          .background(RoundedRectangle(cornerRadius: 7).fill(.white))
        Text(vista.sopra)
          .font(.system(size: 11, weight: .bold))
          .tracking(1.5)
          .foregroundStyle(.white.opacity(0.85))
          .lineLimit(1)
      }
      HStack(alignment: .center, spacing: 14) {
        sinistra
        VStack(alignment: .leading, spacing: 3) {
          if let prima = vista.prima, vista.tipo == "libero" {
            Label(prima, systemImage: "checkmark")
              .font(.footnote)
              .foregroundStyle(.white.opacity(0.9))
              .lineLimit(1)
          }
          Text(vista.titolo)
            .font(.system(size: 16, weight: .bold))
            .lineLimit(2)
          if let riga = vista.riga {
            HStack(spacing: 5) {
              if vista.chiude == true {
                Image(systemName: "clock").foregroundStyle(Colori.sole)
              } else if vista.tipo != "mezzi", vista.mezzo != nil {
                Image(systemName: simbolo(vista.mezzo))
              }
              Text(riga)
            }
            .font(.footnote)
            .foregroundStyle(.white.opacity(0.9))
            .lineLimit(1)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      if vista.tipo == "mezzi", let fermate = vista.fermate, fermate > 0 {
        Fermate(quante: fermate, fatte: vista.fermata)
      }
      Pulsanti(vista: vista)
    }
    .foregroundStyle(.white)
    .padding(.horizontal, 16)
    .padding(.vertical, 14)
  }

  @ViewBuilder private var sinistra: some View {
    switch vista.tipo {
    case "ora":
      Image(systemName: "clock")
        .font(.title2.weight(.semibold))
        .foregroundStyle(Colori.sole)
        .frame(width: 44, height: 44)
        .background(Circle().fill(.white.opacity(0.16)))
    case "mezzi":
      if let linea = vista.linea {
        HStack(spacing: 5) {
          Image(systemName: simbolo(vista.mezzo)).font(.system(size: 15, weight: .bold))
          Text(linea).font(.system(size: 15, weight: .heavy))
        }
        .foregroundStyle(Colori.inchiostro)
        .padding(.horizontal, 10)
        .frame(height: 30)
        .background(Capsule().fill(Colori.sole))
      }
    default:
      VStack(alignment: .leading, spacing: 0) {
        if let grande = vista.grande {
          Text(grande).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.85))
        }
        NumeroGrande(vista: vista, dimensione: 30)
      }
      .fixedSize()
    }
  }
}

/// Le fermate coi mezzi: quelle fatte piene, quella di adesso nel sole.
private struct Fermate: View {
  let quante: Int
  let fatte: Int?

  var body: some View {
    let punti = min(quante + 1, 9)
    let inizio = max(0, min((fatte ?? 0) - 2, quante + 1 - punti))
    HStack(spacing: 0) {
      ForEach(0..<punti, id: \.self) { i in
        let n = inizio + i
        let fatta = fatte.map { n < $0 } ?? false
        let qui = fatte == n
        if i > 0 {
          Rectangle()
            .fill(.white.opacity(fatta || qui ? 1 : 0.35))
            .frame(height: 2)
        }
        Circle()
          .fill(qui ? Colori.sole : (fatta ? .white : .clear))
          .overlay(Circle().stroke(.white.opacity(fatta || qui ? 0 : 0.6), lineWidth: 2))
          .frame(width: 10, height: 10)
      }
    }
    .accessibilityHidden(true)
  }
}

/// I pulsanti: «Fatta» e «Salta» si fanno da qui; gli altri aprono l'app.
private struct Pulsanti: View {
  let vista: VistaInTasca

  var body: some View {
    let tappa = vista.tappa ?? ""
    HStack(spacing: 8) {
      if vista.ha("portami") {
        Link(destination: link("portami", vista)) {
          Pieno(testo: "Portami", simbolo: "location.north.fill")
        }
      }
      if vista.ha("fatta") {
        Button(intent: SegnaTappa(viaggio: vista.viaggio, tappa: tappa, gesto: "fatta")) {
          Pieno(testo: "Fatta", simbolo: "checkmark")
        }
        .buttonStyle(.plain)
      }
      if vista.ha("salta") {
        Button(intent: SegnaTappa(viaggio: vista.viaggio, tappa: tappa, gesto: "salta")) {
          Text("Salta")
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 40)
            .overlay(RoundedRectangle(cornerRadius: 13).stroke(.white.opacity(0.55), lineWidth: 2))
        }
        .buttonStyle(.plain)
      }
      if vista.ha("vicino") {
        Link(destination: link("vicino", vista)) {
          Pieno(testo: "Qui vicino", simbolo: "cup.and.saucer.fill")
        }
      }
      if vista.ha("passi") {
        Link(destination: link("passi", vista)) {
          Pieno(testo: "Tutti i passi", simbolo: "list.bullet")
        }
      }
    }
  }
}

private struct Pieno: View {
  let testo: String
  let simbolo: String

  var body: some View {
    Label(testo, systemImage: simbolo)
      .font(.system(size: 15, weight: .bold))
      .foregroundStyle(Colori.cobalto)
      .frame(maxWidth: .infinity, minHeight: 40)
      .background(RoundedRectangle(cornerRadius: 13).fill(.white))
  }
}

/// «+ Spesa» nel Centro di Controllo e sul tasto Azione (tela, 210): apre
/// Trolley sul foglio della spesa del viaggio in corso. L'importo vuole il
/// tastierino, quindi l'app si apre.
@available(iOS 18.0, *)
struct ControlloSpesa: ControlWidget {
  var body: some ControlWidgetConfiguration {
    StaticControlConfiguration(kind: "com.aionlabs.trolley.spesa") {
      ControlWidgetButton(action: OpenURLIntent(URL(string: "trolley://fuori/spesa")!)) {
        Label(Gruppo.luogo.map { "+ Spesa · \($0)" } ?? "+ Spesa", systemImage: "eurosign.circle.fill")
      }
    }
    .displayName("+ Spesa")
    .description("Una spesa nel viaggio in corso, con Trolley.")
  }
}
