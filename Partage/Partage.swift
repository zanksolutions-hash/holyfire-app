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
    /// « toutes » : toutes les applis sauf les exceptions ; « choix » (défaut) : seulement les applis choisies.
    static let cleMode = "modeBlocage"
    /// Heure de fin du dernier moment fait ; un moment qui commence moins de 3 h après ne bloque pas.
    static let cleDernierMomentFini = "dernierMomentFini"
    static let dispense: TimeInterval = 3 * 3600
    static let cleExceptions = "exceptions"
    static let cleMoments = "moments"
    static let cleReveil = "reveil"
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

    /// Le verrou « dès le réveil » : posé pendant la nuit, il attend le premier regard sur le téléphone.
    static func reveil() -> Moment {
        guard let d = defaults.data(forKey: cleReveil),
              let m = try? JSONDecoder().decode(Moment.self, from: d) else { return Moment.reveilParDefaut }
        return m
    }

    static func enregistrerReveil(_ m: Moment) {
        if let d = try? JSONEncoder().encode(m) { defaults.set(d, forKey: cleReveil) }
    }

    /// Les moments programmés et le réveil, pour le moniteur et le planning.
    static func tousLesMoments() -> [Moment] { moments() + [reveil()] }

    static func momentEnCours() -> Moment? {
        guard defaults.bool(forKey: cleVerrouActif), let id = defaults.string(forKey: cleMomentEnCours) else { return nil }
        return id == Moment.idEssai ? .essai : tousLesMoments().first { $0.id == id }
    }

    /// Secondes arrondies à la minute du dessus.
    static func minutes(_ s: Int) -> Int { max(0, (s + 59) / 60) }

    /// « 2 min de prière et 5 min de lecture », ou nil s'il ne reste rien.
    static func resteTexte() -> String? {
        guard let m = momentEnCours() else { return nil }
        let p = minutes(m.priereMin * 60 - defaults.integer(forKey: cleSecondesPriere))
        let l = minutes(m.lectureMin * 60 - defaults.integer(forKey: cleSecondesLecture))
        var parts: [String] = []
        if p > 0 { parts.append("\(p) min de prière") }
        if l > 0 { parts.append("\(l) min de lecture") }
        return parts.isEmpty ? nil : parts.joined(separator: " et ")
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
    var estReveil: Bool { id == Moment.idReveil }

    static let idReveil = "reveil"
    /// Essai d'une minute pour comprendre le blocage : jamais programmé, jamais enregistré.
    static let idEssai = "essai"
    static let essai = Moment(id: idEssai, nom: "Essai", heure: 0, minute: 0, jours: [], priereMin: 1, lectureMin: 0, actif: false)
    var estEssai: Bool { id == Moment.idEssai }

    /// Les moments que le questionnaire règle (le réveil est à part).
    static let idsProgramme = ["matin", "midi", "travail", "soir"]

    var titre: String {
        if estEssai { return "Essai d'une minute" }
        let n = nom.lowercased()
        return ["réveil", "matin", "midi", "soir"].contains(n) ? "Moment du \(n)" : "Moment : \(nom)"
    }

    /// Allumé au départ : posé à 3 h, pendant le sommeil, pour que le premier regard du matin soit pour Dieu.
    static let reveilParDefaut = Moment(id: idReveil, nom: "Réveil", heure: 3, minute: 0, jours: [1, 2, 3, 4, 5, 6, 7],
                                        priereMin: 5, lectureMin: 5, actif: true)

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

    static var toutes: Bool { Partage.defaults.string(forKey: Partage.cleMode) == "toutes" }

    /// Applis toujours permises quand tout est bloqué.
    static func exceptions() -> FamilyActivitySelection? {
        guard let d = Partage.defaults.data(forKey: Partage.cleExceptions) else { return nil }
        return try? JSONDecoder().decode(FamilyActivitySelection.self, from: d)
    }

    /// Les applis précises mises en pause (vide quand tout est bloqué).
    static func applisBloquees() -> Set<ApplicationToken> {
        toutes ? [] : (selection()?.applicationTokens ?? [])
    }

    static func poser() {
        let store = ManagedSettingsStore(named: .holyfire)
        if toutes {
            // Holy Fire elle-même n'est jamais bloquée par son propre voile.
            store.shield.applications = nil
            store.shield.applicationCategories = .all(except: exceptions()?.applicationTokens ?? [])
            store.shield.webDomains = nil
            return
        }
        guard let s = selection() else { return }
        store.shield.applications = s.applicationTokens.isEmpty ? nil : s.applicationTokens
        store.shield.applicationCategories = s.categoryTokens.isEmpty ? nil : .specific(s.categoryTokens)
        store.shield.webDomains = s.webDomainTokens.isEmpty ? nil : s.webDomainTokens
    }

    static func lever() {
        ManagedSettingsStore(named: .holyfire).clearAllSettings()
    }
}
