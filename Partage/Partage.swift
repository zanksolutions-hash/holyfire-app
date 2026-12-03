// Code commun à l'appli et à ses deux extensions (moniteur et bouclier).
// Tout passe par le groupe d'applis : l'appli écrit les moments et les applis choisies,
// le moniteur pose le verrou à l'heure prévue, l'appli le lève quand le temps avec Dieu est fait.
import Foundation
import FamilyControls
import ManagedSettings

enum Partage {
    static let groupe = "group.be.zanksolutions.holyfire"
    static var defaults: UserDefaults { UserDefaults(suiteName: groupe) ?? .standard }

    static let cleSelection = "selection"
    static let cleMoments = "moments"
    static let cleVerrouActif = "verrouActif"
    static let cleMomentEnCours = "momentEnCours"
    static let cleSecondesPriere = "secondesPriere"
    static let cleSecondesLecture = "secondesLecture"
    static let cleJokerJusqua = "jokerJusqua"
    static let activiteJoker = "joker"
    static let prefixeMoment = "moment-"

    static func moments() -> [Moment] {
        guard let d = defaults.data(forKey: cleMoments),
              let m = try? JSONDecoder().decode([Moment].self, from: d) else { return [] }
        return m
    }

    static func enregistrerMoments(_ m: [Moment]) {
        if let d = try? JSONEncoder().encode(m) { defaults.set(d, forKey: cleMoments) }
    }

    /// Ouvre un moment : verrou actif, compteurs remis à zéro.
    static func ouvrirMoment(_ id: String) {
        let d = defaults
        d.set(true, forKey: cleVerrouActif)
        d.set(id, forKey: cleMomentEnCours)
        d.set(0, forKey: cleSecondesPriere)
        d.set(0, forKey: cleSecondesLecture)
        d.removeObject(forKey: cleJokerJusqua)
    }
}

/// Un moment avec Dieu programmé à l'avance.
struct Moment: Codable, Identifiable, Equatable {
    var id: String
    var nom: String
    var heure: Int
    var minute: Int
    /// Jours de la semaine au format de Calendar : 1 = dimanche, 2 = lundi … 7 = samedi.
    var jours: [Int]
    var priereMin: Int
    var lectureMin: Int
    var actif: Bool

    var heureTexte: String { "\(heure):" + String(format: "%02d", minute) }
    var dureeTotale: Int { priereMin + lectureMin }

    static let parDefaut: [Moment] = [
        Moment(id: "matin", nom: "Matin", heure: 6, minute: 30, jours: [1, 2, 3, 4, 5, 6, 7], priereMin: 10, lectureMin: 5, actif: true),
        Moment(id: "midi", nom: "Midi", heure: 12, minute: 30, jours: [2, 3, 4, 5, 6], priereMin: 3, lectureMin: 0, actif: true),
        Moment(id: "soir", nom: "Soir", heure: 21, minute: 30, jours: [1, 2, 3, 4, 5, 6, 7], priereMin: 5, lectureMin: 0, actif: false)
    ]
}

extension ManagedSettingsStore.Name {
    static let holyfire = Self("holyfire")
}

/// Pose et lève le voile sur les applis choisies.
enum Bouclier {
    static func selection() -> FamilyActivitySelection? {
        guard let d = Partage.defaults.data(forKey: Partage.cleSelection) else { return nil }
        return try? JSONDecoder().decode(FamilyActivitySelection.self, from: d)
    }

    static func poser() {
        guard let s = selection() else { return }
        let store = ManagedSettingsStore(named: .holyfire)
        store.shield.applications = s.applicationTokens.isEmpty ? nil : s.applicationTokens
        store.shield.applicationCategories = s.categoryTokens.isEmpty ? nil : .specific(s.categoryTokens)
        store.shield.webDomains = s.webDomainTokens.isEmpty ? nil : s.webDomainTokens
    }

    static func lever() {
        ManagedSettingsStore(named: .holyfire).clearAllSettings()
    }
}
