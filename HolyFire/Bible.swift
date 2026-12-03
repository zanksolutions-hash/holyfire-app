import Foundation

/// Les versions fournies dans l'appli, toutes libres de droits et lisibles hors ligne.
enum Version: String, CaseIterable, Identifiable {
    case ls1910, darby, martin, kjv, web

    var id: String { rawValue }

    var nom: String {
        switch self {
        case .ls1910: return "Louis Segond 1910"
        case .darby: return "Darby 1885"
        case .martin: return "Martin 1744"
        case .kjv: return "King James Version"
        case .web: return "World English Bible"
        }
    }

    var court: String {
        switch self {
        case .ls1910: return "Segond 1910"
        case .darby: return "Darby"
        case .martin: return "Martin"
        case .kjv: return "KJV"
        case .web: return "WEB"
        }
    }

    var langue: String {
        switch self {
        case .ls1910, .darby, .martin: return "Français"
        case .kjv, .web: return "English"
        }
    }
}

/// Les 66 livres, dans l'ordre protestant.
enum Livres {
    static let noms = [
        "Genèse", "Exode", "Lévitique", "Nombres", "Deutéronome", "Josué", "Juges", "Ruth",
        "1 Samuel", "2 Samuel", "1 Rois", "2 Rois", "1 Chroniques", "2 Chroniques", "Esdras", "Néhémie",
        "Esther", "Job", "Psaumes", "Proverbes", "Ecclésiaste", "Cantique des cantiques", "Ésaïe", "Jérémie",
        "Lamentations", "Ézéchiel", "Daniel", "Osée", "Joël", "Amos", "Abdias", "Jonas", "Michée", "Nahum",
        "Habacuc", "Sophonie", "Aggée", "Zacharie", "Malachie",
        "Matthieu", "Marc", "Luc", "Jean", "Actes", "Romains", "1 Corinthiens", "2 Corinthiens", "Galates",
        "Éphésiens", "Philippiens", "Colossiens", "1 Thessaloniciens", "2 Thessaloniciens", "1 Timothée",
        "2 Timothée", "Tite", "Philémon", "Hébreux", "Jacques", "1 Pierre", "2 Pierre", "1 Jean", "2 Jean",
        "3 Jean", "Jude", "Apocalypse"
    ]

    static let chapitres = [
        50, 40, 27, 36, 34, 24, 21, 4, 31, 24, 22, 25, 29, 36, 10, 13, 10, 42, 150, 31, 12, 8, 66, 52, 5,
        48, 12, 14, 3, 9, 1, 4, 7, 3, 3, 3, 2, 14, 4,
        28, 16, 24, 21, 28, 16, 16, 13, 6, 6, 4, 4, 5, 3, 6, 4, 3, 1, 13, 5, 5, 3, 5, 1, 1, 1, 22
    ]

    static let psaumes = 18, proverbes = 19, matthieu = 39, marc = 40, luc = 41, jean = 42
    static let ancienTestament = 0..<39, nouveauTestament = 39..<66

    static func index(_ nom: String) -> Int { noms.firstIndex(of: nom) ?? 0 }
}

/// Un chapitre à lire (livre compté à partir de 0, chapitre à partir de 1).
struct Chapitre: Hashable {
    let livre: Int
    let numero: Int

    var reference: String {
        let nom = livre == Livres.psaumes ? "Psaume" : Livres.noms[livre]
        return "\(nom) \(numero)"
    }
}

/// Textes chargés depuis l'appli (HolyFire/Bibles), gardés en mémoire après la première lecture.
enum Bible {
    private static var cache: [Version: [[[String]]]] = [:]
    private static let verrou = NSLock()

    /// Charge une version (quelques dixièmes de seconde la première fois) : à appeler hors du fil principal.
    static func charger(_ v: Version) -> [[[String]]] {
        verrou.lock(); defer { verrou.unlock() }
        if let t = cache[v] { return t }
        guard let url = Bundle.main.url(forResource: v.rawValue, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let t = try? JSONDecoder().decode([[[String]]].self, from: data) else { return [] }
        cache[v] = t
        return t
    }

    /// Les versets d'un chapitre : numéro et texte, sans les versets absents de cette version.
    static func versets(_ c: Chapitre, version v: Version) -> [(Int, String)] {
        let t = charger(v)
        guard c.livre < t.count, c.numero >= 1, c.numero <= t[c.livre].count else { return [] }
        return t[c.livre][c.numero - 1].enumerated().compactMap { $0.element.isEmpty ? nil : ($0.offset + 1, $0.element) }
    }
}
