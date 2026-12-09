import Foundation

/// Un verset désigné par sa référence ; le texte vient de la Bible choisie, hors ligne.
struct RefVerset: Hashable {
    let livre: String
    let chapitre: Int
    let verset: Int

    var reference: String { "\(livre == "Psaumes" ? "Psaume" : livre) \(chapitre):\(verset)" }

    func texte(_ v: Version) -> String? {
        let c = Chapitre(livre: Livres.index(livre), numero: chapitre)
        return Bible.versets(c, version: v).first { $0.0 == verset }?.1
    }
}

/// Les versets du jour (widgets) et de la semaine (à apprendre par cœur). Numérotation de la Segond 1910.
enum VersetsChoisis {
    private static let liste: [(String, Int, Int)] = [
        ("Jean", 3, 16), ("Psaumes", 23, 1), ("Philippiens", 4, 13), ("Ésaïe", 41, 10), ("Matthieu", 11, 28),
        ("Romains", 8, 28), ("Josué", 1, 9), ("Proverbes", 3, 5), ("Jérémie", 29, 11), ("Psaumes", 46, 2),
        ("Matthieu", 6, 33), ("Jean", 14, 6), ("Psaumes", 119, 105), ("2 Corinthiens", 12, 9), ("Romains", 12, 2),
        ("Galates", 5, 22), ("Hébreux", 11, 1), ("1 Pierre", 5, 7), ("Psaumes", 37, 5), ("Lamentations", 3, 22),
        ("Ésaïe", 40, 31), ("Jean", 15, 5), ("Matthieu", 5, 14), ("Psaumes", 27, 1), ("Romains", 15, 13),
        ("Philippiens", 4, 6), ("Psaumes", 34, 9), ("Jean", 8, 12), ("Michée", 6, 8), ("Psaumes", 91, 1),
        ("Jean", 10, 10), ("Éphésiens", 2, 8), ("Colossiens", 3, 23), ("Jacques", 1, 5), ("1 Jean", 4, 19),
        ("Psaumes", 139, 14), ("Proverbes", 16, 3), ("Hébreux", 13, 8), ("Psaumes", 63, 2), ("Matthieu", 6, 6),
        ("Jean", 16, 33), ("2 Timothée", 1, 7), ("Psaumes", 16, 11), ("Sophonie", 3, 17), ("Nombres", 6, 24),
        ("Psaumes", 121, 2), ("Jean", 11, 25), ("Romains", 5, 8), ("Psaumes", 51, 12), ("Matthieu", 7, 7),
        ("Psaumes", 4, 9), ("Deutéronome", 31, 8), ("Psaumes", 62, 2), ("Luc", 1, 37), ("Psaumes", 103, 2),
        ("Jean", 1, 5), ("Apocalypse", 3, 20), ("Hébreux", 4, 16), ("1 Corinthiens", 13, 4), ("Ésaïe", 43, 2)
    ]

    static let tous: [RefVerset] = liste.map { RefVerset(livre: $0.0, chapitre: $0.1, verset: $0.2) }

    static func duJour(_ date: Date) -> RefVerset {
        let n = Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0
        return tous[n % tous.count]
    }

    /// Change chaque lundi ; suit un autre ordre que le verset du jour.
    static func deLaSemaine(_ date: Date) -> RefVerset {
        let c = Calendar(identifier: .iso8601).dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        let n = (c.yearForWeekOfYear ?? 0) * 53 + (c.weekOfYear ?? 0)
        return tous[(n * 7) % tous.count]
    }
}
