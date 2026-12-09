import Foundation
import UserNotifications
import BackgroundTasks
import WidgetKit

/// Compte binôme : un identifiant et un secret tirés au hasard, aucun e-mail.
struct CompteBinome: Codable {
    var id: String
    var secret: String
    var code: String
    var prenom: String
}

/// Ce que l'on voit de son binôme : prénom, série, niveau, missions du jour. Rien d'autre.
struct Partenaire: Codable, Equatable {
    var prenom: String
    var serie: Int
    var rang: Int
    var missions: Int
    var jour: String
    var dernierJour: String?

    var aPrieAujourdhui: Bool { jour == Jour.aujourdhui && missions > 0 }
    var vigueur: Double { Instantane.vigueur(dernierJour: dernierJour ?? "", pour: Date()) }
}

/// Le binôme : voir la flamme de l'autre et lui envoyer « je prie pour toi ».
/// Serveur : Worker holyfire-binome (dossier binome-worker/).
@MainActor
final class BinomeService: ObservableObject {
    static let shared = BinomeService()

    @Published private(set) var compte: CompteBinome?
    @Published private(set) var partenaire: Partenaire?
    @Published var erreur: String?
    @Published var message: String?
    @Published private(set) var occupe = false
    @Published private(set) var derniereEnvoyee: Date?

    private let cleCompte = "binomeCompte"
    private let clePartenaire = "binomePartenaire"

    init() {
        let d = Partage.defaults
        if let x = d.data(forKey: cleCompte) { compte = try? JSONDecoder().decode(CompteBinome.self, from: x) }
        if let x = d.data(forKey: clePartenaire) { partenaire = try? JSONDecoder().decode(Partenaire.self, from: x) }
        derniereEnvoyee = d.object(forKey: "binomeDerniere") as? Date
    }

    var peutPrier: Bool {
        guard partenaire != nil else { return false }
        guard let d = derniereEnvoyee else { return true }
        return Date().timeIntervalSince(d) > 10 * 60
    }

    // MARK: Actions

    func inscrire(prenom: String) async {
        let p = prenom.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !p.isEmpty else { erreur = "Choisis un prénom."; return }
        await action {
            let r = try await FondBinome.appeler("inscrire", ["prenom": p])
            guard let id = r.id, let s = r.secret, let c = r.code else { return }
            self.compte = CompteBinome(id: id, secret: s, code: c, prenom: p)
            self.sauver()
        }
    }

    func lier(code: String, etat: Etat) async {
        guard let c = compte else { return }
        let propre = code.uppercased().filter { $0.isLetter || $0.isNumber }
        guard propre.count == 6 else { erreur = "Le code a 6 caractères."; return }
        await action {
            let r = try await FondBinome.appeler("lier", ["id": c.id, "secret": c.secret, "code": propre])
            self.appliquer(r, enFond: false)
            Haptique.fete()
        }
        await synchroniser(etat)
    }

    func delier() async {
        guard let c = compte else { return }
        await action {
            let r = try await FondBinome.appeler("delier", ["id": c.id, "secret": c.secret])
            self.appliquer(r, enFond: false)
        }
    }

    /// Supprime le compte binôme sur le serveur et sur le téléphone.
    func supprimer() async {
        guard let c = compte else { return }
        await action {
            _ = try await FondBinome.appeler("supprimer", ["id": c.id, "secret": c.secret])
            self.compte = nil
            self.partenaire = nil
            Partage.defaults.removeObject(forKey: "binomeCorps")
            self.sauver()
            self.majWidget(nil)
        }
    }

    func prier() async {
        guard let c = compte, peutPrier else { return }
        await action {
            let r = try await FondBinome.appeler("prier", ["id": c.id, "secret": c.secret])
            self.appliquer(r, enFond: false)
            self.derniereEnvoyee = Date()
            Partage.defaults.set(self.derniereEnvoyee, forKey: "binomeDerniere")
            Haptique.succes()
            self.montrer("Ta prière est partie vers \(self.partenaire?.prenom ?? "ton binôme").")
        }
    }

    /// Envoie sa flamme du jour et reçoit celle du binôme (et les prières reçues).
    func synchroniser(_ etat: Etat) async {
        guard let c = compte else { return }
        let corps: [String: Any] = [
            "id": c.id, "secret": c.secret, "prenom": c.prenom,
            "serie": etat.d.serie, "rang": etat.niveau.rang, "missions": etat.missionsFaites,
            "jour": etat.d.jour, "dernierJour": etat.d.dernierJour
        ]
        if let x = try? JSONSerialization.data(withJSONObject: corps) { Partage.defaults.set(x, forKey: "binomeCorps") }
        if let r = try? await FondBinome.appeler("etat", corps) { appliquer(r, enFond: false) }
    }

    /// Appelé en arrière-plan : renvoie le dernier état connu et prévient des prières reçues.
    func synchroniserFond() async {
        guard compte != nil,
              let x = Partage.defaults.data(forKey: "binomeCorps"),
              let corps = (try? JSONSerialization.jsonObject(with: x)) as? [String: Any] else { return }
        if let r = try? await FondBinome.appeler("etat", corps) { appliquer(r, enFond: true) }
    }

    // MARK: Interne

    private func action(_ f: () async throws -> Void) async {
        occupe = true
        defer { occupe = false }
        do {
            try await f()
            erreur = nil
        } catch {
            erreur = (error as? LocalizedError)?.errorDescription ?? "Pas de connexion. Réessaie dans un instant."
        }
    }

    private func appliquer(_ r: ReponseBinome, enFond: Bool) {
        partenaire = r.partenaire
        sauver()
        majWidget(r.partenaire)
        let recues = r.recues ?? []
        guard !recues.isEmpty else { return }
        var noms: [String] = []
        for x in recues where !noms.contains(x.prenom) { noms.append(x.prenom) }
        let texte = "\(noms.joined(separator: " et ")) prie pour toi."
        if enFond {
            let contenu = UNMutableNotificationContent()
            contenu.title = "Holy Fire"
            contenu.body = texte
            contenu.sound = .default
            contenu.userInfo = ["lien": "holyfire://flamme"]
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: contenu, trigger: nil))
        } else {
            Haptique.succes()
            montrer(texte)
        }
    }

    func montrer(_ texte: String) {
        message = texte
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 3_800_000_000)
            if self?.message == texte { self?.message = nil }
        }
    }

    private func majWidget(_ p: Partenaire?) {
        var i = Instantane.lire()
        i.binomePrenom = p?.prenom
        i.binomeSerie = p?.serie
        i.binomeRang = p?.rang
        i.binomeDernierJour = p?.dernierJour
        if i.ecrire() { WidgetCenter.shared.reloadAllTimelines() }
    }

    private func sauver() {
        let d = Partage.defaults
        if let c = compte, let x = try? JSONEncoder().encode(c) { d.set(x, forKey: cleCompte) } else { d.removeObject(forKey: cleCompte) }
        if let p = partenaire, let x = try? JSONEncoder().encode(p) { d.set(x, forKey: clePartenaire) } else { d.removeObject(forKey: clePartenaire) }
    }
}

struct RecueBinome: Decodable {
    var prenom: String
    var le: Double
}

struct ReponseBinome: Decodable {
    var id: String?
    var secret: String?
    var code: String?
    var partenaire: Partenaire?
    var recues: [RecueBinome]?
    var erreur: String?
}

struct ErreurBinome: LocalizedError {
    let texte: String
    var errorDescription: String? { texte }
}

/// Réseau et tâche d'arrière-plan du binôme (hors de l'acteur principal).
enum FondBinome {
    static let adresse = URL(string: "https://holyfire-binome.zank-solutions.workers.dev")!
    static let tache = "be.zanksolutions.holyfire.binome"

    static func appeler(_ chemin: String, _ corps: [String: Any]) async throws -> ReponseBinome {
        var r = URLRequest(url: adresse.appendingPathComponent(chemin))
        r.httpMethod = "POST"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try JSONSerialization.data(withJSONObject: corps)
        r.timeoutInterval = 15
        let (data, reponse) = try await URLSession.shared.data(for: r)
        guard let res = try? JSONDecoder().decode(ReponseBinome.self, from: data) else {
            throw ErreurBinome(texte: "Le serveur ne répond pas. Réessaie plus tard.")
        }
        if let e = res.erreur { throw ErreurBinome(texte: e) }
        if let h = reponse as? HTTPURLResponse, h.statusCode >= 400 { throw ErreurBinome(texte: "Le serveur ne répond pas.") }
        return res
    }

    static func enregistrer() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: tache, using: nil) { t in
            planifier()
            let travail = Task { @MainActor in
                await BinomeService.shared.synchroniserFond()
                t.setTaskCompleted(success: true)
            }
            t.expirationHandler = {
                travail.cancel()
                t.setTaskCompleted(success: false)
            }
        }
    }

    static func planifier() {
        let r = BGAppRefreshTaskRequest(identifier: tache)
        r.earliestBeginDate = Date().addingTimeInterval(30 * 60)
        try? BGTaskScheduler.shared.submit(r)
    }
}
