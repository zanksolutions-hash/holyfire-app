import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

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
