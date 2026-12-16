import SwiftUI

/// Le petit monde de la flamme : ciel qui suit l'heure, collines, foyer, et un décor qui s'enrichit à chaque niveau.
struct MondeFlamme: View {
    @EnvironmentObject var etat: Etat
    var hauteur: CGFloat = 440
    var arrondi: CGFloat = 32
    /// Hauteur du sol, en part de la hauteur.
    var sol: CGFloat = 0.74

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { ctx in
            let h = Calendar.current.component(.hour, from: ctx.date)
            let nuit = h < 6 || h >= 20
            let rang = etat.niveau.rang
            GeometryReader { g in
                let w = g.size.width
                let sol = hauteur * self.sol
                ZStack(alignment: .topLeading) {
                    ciel(h)
                    if nuit { Etoiles().frame(height: sol) }
                    astre(h, nuit: nuit).position(x: w * 0.8, y: hauteur * 0.16)
                    Colline(haut: 0.42, bosse: 0.18).fill(couleurLoin(nuit)).frame(height: hauteur)
                    Colline(haut: 0.58, bosse: 0.12, decalage: 0.35).fill(couleurMilieu(nuit)).frame(height: hauteur)
                    // Le plateau où brûle la flamme.
                    Ellipse().fill(couleurSol(nuit))
                        .frame(width: w * 1.5, height: hauteur * 0.5)
                        .position(x: w / 2, y: sol + hauteur * 0.2)
                    if rang >= 3 { Arbre().fill(couleurArbre(nuit)).frame(width: 70, height: 120).position(x: w * 0.14, y: sol - 40) }
                    if rang >= 4 { Arbre().fill(couleurArbre(nuit)).frame(width: 50, height: 86).position(x: w * 0.88, y: sol - 22) }
                    if rang >= 2 { Fleurs(nombre: rang * 3).frame(width: w, height: 30).position(x: w / 2, y: sol + 46) }
                    // Lueur au sol.
                    Ellipse().fill(RadialGradient(colors: [Style.orange.opacity(nuit ? 0.6 : 0.35), .clear],
                                                  center: .center, startRadius: 0, endRadius: 150))
                        .frame(width: 300, height: 110).position(x: w / 2, y: sol + 8)
                    Braises(nombre: 6 + rang * 2).frame(width: 220, height: sol - 30).position(x: w / 2, y: (sol - 30) / 2 + 10)
                    FlammeVue(largeur: 120 + CGFloat(rang) * 14, rang: rang, vigueur: etat.vigueur, interactive: true,
                              joyeuse: etat.gain != nil)
                        .frame(width: w, height: sol - 6, alignment: .bottom)
                    Foyer(rang: rang).frame(width: 150, height: 40).position(x: w / 2, y: sol + 4)
                    if let gain = etat.gain {
                        Text(gain).font(Style.titre(36)).foregroundStyle(Style.ambre)
                            .shadow(color: .black.opacity(0.3), radius: 6)
                            .position(x: w / 2, y: hauteur * 0.2)
                            .transition(.asymmetric(insertion: .scale.combined(with: .opacity), removal: .move(edge: .top).combined(with: .opacity)))
                    }
                }
                .animation(.spring(response: 0.5, dampingFraction: 0.6), value: etat.gain)
            }
            .frame(height: hauteur)
            .clipShape(RoundedRectangle(cornerRadius: arrondi, style: .continuous))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Ta flamme \(etat.niveau.nom) dans son petit monde. Touche-la pour la faire réagir.")
    }

    private func ciel(_ h: Int) -> LinearGradient {
        let c: [Color]
        switch h {
        case 6..<10: c = [Color(hex: 0xF7B98A), Color(hex: 0xFCE3C4)]
        case 10..<17: c = [Color(hex: 0x9FC9E8), Color(hex: 0xEAF1EC)]
        case 17..<20: c = [Color(hex: 0x6E4A7E), Color(hex: 0xF29A6B)]
        default: c = [Color(hex: 0x0E0D1A), Color(hex: 0x2B2650)]
        }
        return LinearGradient(colors: c, startPoint: .top, endPoint: .bottom)
    }

    private func astre(_ h: Int, nuit: Bool) -> some View {
        Circle()
            .fill(nuit ? Color(hex: 0xF3EBD3) : Color(hex: 0xFFE9A8))
            .frame(width: nuit ? 34 : 46, height: nuit ? 34 : 46)
            .shadow(color: (nuit ? Color.white : Style.ambre).opacity(0.6), radius: 18)
    }

    private func couleurLoin(_ n: Bool) -> Color { n ? Color(hex: 0x23203F) : Color(hex: 0x8FAE9A) }
    private func couleurMilieu(_ n: Bool) -> Color { n ? Color(hex: 0x1A1830) : Color(hex: 0x6F9479) }
    private func couleurSol(_ n: Bool) -> Color { n ? Color(hex: 0x15131F) : Color(hex: 0x5C7F62) }
    private func couleurArbre(_ n: Bool) -> Color { n ? Color(hex: 0x0F0E18) : Color(hex: 0x3F5F46) }
}

/// Une ligne de collines douces.
private struct Colline: Shape {
    var haut: CGFloat
    var bosse: CGFloat
    var decalage: CGFloat = 0

    func path(in r: CGRect) -> Path {
        var p = Path()
        let y = r.height * haut
        p.move(to: CGPoint(x: 0, y: r.height))
        p.addLine(to: CGPoint(x: 0, y: y))
        let n = 3
        for i in 0..<n {
            let x0 = r.width * CGFloat(i) / CGFloat(n)
            let x1 = r.width * CGFloat(i + 1) / CGFloat(n)
            let s = sin((CGFloat(i) + decalage) * 2.1)
            p.addQuadCurve(to: CGPoint(x: x1, y: y + s * r.height * 0.03),
                           control: CGPoint(x: (x0 + x1) / 2, y: y - r.height * bosse * (0.6 + 0.4 * abs(s))))
        }
        p.addLine(to: CGPoint(x: r.width, y: r.height))
        p.closeSubpath()
        return p
    }
}

/// Un sapin stylisé.
private struct Arbre: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        for i in 0..<3 {
            let top = r.height * CGFloat(i) * 0.22
            let bas = r.height * (0.45 + CGFloat(i) * 0.2)
            let l = r.width * (0.3 + CGFloat(i) * 0.2)
            p.move(to: CGPoint(x: r.midX, y: top))
            p.addLine(to: CGPoint(x: r.midX + l, y: bas))
            p.addLine(to: CGPoint(x: r.midX - l, y: bas))
            p.closeSubpath()
        }
        p.addRect(CGRect(x: r.midX - r.width * 0.07, y: r.height * 0.85, width: r.width * 0.14, height: r.height * 0.15))
        return p
    }
}

/// Le foyer : bûches croisées, puis cercle de pierres dès la Braise.
private struct Foyer: View {
    let rang: Int

    var body: some View {
        ZStack {
            Capsule().fill(Color(hex: 0x5A3A26)).frame(width: 110, height: 14).rotationEffect(.degrees(-10))
            Capsule().fill(Color(hex: 0x6E4630)).frame(width: 110, height: 14).rotationEffect(.degrees(10))
            if rang >= 1 {
                HStack(spacing: 4) {
                    ForEach(0..<7, id: \.self) { i in
                        Ellipse().fill(Color(hex: i % 2 == 0 ? 0x8C8478 : 0x6F685E))
                            .frame(width: 20, height: 13)
                            .offset(y: abs(CGFloat(i) - 3) * -2)
                    }
                }
                .offset(y: 10)
            }
        }
    }
}

/// Petites fleurs dans l'herbe, plus nombreuses avec le niveau.
private struct Fleurs: View {
    let nombre: Int

    var body: some View {
        Canvas { g, t in
            for i in 0..<nombre {
                let a = Double(i) * 2.399
                let x = t.width * (0.08 + 0.84 * CGFloat((sin(a) + 1) / 2))
                guard abs(x - t.width / 2) > 90 else { continue }
                let y = t.height * CGFloat((cos(a * 1.7) + 1) / 2)
                let c: Color = [Style.ambre, Style.peche, Color.white, Style.corail][i % 4]
                g.fill(Path(ellipseIn: CGRect(x: x - 3, y: y - 3, width: 6, height: 6)), with: .color(c.opacity(0.9)))
            }
        }
    }
}

/// Étoiles qui scintillent la nuit.
private struct Etoiles: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 15)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            Canvas { g, taille in
                for i in 0..<40 {
                    let a = Double(i) * 12.9898
                    let x = taille.width * CGFloat((sin(a) * 43758.5453).truncatingRemainder(dividingBy: 1).magnitude)
                    let y = taille.height * 0.7 * CGFloat((cos(a) * 24634.6345).truncatingRemainder(dividingBy: 1).magnitude)
                    let s = 0.5 + 0.5 * sin(t * (0.8 + Double(i % 5) * 0.3) + Double(i))
                    let r: CGFloat = i % 7 == 0 ? 2 : 1.2
                    g.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                           with: .color(.white.opacity(0.35 + 0.6 * s)))
                }
            }
        }
    }
}

/// Le choix de l'apparence de la flamme (Mèche, Tison ou Classique).
struct ChoixFlamme: View {
    @EnvironmentObject var etat: Etat
    @AppStorage(StyleFlamme.cle) private var styleFlamme = StyleFlamme.meche.rawValue

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ma flamme").font(Style.texte(16, .heavy)).foregroundStyle(Style.encre)
            HStack(spacing: 10) {
                ForEach(StyleFlamme.allCases) { st in
                    let choisi = styleFlamme == st.rawValue
                    Button {
                        Haptique.leger()
                        styleFlamme = st.rawValue
                    } label: {
                        VStack(spacing: 6) {
                            Group {
                                if st == .classique { FlammeSimple(rang: etat.niveau.rang) }
                                else { MascotteVue(style: st, rang: etat.niveau.rang) }
                            }
                            .frame(height: 72)
                            Text(st.nom).font(Style.texte(13, .heavy)).foregroundStyle(Style.encre)
                        }
                        .frame(maxWidth: .infinity, minHeight: 110)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Style.encre.opacity(choisi ? 0.08 : 0.03)))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(choisi ? Style.orange : .clear, lineWidth: 2))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Flamme \(st.nom)")
                    .accessibilityAddTraits(choisi ? .isSelected : [])
                }
            }
            Text((StyleFlamme(rawValue: styleFlamme) ?? .meche).description)
                .font(Style.texte(12, .medium)).foregroundStyle(Style.gris)
        }
    }
}

/// Rappel du moment en cours dans la Bible et la prière : ce qui reste à faire pour libérer les applis.
struct BandeauMoment: View {
    @EnvironmentObject var etat: Etat
    /// L'écran où l'on se trouve : la lecture ou la prière.
    let ici: Onglet
    var sombre = false

    var body: some View {
        if let m = etat.momentEnCours, etat.verrouAffiche {
            let restePriere = max(0, m.priereMin * 60 - etat.secondesPriere)
            let resteLecture = max(0, m.lectureMin * 60 - etat.secondesLecture)
            let resteIci = ici == .priere ? restePriere : resteLecture
            let resteAilleurs = ici == .priere ? resteLecture : restePriere
            HStack(spacing: 10) {
                Image(systemName: "lock.fill").font(.system(size: 13, weight: .bold)).foregroundStyle(Style.orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text(resteIci > 0 ? "Applis en pause" : "Ici, c'est fait").font(Style.texte(13, .heavy))
                    Text(detail(m, restePriere, resteLecture))
                        .font(Style.texte(12, .semibold)).opacity(0.7)
                }
                Spacer(minLength: 0)
                if resteIci == 0, resteAilleurs > 0 {
                    Button {
                        Haptique.leger()
                        Navigation.shared.demande = ici == .priere ? .bible : .priere
                    } label: {
                        Text(ici == .priere ? "Lire" : "Prier").font(Style.texte(13, .heavy))
                            .foregroundStyle(Color(hex: 0x1C1208))
                            .padding(.horizontal, 14).frame(height: 36)
                            .background(Capsule().fill(Style.feu))
                    }
                }
            }
            .foregroundStyle(sombre ? Color.white : Style.encre)
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(sombre ? Color.white.opacity(0.07) : Style.peche.opacity(0.6)))
        }
    }

    private func detail(_ m: Moment, _ p: Int, _ l: Int) -> String {
        var parts: [String] = []
        if m.priereMin > 0 { parts.append(p == 0 ? "prière faite" : "prière : encore \(minutes(p))") }
        if m.lectureMin > 0 { parts.append(l == 0 ? "lecture faite" : "lecture : encore \(minutes(l))") }
        let deux = m.priereMin > 0 && m.lectureMin > 0
        return parts.joined(separator: " · ") + (deux ? ". Il faut les deux pour libérer tes applis." : ".")
    }

    private func minutes(_ s: Int) -> String {
        let m = Int((Double(s) / 60).rounded(.up))
        return m <= 1 ? "1 min" : "\(m) min"
    }
}
