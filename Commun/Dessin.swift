// Dessin commun à l'appli et à ses widgets : couleurs, forme de la flamme, clé du jour.
import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

enum Teintes {
    static let nuit = Color(hex: 0x121117)
    static let creme = Color(hex: 0xF6F1EA)
    static let encre = Color(hex: 0x1C1B22)
    static let gris = Color(hex: 0x6B6872)
    static let orange = Color(hex: 0xFF5A36)
    static let ambre = Color(hex: 0xFFB547)
    static let or = Color(hex: 0xFFC24D)
    static let pale = Color(hex: 0xFFF1C2)

    /// Bas et haut du dégradé de la flamme, selon le niveau (0 à 4).
    static func flamme(_ rang: Int) -> (Color, Color) {
        switch rang {
        case 0: return (Color(hex: 0xFFC24D), Color(hex: 0xFFE9A8))
        case 1: return (Color(hex: 0xFF7A2E), Color(hex: 0xFFC24D))
        case 2: return (Color(hex: 0xFF4D2E), Color(hex: 0xFFB547))
        case 3: return (Color(hex: 0xE8321E), Color(hex: 0xFF9A3D))
        default: return (Color(hex: 0xC4210F), Color(hex: 0xFF7A2E))
        }
    }
}

/// Le dessin de la flamme (langue extérieure ou cœur clair), dans un cadre 120 × 160.
struct FlammeForme: Shape {
    var coeur = false

    func path(in r: CGRect) -> Path {
        let sx = r.width / 120, sy = r.height / 160
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * sx, y: r.minY + y * sy) }
        var c = Path()
        if !coeur {
            c.move(to: p(60, 8))
            c.addCurve(to: p(104, 96), control1: p(72, 38), control2: p(104, 56))
            c.addCurve(to: p(60, 150), control1: p(104, 128), control2: p(84, 150))
            c.addCurve(to: p(16, 96), control1: p(36, 150), control2: p(16, 128))
            c.addCurve(to: p(40, 40), control1: p(16, 70), control2: p(34, 58))
            c.addCurve(to: p(56, 64), control1: p(46, 56), control2: p(52, 62))
            c.addCurve(to: p(60, 8), control1: p(54, 44), control2: p(52, 26))
        } else {
            c.move(to: p(60, 70))
            c.addCurve(to: p(84, 118), control1: p(68, 88), control2: p(84, 98))
            c.addCurve(to: p(60, 148), control1: p(84, 136), control2: p(74, 148))
            c.addCurve(to: p(36, 118), control1: p(46, 148), control2: p(36, 136))
            c.addCurve(to: p(50, 86), control1: p(36, 104), control2: p(46, 96))
            c.addCurve(to: p(60, 100), control1: p(54, 96), control2: p(58, 98))
            c.addCurve(to: p(60, 70), control1: p(58, 90), control2: p(58, 80))
        }
        c.closeSubpath()
        return c
    }
}

/// Une flamme immobile (widgets, image du récap). La vigueur la fait pâlir sans l'éteindre.
struct FlammeSimple: View {
    var rang: Int
    var vigueur: Double = 1

    var body: some View {
        let c = Teintes.flamme(rang)
        ZStack {
            FlammeForme().fill(LinearGradient(colors: [c.0, c.1], startPoint: .bottom, endPoint: .top))
            FlammeForme(coeur: true).fill(LinearGradient(colors: [Teintes.or, Teintes.pale], startPoint: .bottom, endPoint: .top))
        }
        .aspectRatio(3.0 / 4.0, contentMode: .fit)
        .saturation(0.35 + 0.65 * vigueur)
        .opacity(0.5 + 0.5 * vigueur)
        .accessibilityHidden(true)
    }
}

/// La clé d'un jour (aaaa-mm-jj), la même partout.
enum CleJour {
    static let format: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func de(_ date: Date) -> String { format.string(from: date) }

    static func decale(_ date: Date, jours: Int) -> String {
        de(Calendar.current.date(byAdding: .day, value: jours, to: date) ?? date)
    }
}
