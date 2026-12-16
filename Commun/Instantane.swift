// Ce que l'appli laisse dans le groupe d'applis pour ses widgets : la flamme, la série, les versets à venir.
import Foundation

struct VersetJour: Codable, Hashable {
    var jour: String
    var reference: String
    var texte: String
}

/// Un moment actif, réduit à ce que le widget affiche.
struct MomentCourt: Codable, Equatable {
    var nom: String
    var heure: Int
    var minute: Int
    /// 1 = dimanche, comme Calendar.
    var jours: [Int]
    var priere: Int
    var lecture: Int
    var reveil: Bool

    var heureTexte: String { "\(heure):" + String(format: "%02d", minute) }

    var duree: String {
        var parts: [String] = []
        if priere > 0 { parts.append("\(priere) min de prière") }
        if lecture > 0 { parts.append("\(lecture) min de lecture") }
        return parts.joined(separator: ", ")
    }

    func prochaine(apres date: Date) -> Date? {
        jours.compactMap {
            Calendar.current.nextDate(after: date, matching: DateComponents(hour: heure, minute: minute, weekday: $0),
                                      matchingPolicy: .nextTime)
        }.min()
    }

    static func prochain(_ liste: [MomentCourt], apres date: Date) -> (MomentCourt, Date)? {
        var mieux: (MomentCourt, Date)?
        for m in liste {
            guard let q = m.prochaine(apres: date) else { continue }
            if let b = mieux, b.1 <= q { continue }
            mieux = (m, q)
        }
        return mieux
    }

    /// « Midi, 12:30 », « Soir, demain 22:00 », « Réveil, au prochain lever ».
    func quand(_ date: Date, depuis: Date) -> String {
        if reveil { return "\(nom), au prochain lever" }
        let cal = Calendar.current
        if cal.isDate(date, inSameDayAs: depuis) { return "\(nom), \(heureTexte)" }
        if let demain = cal.date(byAdding: .day, value: 1, to: depuis), cal.isDate(date, inSameDayAs: demain) {
            return "\(nom), demain \(heureTexte)"
        }
        let f = DateFormatter()
        f.locale = Locale(identifier: "fr_BE")
        f.dateFormat = "EEEE"
        return "\(nom), \(f.string(from: date)) \(heureTexte)"
    }
}

struct Instantane: Codable, Equatable {
    var serie = 0
    var rang = 0
    var niveau = "Étincelle"
    /// Missions faites le jour `jour`.
    var missions = 0
    var jour = ""
    /// Dernier jour passé avec Dieu.
    var dernierJour = ""
    var prochainMoment: String? = nil
    var versets: [VersetJour] = []
    /// Optionnel : un instantané écrit par une version plus ancienne se relit sans perte.
    var moments: [MomentCourt]? = nil
    var binomePrenom: String? = nil
    var binomeSerie: Int? = nil
    var binomeRang: Int? = nil
    var binomeDernierJour: String? = nil

    static let groupe = "group.be.zanksolutions.holyfire"
    static let cle = "instantane"
    static var defaults: UserDefaults { UserDefaults(suiteName: groupe) ?? .standard }

    static func lire() -> Instantane {
        guard let d = defaults.data(forKey: cle), let i = try? JSONDecoder().decode(Instantane.self, from: d) else { return Instantane() }
        return i
    }

    /// Enregistre et dit si quelque chose a changé (pour ne recharger les widgets qu'à bon escient).
    @discardableResult
    func ecrire() -> Bool {
        guard let d = try? JSONEncoder().encode(self) else { return false }
        if Instantane.defaults.data(forKey: Instantane.cle) == d { return false }
        Instantane.defaults.set(d, forKey: Instantane.cle)
        return true
    }

    func verset(pour date: Date) -> VersetJour? {
        let k = CleJour.de(date)
        return versets.first { $0.jour == k } ?? versets.last
    }

    func missions(pour date: Date) -> Int { jour == CleJour.de(date) ? missions : 0 }

    /// 1 si la flamme a été nourrie ce jour-là, un peu pâle la veille, plus pâle ensuite (jamais éteinte).
    static func vigueur(dernierJour: String, pour date: Date) -> Double {
        if dernierJour.isEmpty { return 0.8 }
        if dernierJour == CleJour.de(date) { return 1 }
        if dernierJour == CleJour.decale(date, jours: -1) { return 0.8 }
        return 0.6
    }

    func vigueur(pour date: Date) -> Double { Instantane.vigueur(dernierJour: dernierJour, pour: date) }

    func serie(pour date: Date) -> Int { vigueur(pour: date) >= 0.8 ? serie : 0 }
}
