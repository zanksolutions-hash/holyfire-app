import SwiftUI

/// Les cinq niveaux de la flamme.
struct Niveau: Identifiable, Equatable {
    let rang: Int
    let nom: String
    let seuil: Int
    var id: Int { rang }

    static let tous: [Niveau] = [
        Niveau(rang: 0, nom: "Étincelle", seuil: 0),
        Niveau(rang: 1, nom: "Braise", seuil: 150),
        Niveau(rang: 2, nom: "Flambeau", seuil: 400),
        Niveau(rang: 3, nom: "Feu", seuil: 800),
        Niveau(rang: 4, nom: "Buisson ardent", seuil: 1500)
    ]

    static func pour(_ xp: Int) -> Niveau { tous.last(where: { xp >= $0.seuil }) ?? tous[0] }

    var suivant: Niveau? { rang < 4 ? Niveau.tous[rang + 1] : nil }

    /// Bas et haut du dégradé de la flamme.
    var couleurs: (Color, Color) {
        switch rang {
        case 0: return (Color(hex: 0xFFC24D), Color(hex: 0xFFE9A8))
        case 1: return (Color(hex: 0xFF7A2E), Color(hex: 0xFFC24D))
        case 2: return (Color(hex: 0xFF4D2E), Color(hex: 0xFFB547))
        case 3: return (Color(hex: 0xE8321E), Color(hex: 0xFF9A3D))
        default: return (Color(hex: 0xC4210F), Color(hex: 0xFF7A2E))
        }
    }

    var recompense: String {
        switch rang {
        case 1: return "Un joker de plus cette semaine"
        case 2: return "Un joker de plus et le badge Flambeau"
        case 3: return "Ta flamme a maintenant trois langues, et un joker de plus"
        default: return "La flamme la plus haute, et un joker de plus"
        }
    }
}

/// Les trois missions du jour qui alimentent la flamme.
enum Mission: String, CaseIterable, Identifiable {
    case lecture, priere, examen
    var id: String { rawValue }

    var xp: Int {
        switch self {
        case .lecture: return 20
        case .priere: return 30
        case .examen: return 15
        }
    }
    var titre: String {
        switch self {
        case .lecture: return "Lire le passage du jour"
        case .priere: return "Prière guidée"
        case .examen: return "Examen du soir"
        }
    }
    var sousTitre: String {
        switch self {
        case .lecture: return "Plan de 30 jours"
        case .priere: return "5 étapes"
        case .examen: return "2 min avant de dormir"
        }
    }
    var lettre: String {
        switch self {
        case .lecture: return "L"
        case .priere: return "P"
        case .examen: return "S"
        }
    }
    var couleurs: (Color, Color) {
        switch self {
        case .lecture: return (Style.peche, Style.rouge)
        case .priere: return (Style.sauge, Style.vert)
        case .examen: return (Style.lavande, Style.indigo)
        }
    }
}

/// Les étapes de la prière guidée.
struct EtapePriere {
    let nom: String
    let invitation: String

    static let toutes: [EtapePriere] = [
        EtapePriere(nom: "Louange", invitation: "Commence par lui dire qui il est pour toi."),
        EtapePriere(nom: "Merci", invitation: "Nomme trois choses reçues depuis hier."),
        EtapePriere(nom: "Pardon", invitation: "Dépose ce qui pèse, sans te justifier."),
        EtapePriere(nom: "Demandes", invitation: "Présente-lui tes sujets, un par un."),
        EtapePriere(nom: "Écoute", invitation: "Reste en silence. Laisse-le te parler.")
    ]
}

/// Un jour du plan de lecture.
struct Passage {
    let reference: String
    /// Texte Louis Segond 1910 (domaine public), quand il est fourni dans l'appli.
    let versets: [(Int, String)]
}

enum Plan {
    static let titre = "Psaumes de la soif"
    static let jours = 30

    static let psaumes = [63, 42, 84, 27, 23, 46, 91, 121, 139, 103, 34, 16, 62, 130, 51,
                          32, 40, 86, 90, 145, 116, 18, 31, 73, 1, 19, 36, 57, 61, 143]

    static func passage(jour: Int) -> Passage {
        let n = psaumes[min(max(jour, 1), jours) - 1]
        return Passage(reference: "Psaume \(n)", versets: n == 63 ? psaume63 : [])
    }

    static let psaume63: [(Int, String)] = [
        (2, "O Dieu! tu es mon Dieu, je te cherche; Mon âme a soif de toi, mon corps soupire après toi, Dans une terre aride, desséchée, sans eau."),
        (3, "Ainsi je te contemple dans le sanctuaire, Pour voir ta puissance et ta gloire."),
        (4, "Car ta bonté vaut mieux que la vie: Mes lèvres célèbrent tes louanges."),
        (5, "Je te bénirai donc toute ma vie, J'élèverai mes mains en ton nom."),
        (6, "Mon âme sera rassasiée comme de mets gras et succulents, Et, avec des cris de joie sur les lèvres, ma bouche te célébrera."),
        (7, "Lorsque je pense à toi sur ma couche, Je médite sur toi pendant les veilles de la nuit."),
        (8, "Car tu es mon secours, Et je suis dans l'allégresse à l'ombre de tes ailes."),
        (9, "Mon âme est attachée à toi; Ta droite me soutient.")
    ]
}

enum Jour {
    private static let format: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func cle(_ date: Date) -> String { format.string(from: date) }
    static var aujourdhui: String { cle(Date()) }
    static var hier: String { cle(Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()) }
    static var semaine: String {
        let c = Calendar(identifier: .iso8601)
        let comp = c.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date())
        return "\(comp.yearForWeekOfYear ?? 0)-\(comp.weekOfYear ?? 0)"
    }

    /// Les 7 derniers jours, du plus ancien à aujourd'hui.
    struct Case: Identifiable {
        let lettre: String
        let cle: String
        var id: String { cle }
    }

    static var semaineGlissante: [Case] {
        let lettres = ["D", "L", "M", "M", "J", "V", "S"]
        return (0..<7).reversed().map { decalage in
            let d = Calendar.current.date(byAdding: .day, value: -decalage, to: Date()) ?? Date()
            let j = Calendar.current.component(.weekday, from: d)
            return Case(lettre: lettres[j - 1], cle: cle(d))
        }
    }

    static var dateLongue: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "fr_BE")
        f.dateFormat = "EEEE d MMMM"
        return f.string(from: Date()).capitalized(with: Locale(identifier: "fr_BE"))
    }
}
