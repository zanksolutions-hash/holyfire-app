import SwiftUI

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

/// Une flamme qui vacille. Dès le niveau Feu (rang 3), elle a trois langues.
struct FlammeVue: View {
    var largeur: CGFloat
    var rang: Int = 2
    @State private var vacille = false

    var body: some View {
        let c = Niveau.tous[min(max(rang, 0), 4)].couleurs
        let degrade = LinearGradient(colors: [c.0, c.1], startPoint: .bottom, endPoint: .top)
        HStack(alignment: .bottom, spacing: -largeur * 0.3) {
            if rang >= 3 { langue(largeur * 0.55, degrade, inverse: true) }
            ZStack {
                FlammeForme()
                    .fill(degrade)
                    .scaleEffect(x: vacille ? 1.03 : 0.97, y: vacille ? 0.97 : 1.05, anchor: .bottom)
                FlammeForme(coeur: true)
                    .fill(LinearGradient(colors: [Style.or, Style.pale], startPoint: .bottom, endPoint: .top))
                    .scaleEffect(x: vacille ? 0.97 : 1.03, y: vacille ? 1.04 : 0.97, anchor: .bottom)
            }
            .frame(width: largeur, height: largeur * 4 / 3)
            if rang >= 3 { langue(largeur * 0.55, degrade, inverse: false) }
        }
        .animation(.spring(response: 0.6, dampingFraction: 0.55), value: largeur)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) { vacille = true }
        }
        .accessibilityHidden(true)
    }

    private func langue(_ l: CGFloat, _ d: LinearGradient, inverse: Bool) -> some View {
        FlammeForme()
            .fill(d)
            .frame(width: l, height: l * 4 / 3)
            .scaleEffect(x: vacille != inverse ? 1.04 : 0.96, y: vacille != inverse ? 0.96 : 1.06, anchor: .bottom)
    }
}

/// Des braises qui montent derrière la flamme.
struct Braises: View {
    var nombre = 7

    var body: some View {
        TimelineView(.animation) { ctx in
            Canvas { g, taille in
                let t = ctx.date.timeIntervalSinceReferenceDate
                for i in 0..<nombre {
                    let p = (t / 3.4 + Double(i) / Double(nombre)).truncatingRemainder(dividingBy: 1)
                    let x = Double(taille.width) * (0.36 + 0.28 * Double((i * 37) % 10) / 10) + sin(t + Double(i)) * 6
                    let y = Double(taille.height) * (1 - p)
                    let r = 2.6 * (1 - p) + 0.6
                    g.opacity = p < 0.15 ? p / 0.15 : 1 - p
                    let rect = CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)
                    g.fill(Path(ellipseIn: rect), with: .color(i % 2 == 0 ? Style.orange : Style.ambre))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
