import SwiftUI

/// Une flamme vivante : elle vacille, respire lentement, pâlit les jours sans prière
/// et sursaute quand on la touche (si `interactive`). Dès le niveau Feu (rang 3), elle a trois langues.
struct FlammeVue: View {
    var largeur: CGFloat
    var rang: Int = 2
    var vigueur: Double = 1
    var interactive = false
    /// Sourit, par exemple quand on gagne de l'XP.
    var joyeuse = false
    @State private var vacille = false
    @State private var respire = false
    @State private var souffle = false
    @AppStorage(StyleFlamme.cle) private var style = StyleFlamme.meche.rawValue

    var body: some View {
        if let st = StyleFlamme(rawValue: style), st != .classique {
            MascotteVue(style: st, rang: rang, interactive: interactive, joyeuse: joyeuse)
                .frame(width: largeur * 1.2, height: largeur * 4 / 3)
                .saturation(0.35 + 0.65 * vigueur)
                .opacity(0.55 + 0.45 * vigueur)
                .animation(.spring(response: 0.6, dampingFraction: 0.55), value: largeur)
                .animation(.easeInOut(duration: 0.8), value: vigueur)
        } else {
            classique
        }
    }

    private var classique: some View {
        let c = Niveau.tous[min(max(rang, 0), 4)].couleurs
        let degrade = LinearGradient(colors: [c.0, c.1], startPoint: .bottom, endPoint: .top)
        return HStack(alignment: .bottom, spacing: -largeur * 0.3) {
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
        .scaleEffect(respire ? 1.025 : 0.985, anchor: .bottom)
        .scaleEffect(souffle ? 1.16 : 1, anchor: .bottom)
        .saturation(0.35 + 0.65 * vigueur)
        .opacity(0.55 + 0.45 * vigueur)
        .animation(.spring(response: 0.6, dampingFraction: 0.55), value: largeur)
        .animation(.easeInOut(duration: 0.8), value: vigueur)
        .contentShape(Rectangle())
        .simultaneousGesture(TapGesture().onEnded { if interactive { souffler() } })
        .onAppear {
            withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) { vacille = true }
            withAnimation(.easeInOut(duration: 3.4).repeatForever(autoreverses: true)) { respire = true }
        }
        .accessibilityHidden(true)
    }

    private func souffler() {
        Haptique.leger()
        withAnimation(.spring(response: 0.22, dampingFraction: 0.45)) { souffle = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.5)) { souffle = false }
        }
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
