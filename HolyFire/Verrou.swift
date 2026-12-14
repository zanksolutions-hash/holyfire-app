import SwiftUI
import FamilyControls
import DeviceActivity

#if VERROU
let verrouDisponible = true
#else
let verrouDisponible = false
#endif

/// Autorisation Temps d'écran, choix des applis et programmation des moments.
@MainActor
final class Verrou: ObservableObject {
    @Published var autorise = false
    @Published var erreur: String?
    @Published var selection = FamilyActivitySelection() {
        didSet {
            if let data = try? JSONEncoder().encode(selection) {
                Partage.defaults.set(data, forKey: Partage.cleSelection)
            }
            // Sans ça, un moment déjà en cours gardait l'ancien voile (par exemple tout bloqué).
            reposerSiActif()
        }
    }

    @Published var toutes = Bouclier.toutes {
        didSet {
            Partage.defaults.set(toutes ? "toutes" : "choix", forKey: Partage.cleMode)
            reposerSiActif()
        }
    }
    @Published var exceptions = FamilyActivitySelection() {
        didSet {
            if let data = try? JSONEncoder().encode(exceptions) {
                Partage.defaults.set(data, forKey: Partage.cleExceptions)
            }
            reposerSiActif()
        }
    }

    /// Un moment en cours suit tout de suite le nouveau réglage.
    private func reposerSiActif() {
        let d = Partage.defaults
        guard d.bool(forKey: Partage.cleVerrouActif) else { return }
        if let j = d.object(forKey: Partage.cleJokerJusqua) as? Date, j > Date() { return }
        Bouclier.lever()
        Bouclier.poser()
    }

    init() {
        if let e = Bouclier.exceptions() { exceptions = e }
        if let s = Bouclier.selection() { selection = s }
        rafraichirAutorisation()
    }

    var nombreChoisis: Int { selection.applicationTokens.count + selection.categoryTokens.count }
    var nombreExceptions: Int { exceptions.applicationTokens.count }
    /// Le verrou a quelque chose à mettre en pause.
    var pret: Bool { toutes || nombreChoisis > 0 }

    func rafraichirAutorisation() {
        autorise = verrouDisponible && AuthorizationCenter.shared.authorizationStatus == .approved
    }

    func demander() async {
        guard verrouDisponible else { return }
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            erreur = nil
        } catch {
            erreur = "Temps d'écran n'a pas été autorisé. Tu peux réessayer depuis Moments."
        }
        rafraichirAutorisation()
    }

    /// Une activité quotidienne par moment ; le moniteur vérifie le jour de la semaine.
    func planifier(_ moments: [Moment]) {
        guard autorise else { return }
        let centre = DeviceActivityCenter()
        let anciens = centre.activities.filter { $0.rawValue.hasPrefix(Partage.prefixeMoment) }
        if !anciens.isEmpty { centre.stopMonitoring(anciens) }
        for m in moments where m.actif && m.dureeTotale > 0 {
            let fin = (m.heure * 60 + m.minute + 30) % (24 * 60)
            let plan = DeviceActivitySchedule(
                intervalStart: DateComponents(hour: m.heure, minute: m.minute),
                intervalEnd: DateComponents(hour: fin / 60, minute: fin % 60),
                repeats: true)
            do {
                try centre.startMonitoring(DeviceActivityName(rawValue: Partage.prefixeMoment + m.id), during: plan)
            } catch {
                erreur = "Le moment « \(m.nom) » n'a pas pu être programmé."
            }
        }
    }

    /// Après un joker, le moniteur repose le voile à la fin des 15 minutes.
    static func programmerRetour(apres date: Date) {
        let centre = DeviceActivityCenter()
        let nom = DeviceActivityName(rawValue: Partage.activiteJoker)
        centre.stopMonitoring([nom])
        let composants: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        let cal = Calendar.current
        let plan = DeviceActivitySchedule(
            intervalStart: cal.dateComponents(composants, from: date),
            intervalEnd: cal.dateComponents(composants, from: date.addingTimeInterval(16 * 60)),
            repeats: false)
        try? centre.startMonitoring(nom, during: plan)
    }
}
