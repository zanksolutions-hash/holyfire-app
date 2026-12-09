import SwiftUI

enum Style {
    static let creme = Color(hex: 0xF6F1EA)
    static let encre = Color(hex: 0x1C1B22)
    static let gris = Color(hex: 0x6B6872)
    static let nuit = Color(hex: 0x121117)
    static let corail = Color(hex: 0xFF4D2E)
    static let orange = Color(hex: 0xFF5A36)
    static let rouge = Color(hex: 0xE2482A)
    static let ambre = Color(hex: 0xFFB547)
    static let or = Color(hex: 0xFFC24D)
    static let pale = Color(hex: 0xFFF1C2)
    static let peche = Color(hex: 0xFFDCCB)
    static let sauge = Color(hex: 0xD9E8DF)
    static let lavande = Color(hex: 0xE3E1F0)
    static let sable = Color(hex: 0xF1ECE4)
    static let brun = Color(hex: 0x6B4A3E)
    static let vert = Color(hex: 0x2F6B4F)
    static let indigo = Color(hex: 0x3F3B6B)

    static let feu = LinearGradient(colors: [corail, ambre], startPoint: .leading, endPoint: .trailing)
    static let feuOblique = LinearGradient(colors: [ambre, corail], startPoint: .topLeading, endPoint: .bottomTrailing)

    /// Teinte du haut de l'écran selon l'heure : doré le matin, crème le jour, pêche le soir, lavande la nuit.
    static func ciel(_ heure: Int) -> Color {
        switch heure {
        case 5..<11: return Color(hex: 0xFBE8C6)
        case 11..<17: return Color(hex: 0xF4EDE2)
        case 17..<21: return Color(hex: 0xF8D6C0)
        default: return Color(hex: 0xDEDBEC)
        }
    }

    static func titre(_ taille: CGFloat) -> Font { .system(size: taille, weight: .heavy, design: .rounded) }
    static func texte(_ taille: CGFloat, _ poids: Font.Weight = .semibold) -> Font { .system(size: taille, weight: poids, design: .rounded) }
    static func verset(_ taille: CGFloat) -> Font { .system(size: taille, weight: .regular, design: .serif) }
}

/// Carte arrondie de l'appli.
struct Carte<Contenu: View>: View {
    var fond: Color = .white
    var rayon: CGFloat = 26
    var marge: CGFloat = 18
    @ViewBuilder var contenu: Contenu

    var body: some View {
        contenu
            .padding(marge)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: rayon, style: .continuous).fill(fond))
    }
}

/// Gros bouton en dégradé de feu.
struct BoutonFeu: View {
    var titre: String
    var actif: Bool = true
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(titre)
                .font(Style.texte(16, .heavy))
                .foregroundStyle(Color(hex: 0x1C1208))
                .frame(maxWidth: .infinity, minHeight: 58)
                .background(Capsule().fill(Style.feu))
                .opacity(actif ? 1 : 0.4)
        }
        .disabled(!actif)
    }
}

/// Pastille arrondie.
struct Pastille: View {
    var texte: String
    var fond: Color = Style.sable
    var couleur: Color = Style.encre

    var body: some View {
        Text(texte)
            .font(Style.texte(13, .bold))
            .foregroundStyle(couleur)
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(Capsule().fill(fond))
    }
}

/// Bouton rond de retour (ou de fermeture avec l'icône xmark), présent en haut de chaque écran.
struct BoutonRetour: View {
    var icone = "chevron.left"
    var sombre = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icone).font(.system(size: 17, weight: .bold))
                .foregroundStyle(sombre ? Color.white : Style.encre)
                .frame(width: 44, height: 44)
                .background(Circle().fill(sombre ? Color.white.opacity(0.08) : Color.white))
        }
        .accessibilityLabel(icone == "xmark" ? "Fermer" : "Retour")
    }
}

/// Le fond de l'appli, qui suit l'heure du jour.
struct FondDuJour: View {
    var body: some View {
        TimelineView(.everyMinute) { ctx in
            let h = Calendar.current.component(.hour, from: ctx.date)
            LinearGradient(colors: [Style.ciel(h), Style.creme], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.55))
                .animation(.easeInOut(duration: 2), value: h)
        }
        .ignoresSafeArea()
    }
}

/// Bandeau qui descend du haut de l'écran.
struct Bandeau: View {
    var texte: String

    var body: some View {
        HStack(spacing: 10) {
            FlammeSimple(rang: 2).frame(height: 22)
            Text(texte).font(Style.texte(14, .heavy)).foregroundStyle(.white)
        }
        .padding(.horizontal, 18).padding(.vertical, 12)
        .background(Capsule().fill(Style.encre).shadow(color: .black.opacity(0.25), radius: 14, y: 8))
    }
}

/// Disposition en lignes qui passent à la ligne (pastilles, morceaux de verset).
struct Flux: Layout {
    var espace: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let largeur = proposal.width ?? 320
        var x: CGFloat = 0, y: CGFloat = 0, ligne: CGFloat = 0
        for s in subviews {
            let t = s.sizeThatFits(.unspecified)
            if x > 0 && x + t.width > largeur { x = 0; y += ligne + espace; ligne = 0 }
            x += t.width + espace
            ligne = max(ligne, t.height)
        }
        return CGSize(width: largeur, height: y + ligne)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, ligne: CGFloat = 0
        for s in subviews {
            let t = s.sizeThatFits(.unspecified)
            if x > bounds.minX && x + t.width > bounds.maxX { x = bounds.minX; y += ligne + espace; ligne = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(t))
            x += t.width + espace
            ligne = max(ligne, t.height)
        }
    }
}
