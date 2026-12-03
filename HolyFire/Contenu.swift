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
        case .lecture: return "Plan de lecture"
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

/// Un plan de lecture : une liste de jours, chaque jour un ou plusieurs chapitres.
struct PlanLecture: Identifiable {
    let id: String
    let titre: String
    let resume: String
    let jours: [[Chapitre]]

    var duree: Int { jours.count }

    func lecture(jour: Int) -> [Chapitre] { jours[min(max(jour, 1), duree) - 1] }

    func reference(jour: Int) -> String {
        let l = lecture(jour: jour)
        guard let premier = l.first, let dernier = l.last else { return "" }
        if l.count == 1 { return premier.reference }
        if premier.livre == dernier.livre { return "\(premier.reference)-\(dernier.numero)" }
        return "\(premier.reference) à \(dernier.reference)"
    }

    static let parDefaut = "psaumes-soif"

    static func avecId(_ id: String) -> PlanLecture { tous.first { $0.id == id } ?? tous[0] }

    static let tous: [PlanLecture] = [
        PlanLecture(id: "psaumes-soif", titre: "Psaumes de la soif", resume: "30 jours · un psaume par jour",
                    jours: [63, 42, 84, 27, 23, 46, 91, 121, 139, 103, 34, 16, 62, 130, 51,
                            32, 40, 86, 90, 145, 116, 18, 31, 73, 1, 19, 36, 57, 61, 143]
                        .map { [Chapitre(livre: Livres.psaumes, numero: $0)] }),
        livre("jean", "L'Évangile de Jean", Livres.jean),
        livre("marc", "L'Évangile de Marc", Livres.marc),
        livre("proverbes", "Proverbes, un par jour", Livres.proverbes),
        PlanLecture(id: "confiance", titre: "Quand j'ai peur", resume: "7 jours · confiance en Dieu",
                    jours: [("Psaumes", 23), ("Psaumes", 27), ("Psaumes", 46), ("Ésaïe", 41),
                            ("Matthieu", 6), ("Jean", 14), ("Philippiens", 4)]
                        .map { [Chapitre(livre: Livres.index($0.0), numero: $0.1)] }),
        PlanLecture(id: "pardon", titre: "Le pardon", resume: "7 jours · recevoir et donner",
                    jours: [("Psaumes", 51), ("Psaumes", 32), ("Luc", 15), ("Matthieu", 18),
                            ("Genèse", 50), ("Éphésiens", 4), ("1 Jean", 1)]
                        .map { [Chapitre(livre: Livres.index($0.0), numero: $0.1)] }),
        repartir("evangiles", "Les quatre Évangiles", Array(Livres.matthieu...Livres.jean), jours: 89),
        repartir("nt-90", "Le Nouveau Testament", Array(Livres.nouveauTestament), jours: 90),
        repartir("psaumes-150", "Tous les Psaumes", [Livres.psaumes], jours: 150),
        repartir("bible-1-an", "La Bible en un an", Array(0..<66), jours: 365)
    ]

    /// Un livre entier, un chapitre par jour.
    private static func livre(_ id: String, _ titre: String, _ l: Int) -> PlanLecture {
        repartir(id, titre, [l], jours: Livres.chapitres[l])
    }

    /// Les chapitres des livres donnés, répartis le plus également possible sur le nombre de jours.
    private static func repartir(_ id: String, _ titre: String, _ livres: [Int], jours n: Int) -> PlanLecture {
        let tous = livres.flatMap { l in (1...Livres.chapitres[l]).map { Chapitre(livre: l, numero: $0) } }
        var jours: [[Chapitre]] = []
        var debut = 0
        for j in 0..<n {
            let fin = tous.count * (j + 1) / n
            jours.append(Array(tous[debut..<fin]))
            debut = fin
        }
        let parJour = Double(tous.count) / Double(n)
        let rythme = parJour <= 1 ? "un chapitre par jour" : String(format: "%.0f chapitres par jour environ", parJour.rounded())
        return PlanLecture(id: id, titre: titre, resume: "\(n) jours · \(rythme)", jours: jours)
    }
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
