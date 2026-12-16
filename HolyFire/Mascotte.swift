import SwiftUI

/// Apparence de la flamme, choisie dans Moments > « Ma flamme ».
enum StyleFlamme: String, CaseIterable, Identifiable {
    case meche, tison, classique
    var id: String { rawValue }
    static let cle = "styleFlamme"

    var nom: String {
        switch self {
        case .meche: return "Mèche"
        case .tison: return "Tison"
        case .classique: return "Classique"
        }
    }

    var description: String {
        switch self {
        case .meche: return "Douce et paisible, elle ouvre les yeux un peu plus à chaque niveau."
        case .tison: return "Vive et rieuse, elle se hérisse en grandissant."
        case .classique: return "La flamme d'origine, sans visage."
        }
    }
}

/// Un palier de la mascotte (repris des maquettes « transformation-aquarelle »).
private struct Palier {
    var w: CGFloat, h: CGFloat, n: Int
    var ecart: CGFloat, pench: CGFloat, chute: CGFloat, creux: CGFloat
    var wob: CGFloat, v: Double
    var ext: Color, int: Color, glow: Color
    var aura: Double

    static let meche: [Palier] = [
        Palier(w: 84, h: 110, n: 1, ecart: 0, pench: 0, chute: 0, creux: 1, wob: 3, v: 1.6,
               ext: Color(hex: 0xFFF1C2), int: Color(hex: 0xFFB547), glow: Color(hex: 0xFFB547), aura: 0),
        Palier(w: 92, h: 150, n: 1, ecart: 0, pench: 0, chute: 0, creux: 1, wob: 4, v: 1.8,
               ext: Color(hex: 0xFFF1C2), int: Color(hex: 0xFFC24D), glow: Color(hex: 0xFFB547), aura: 0),
        Palier(w: 104, h: 175, n: 3, ecart: 0.45, pench: 0.15, chute: 0.45, creux: 0.7, wob: 4, v: 2.2,
               ext: Color(hex: 0xFFF6D6), int: Color(hex: 0xFFC24D), glow: Color(hex: 0xFFE48A), aura: 1),
        Palier(w: 112, h: 205, n: 3, ecart: 0.55, pench: 0.3, chute: 0.5, creux: 0.62, wob: 5, v: 3,
               ext: Color(hex: 0xFFF8E0), int: Color(hex: 0xFFD86B), glow: Color(hex: 0xFFF1C2), aura: 2),
        Palier(w: 118, h: 225, n: 5, ecart: 0.7, pench: 0.4, chute: 0.55, creux: 0.66, wob: 5, v: 2.6,
               ext: Color(hex: 0xFFFFFF), int: Color(hex: 0xFFE07A), glow: Color(hex: 0xFFF6D6), aura: 3)
    ]

    static let tison: [Palier] = [
        Palier(w: 112, h: 105, n: 3, ecart: 0.55, pench: 0.15, chute: 0.4, creux: 0.7, wob: 4, v: 3,
               ext: Color(hex: 0xFF5A36), int: Color(hex: 0xFFC24D), glow: Color(hex: 0xFF4D2E), aura: 0),
        Palier(w: 122, h: 135, n: 3, ecart: 0.62, pench: 0.25, chute: 0.42, creux: 0.62, wob: 5, v: 3.4,
               ext: Color(hex: 0xFF4D2E), int: Color(hex: 0xFFC24D), glow: Color(hex: 0xFF4D2E), aura: 0),
        Palier(w: 128, h: 165, n: 5, ecart: 0.75, pench: 0.38, chute: 0.62, creux: 0.64, wob: 6, v: 4,
               ext: Color(hex: 0xFF4D2E), int: Color(hex: 0xFFB547), glow: Color(hex: 0xFF5A36), aura: 1),
        Palier(w: 134, h: 195, n: 5, ecart: 0.8, pench: 0.5, chute: 0.66, creux: 0.6, wob: 7, v: 5.2,
               ext: Color(hex: 0xE8361E), int: Color(hex: 0xFFD86B), glow: Color(hex: 0xFF4D2E), aura: 2),
        Palier(w: 140, h: 215, n: 5, ecart: 0.82, pench: 0.55, chute: 0.6, creux: 0.64, wob: 6, v: 4.2,
               ext: Color(hex: 0xFF5A36), int: Color(hex: 0xFFF1C2), glow: Color(hex: 0xFFB547), aura: 3)
    ]

    /// Silhouette à pointes (1, 3 ou 5), base ronde en (0, 0), y vers le bas.
    func forme(t: Double, k: CGFloat = 1, agit: CGFloat = 1.7, ph: Double = 0,
               dw: CGFloat = 1, dh: CGFloat = 1, dwob: CGFloat = 1, dv: Double = 1) -> Path {
        let W = w * dw * k, H = h * dh * k, R = W / 2
        let wb = wob * dwob, vv = v * dv
        var tips: [CGPoint] = []
        for i in 0..<n {
            let u: CGFloat = n > 1 ? CGFloat(i) / CGFloat(n - 1) * 2 - 1 : 0
            let ww = CGFloat(sin(t * vv + Double(i) * 1.9 + ph)) * wb * k * agit
            let hh = H * (1 - pow(abs(u), 1.5) * chute) + CGFloat(cos(t * vv * 1.3 + Double(i) + ph)) * wb * 0.7 * k * agit
            tips.append(CGPoint(x: u * R * ecart + u * R * pench + ww, y: -hh))
        }
        var vals: [CGPoint] = []
        for i in 0..<max(0, n - 1) {
            let a = tips[i], b = tips[i + 1]
            vals.append(CGPoint(x: (a.x + b.x) / 2, y: max(a.y, b.y) * creux))
        }
        var p = Path()
        p.move(to: CGPoint(x: 0, y: R * 0.95))
        p.addCurve(to: CGPoint(x: R, y: 0), control1: CGPoint(x: R * 1.08, y: R * 0.95), control2: CGPoint(x: R, y: R * 0.3))
        let L = tips[n - 1]
        p.addCurve(to: L, control1: CGPoint(x: R * 1.02, y: -R * 0.55), control2: CGPoint(x: L.x + R * 0.12, y: L.y * 0.55))
        var i = n - 1
        while i > 0 {
            let T = tips[i], V = vals[i - 1], N = tips[i - 1]
            p.addCurve(to: V, control1: CGPoint(x: T.x - (T.x - V.x) * 0.1, y: T.y * 0.6 + V.y * 0.4),
                       control2: CGPoint(x: V.x + (T.x - V.x) * 0.35, y: V.y))
            p.addCurve(to: N, control1: CGPoint(x: V.x - (V.x - N.x) * 0.35, y: V.y),
                       control2: CGPoint(x: N.x + (V.x - N.x) * 0.1, y: N.y * 0.6 + V.y * 0.4))
            i -= 1
        }
        let P = tips[0]
        p.addCurve(to: CGPoint(x: -R, y: 0), control1: CGPoint(x: P.x - R * 0.12, y: P.y * 0.55), control2: CGPoint(x: -R * 1.02, y: -R * 0.55))
        p.addCurve(to: CGPoint(x: 0, y: R * 0.95), control1: CGPoint(x: -R, y: R * 0.3), control2: CGPoint(x: -R * 1.08, y: R * 0.95))
        p.closeSubpath()
        return p
    }
}

/// Mèche ou Tison : petite flamme autocollant, lavis d'aquarelle et visage.
struct MascotteVue: View {
    var style: StyleFlamme
    var rang: Int
    var interactive = false
    var joyeuse = false
    @State private var joieJusqua = Date.distantPast
    @State private var bond = false

    private static let encre = Color(hex: 0x4A2E1A)
    private static let creme = Color(hex: 0xFFF1C2)

    var body: some View {
        TimelineView(.animation) { ctx in
            Canvas { g, taille in
                dessiner(&g, taille, t: ctx.date.timeIntervalSinceReferenceDate, joie: joyeuse || ctx.date < joieJusqua)
            }
        }
        .scaleEffect(bond ? 1.12 : 1, anchor: .bottom)
        .contentShape(Rectangle())
        .simultaneousGesture(TapGesture().onEnded { if interactive { toucher() } })
        .accessibilityHidden(true)
    }

    private func toucher() {
        Haptique.leger()
        joieJusqua = Date().addingTimeInterval(1.2)
        withAnimation(.spring(response: 0.22, dampingFraction: 0.45)) { bond = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.5)) { bond = false }
        }
    }

    private func dessiner(_ g: inout GraphicsContext, _ taille: CGSize, t: Double, joie: Bool) {
        let paliers = style == .tison ? Palier.tison : Palier.meche
        let r = min(max(rang, 0), 4)
        let p = paliers[r]
        let R = p.w / 2
        let marge: CGFloat = 16
        let s = min(taille.width / (p.w + 2 * marge), taille.height / (p.h + R * 0.95 + 2 * marge))
        let respire = CGFloat(sin(t * 2.2)) * 4
        g.translateBy(x: taille.width / 2, y: taille.height - (R * 0.95 + marge) * s)
        g.scaleBy(x: s, y: s)
        g.translateBy(x: 0, y: respire)
        // Léger balancement autour de la base, pour que la flamme vive même au repos.
        g.rotate(by: .degrees(sin(t * 1.3) * 2.5))

        // Aura floue dès le Brasier.
        if p.aura > 0 {
            var a = g
            a.addFilter(.blur(radius: 10))
            a.opacity = 0.28 + 0.08 * p.aura
            a.fill(p.forme(t: t, ph: 2, dw: 1.22, dh: 1.25, dwob: 2.2, dv: 1.8)
                .offsetBy(dx: 0, dy: -p.h * 0.06), with: .color(p.glow))
        }

        let corps = p.forme(t: t)
        // Bord crème de l'autocollant.
        g.fill(corps, with: .color(Self.creme))
        g.stroke(corps, with: .color(Self.creme), style: StrokeStyle(lineWidth: 22, lineJoin: .round))

        // Lavis : fond, pigment accumulé au bord, cœur, seconde couche décalée.
        g.drawLayer { c in
            c.clip(to: corps)
            c.fill(corps, with: .color(p.ext))
            var bord = c
            bord.addFilter(.blur(radius: 3))
            bord.opacity = 0.5
            bord.stroke(corps, with: .color(p.int), lineWidth: 12)
            var coeur = c
            coeur.addFilter(.blur(radius: 0.8))
            coeur.fill(p.forme(t: t, k: 0.62, ph: 1.3).offsetBy(dx: 0, dy: R * 0.36), with: .color(p.int))
            var tache = c
            tache.addFilter(.blur(radius: 2))
            tache.opacity = 0.35
            tache.fill(p.forme(t: t * 0.7, k: 0.85, ph: 3).offsetBy(dx: R * 0.18, dy: R * 0.1), with: .color(p.int))
        }
        let trait = style == .tison ? Color(hex: 0x4A2216) : Color(hex: 0x6B4A2B)
        g.stroke(corps, with: .color(trait), style: StrokeStyle(lineWidth: 9, lineJoin: .round))

        visage(&g, R: R, r: r, t: t, joie: joie)
    }

    private func visage(_ g: inout GraphicsContext, R: CGFloat, r: Int, t: Double, joie: Bool) {
        let ex = R * 0.3, ey = R * 0.32, my = ey + 11
        let encre = Self.encre
        let trait = StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round)
        let dort = r == 0
        // Mèche s'éveille peu à peu : paupières lourdes au début, grands yeux au dernier niveau.
        let ouvertures: [CGFloat] = [0, 0.4, 0.65, 0.85, 1]
        let ouverture: CGFloat = style == .meche ? ouvertures[min(max(r, 0), 4)] : 1
        let cligne = t.truncatingRemainder(dividingBy: 4.2) < 0.13

        var yeux = Path()
        if joie {
            for x in [-ex - 6, ex - 6] {
                yeux.move(to: CGPoint(x: x, y: ey + 2))
                yeux.addQuadCurve(to: CGPoint(x: x + 12, y: ey + 2), control: CGPoint(x: x + 6, y: ey - 7))
            }
            g.stroke(yeux, with: .color(encre), style: trait)
        } else if dort || cligne {
            for x in [-ex - 6, ex - 6] {
                yeux.move(to: CGPoint(x: x, y: ey))
                yeux.addQuadCurve(to: CGPoint(x: x + 12, y: ey), control: CGPoint(x: x + 6, y: ey + 5))
            }
            g.stroke(yeux, with: .color(encre), style: trait)
        } else {
            for x in [-ex, ex] {
                g.fill(Path(ellipseIn: CGRect(x: x - 5, y: ey - 6.5 * ouverture, width: 10, height: 13 * ouverture)), with: .color(encre))
                g.fill(Path(ellipseIn: CGRect(x: x + 1.8 - 1.8, y: ey - 2.2 * ouverture - 1.8, width: 3.6, height: 3.6)), with: .color(.white))
            }
            if ouverture < 0.8 {
                var paupieres = Path()
                for x in [-ex, ex] {
                    paupieres.move(to: CGPoint(x: x - 7, y: ey - 6.5 * ouverture))
                    paupieres.addLine(to: CGPoint(x: x + 7, y: ey - 6.5 * ouverture))
                }
                g.stroke(paupieres, with: .color(encre), style: trait)
            }
            if style == .tison && (r == 2 || r == 3) {
                var sourcils = Path()
                sourcils.move(to: CGPoint(x: -ex - 8, y: ey - 14)); sourcils.addLine(to: CGPoint(x: -ex + 5, y: ey - 9))
                sourcils.move(to: CGPoint(x: ex + 8, y: ey - 14)); sourcils.addLine(to: CGPoint(x: ex - 5, y: ey - 9))
                g.stroke(sourcils, with: .color(encre), style: trait)
            }
        }

        var joues = g
        joues.addFilter(.blur(radius: 1))
        joues.opacity = 0.5
        for x in [-ex - 6, ex + 6] {
            joues.fill(Path(ellipseIn: CGRect(x: x - 7, y: my - 4, width: 14, height: 8)), with: .color(Color(hex: 0xFF6F4D)))
        }

        var bouche = Path()
        if r == 0 || style == .meche {
            bouche.move(to: CGPoint(x: -3, y: my))
            bouche.addQuadCurve(to: CGPoint(x: 3, y: my), control: CGPoint(x: 0, y: my + 2.5))
        } else {
            bouche.move(to: CGPoint(x: -7, y: my - 2))
            bouche.addQuadCurve(to: CGPoint(x: 7, y: my - 4), control: CGPoint(x: 1, y: my + 6))
        }
        g.stroke(bouche, with: .color(encre), style: StrokeStyle(lineWidth: 3, lineCap: .round))
    }
}
