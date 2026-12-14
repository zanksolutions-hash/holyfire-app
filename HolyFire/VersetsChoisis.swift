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
        ("Jean", 1, 5), ("Apocalypse", 3, 20), ("Hébreux", 4, 16), ("1 Corinthiens", 13, 4), ("Ésaïe", 43, 2),
        ("Romains", 10, 9), ("Romains", 6, 23), ("Romains", 8, 1), ("Romains", 8, 38), ("Romains", 12, 12),
        ("Jean", 13, 34), ("Jean", 14, 27), ("Jean", 14, 1), ("Jean", 6, 35), ("Jean", 15, 13),
        ("Jean", 20, 29), ("Matthieu", 5, 8), ("Matthieu", 5, 9), ("Matthieu", 28, 20), ("Matthieu", 22, 37),
        ("Matthieu", 6, 34), ("Marc", 10, 27), ("Marc", 11, 24), ("Luc", 6, 31), ("Luc", 11, 9),
        ("Actes", 1, 8), ("Actes", 16, 31), ("1 Corinthiens", 10, 13), ("1 Corinthiens", 16, 14), ("2 Corinthiens", 5, 17),
        ("2 Corinthiens", 4, 18), ("Galates", 2, 20), ("Galates", 6, 9), ("Éphésiens", 3, 20), ("Éphésiens", 4, 32),
        ("Éphésiens", 6, 10), ("Philippiens", 1, 6), ("Philippiens", 4, 7), ("Philippiens", 4, 19), ("Colossiens", 3, 2),
        ("1 Thessaloniciens", 5, 16), ("1 Thessaloniciens", 5, 18), ("2 Timothée", 3, 16), ("Hébreux", 10, 23), ("Hébreux", 12, 2),
        ("Jacques", 4, 8), ("1 Pierre", 2, 9), ("1 Jean", 1, 9), ("1 Jean", 4, 8), ("Proverbes", 4, 23),
        ("Proverbes", 18, 10), ("Ésaïe", 26, 3), ("Ésaïe", 53, 5), ("Ésaïe", 55, 8), ("Jérémie", 33, 3),
        ("Josué", 24, 15), ("Deutéronome", 6, 5), ("Psaumes", 118, 24), ("Psaumes", 37, 4), ("Psaumes", 145, 18),
        ("Psaumes", 100, 5), ("Psaumes", 30, 6), ("Néhémie", 8, 10), ("Exode", 14, 14), ("Psaumes", 56, 4)
    ]

    static let tous: [RefVerset] = liste.map { RefVerset(livre: $0.0, chapitre: $0.1, verset: $0.2) }

    static func duJour(_ date: Date) -> RefVerset {
        let n = Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0
        return tous[n % tous.count]
    }

    /// Les trois versets à apprendre aujourd'hui, dans un autre ordre que le verset du jour des widgets.
    static func troisDuJour(_ date: Date) -> [RefVerset] {
        let n = Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0
        return (0..<3).map { tous[((n * 3 + $0) * 7 + 5) % tous.count] }
    }

    /// Change chaque lundi ; suit un autre ordre que le verset du jour.
    static func deLaSemaine(_ date: Date) -> RefVerset {
        let c = Calendar(identifier: .iso8601).dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        let n = (c.yearForWeekOfYear ?? 0) * 53 + (c.weekOfYear ?? 0)
        return tous[(n * 7) % tous.count]
    }
}
