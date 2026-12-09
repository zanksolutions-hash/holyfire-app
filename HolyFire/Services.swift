import SwiftUI
import UIKit
import UserNotifications
import ActivityKit
import AppIntents

// MARK: Vibrations

/// Les petites vibrations qui ponctuent chaque étape.
@MainActor
enum Haptique {
    static func leger() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func moyen() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func succes() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func erreur() { UINotificationFeedbackGenerator().notificationOccurred(.error) }

    /// Une petite fête : succès puis deux battements.
    static func fete() {
        succes()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    }
}

// MARK: Navigation (widgets, notifications, Siri)

/// Ouvre un onglet depuis l'extérieur : lien holyfire://priere, notification ou raccourci Siri.
@MainActor
final class Navigation: ObservableObject {
    static let shared = Navigation()
    @Published var demande: Onglet?

    func ouvrir(_ o: Onglet) { demande = o }

    func ouvrir(url: URL) {
        guard url.scheme == "holyfire" else { return }
        switch url.host ?? "" {
        case "priere": ouvrir(.priere)
        case "lecture", "bible": ouvrir(.bible)
        case "flamme": ouvrir(.flamme)
        case "moments": ouvrir(.moments)
        default: ouvrir(.accueil)
        }
    }
}

// MARK: Rappels

/// Notifications locales : une à chaque moment (toucher = la prière démarre), et une relance douce le soir.
enum Rappels {
    static func demander() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
    }

    static func planifier(_ moments: [Moment], faitAujourdhui: Bool) {
        let c = UNUserNotificationCenter.current()
        c.getPendingNotificationRequests { attente in
            let anciens = attente.map(\.identifier).filter { $0.hasPrefix("moment-") || $0 == "relance" }
            c.removePendingNotificationRequests(withIdentifiers: anciens)

            for m in moments where m.actif && !m.estReveil && m.dureeTotale > 0 {
                for j in m.jours {
                    let contenu = UNMutableNotificationContent()
                    contenu.title = "Moment du \(m.nom.lowercased())"
                    contenu.body = "\(m.dureeTotale) minutes avec Dieu. Touche pour commencer ta prière."
                    contenu.sound = .default
                    contenu.categoryIdentifier = "moment"
                    contenu.userInfo = ["lien": m.priereMin > 0 ? "holyfire://priere" : "holyfire://lecture"]
                    var quand = DateComponents()
                    quand.weekday = j
                    quand.hour = m.heure
                    quand.minute = m.minute
                    let declencheur = UNCalendarNotificationTrigger(dateMatching: quand, repeats: true)
                    c.add(UNNotificationRequest(identifier: "moment-\(m.id)-\(j)", content: contenu, trigger: declencheur))
                }
            }

            // Relance à 20:30 si rien n'a été fait aujourd'hui (sinon demain, au cas où).
            let cal = Calendar.current
            var jour = Date()
            let limite = cal.date(bySettingHour: 20, minute: 30, second: 0, of: jour) ?? jour
            if faitAujourdhui || Date() >= limite { jour = cal.date(byAdding: .day, value: 1, to: jour) ?? jour }
            var quand = cal.dateComponents([.year, .month, .day], from: jour)
            quand.hour = 20
            quand.minute = 30
            let contenu = UNMutableNotificationContent()
            contenu.title = "Ta flamme pâlit un peu"
            contenu.body = "Quelques minutes avec Dieu avant de dormir ? Elle repart tout de suite."
            contenu.sound = .default
            contenu.categoryIdentifier = "moment"
            contenu.userInfo = ["lien": "holyfire://priere"]
            c.add(UNNotificationRequest(identifier: "relance", content: contenu,
                                        trigger: UNCalendarNotificationTrigger(dateMatching: quand, repeats: false)))
        }
    }
}

// MARK: Live Activity

/// Le minuteur de prière dans la Dynamic Island et sur l'écran verrouillé.
@MainActor
enum ActiviteEnCours {
    private static var courante: Activity<ActiviteTemps>?

    static func montrer(titre: String, rang: Int, reste: Int, etape: String, enPause: Bool) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let maintenant = Date()
        let r = max(reste, 0)
        let etat = ActiviteTemps.ContentState(debut: maintenant, fin: maintenant.addingTimeInterval(Double(r)),
                                              etape: etape, enPause: enPause, resteSecondes: r)
        let contenu = ActivityContent(state: etat, staleDate: nil)
        if let a = courante, a.activityState == .active {
            Task { await a.update(contenu) }
        } else {
            courante = try? Activity.request(attributes: ActiviteTemps(titre: titre, rang: rang), content: contenu, pushType: nil)
        }
    }

    static func finir() {
        guard let a = courante else { return }
        courante = nil
        Task { await a.end(nil, dismissalPolicy: .immediate) }
    }

    /// Au lancement : ferme une activité restée ouverte (appli quittée en pleine prière).
    static func nettoyer() {
        for a in Activity<ActiviteTemps>.activities where a.id != courante?.id {
            Task { await a.end(nil, dismissalPolicy: .immediate) }
        }
    }
}

// MARK: Délégué de l'appli

final class Delegue: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        let c = UNUserNotificationCenter.current()
        c.delegate = self
        let prier = UNNotificationAction(identifier: "prier", title: "Prier maintenant", options: [.foreground])
        c.setNotificationCategories([UNNotificationCategory(identifier: "moment", actions: [prier], intentIdentifiers: [], options: [])])
        FondBinome.enregistrer()
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let lien = response.notification.request.content.userInfo["lien"] as? String
        Task { @MainActor in
            if let lien, let u = URL(string: lien) { Navigation.shared.ouvrir(url: u) }
        }
        completionHandler()
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}

// MARK: Siri, Raccourcis et bouton Action

struct CommencerPriere: AppIntent {
    static var title: LocalizedStringResource = "Commencer ma prière"
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        Navigation.shared.ouvrir(.priere)
        return .result()
    }
}

struct LireLaBible: AppIntent {
    static var title: LocalizedStringResource = "Lire le passage du jour"
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        Navigation.shared.ouvrir(.bible)
        return .result()
    }
}

struct RaccourcisHolyFire: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: CommencerPriere(),
                    phrases: ["Commencer ma prière dans \(.applicationName)",
                              "Prier avec \(.applicationName)",
                              "Ouvrir la prière de \(.applicationName)"],
                    shortTitle: "Prier",
                    systemImageName: "flame.fill")
        AppShortcut(intent: LireLaBible(),
                    phrases: ["Lire la Bible dans \(.applicationName)",
                              "Lecture du jour dans \(.applicationName)"],
                    shortTitle: "Lire",
                    systemImageName: "book.fill")
    }
}
