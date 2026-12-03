import SwiftUI
import DeviceActivity

/// Ce que l'appli garde sur le téléphone (rien n'est envoyé à un serveur).
struct Donnees: Codable {
    var xp = 0
    var serie = 0
    var meilleureSerie = 0
    var dernierJour = ""
    var joursFaits: [String] = []
    var jour = ""
    var lecture = false
    var priere = false
    var examen = false
    var jourPlan = 1
    var jokers = 2
    var semaine = ""
    var versetsGardes: [String] = []
    var aube = false
    var notesDuSoir: [String] = []
}

@MainActor
final class Etat: ObservableObject {
    @Published var d: Donnees { didSet { sauver() } }
    @Published var moments: [Moment] { didSet { Partage.enregistrerMoments(moments) } }
    @Published var reveil: Moment { didSet { Partage.enregistrerReveil(reveil) } }
    @Published var niveauAtteint: Niveau?
    @Published var gain: String?
    @Published private(set) var verrouActif = false
    @Published private(set) var jokerJusqua: Date?
    /// Plan de lecture et version choisis (gardés à part pour ne pas casser les anciennes données).
    @Published var planId: String { didSet { Partage.defaults.set(planId, forKey: "plan") } }
    @Published var version: Version { didSet { Partage.defaults.set(version.rawValue, forKey: "version") } }

    init() {
        if let data = Partage.defaults.data(forKey: "etat"),
           let v = try? JSONDecoder().decode(Donnees.self, from: data) {
            d = v
        } else {
            d = Donnees()
        }
        planId = Partage.defaults.string(forKey: "plan") ?? PlanLecture.parDefaut
        version = Version(rawValue: Partage.defaults.string(forKey: "version") ?? "") ?? .ls1910
        let m = Partage.moments()
        moments = m.isEmpty ? Moment.parDefaut : m
        Partage.enregistrerMoments(moments)
        reveil = Partage.reveil()
        rafraichir()
    }

    private func sauver() {
        if let data = try? JSONEncoder().encode(d) { Partage.defaults.set(data, forKey: "etat") }
    }

    // MARK: Flamme

    var niveau: Niveau { Niveau.pour(d.xp) }

    /// Part du chemin parcourue vers le niveau suivant (0 à 1).
    var progression: Double {
        guard let s = niveau.suivant else { return 1 }
        return min(1, Double(d.xp - niveau.seuil) / Double(s.seuil - niveau.seuil))
    }

    var missionsFaites: Int { Mission.allCases.filter { fait($0) }.count }

    /// Taille de la grande flamme : le niveau, la progression et la série la font grandir.
    var largeurFlamme: CGFloat {
        let base = 64 + CGFloat(niveau.rang) * 12 + CGFloat(progression) * 10
        return d.serie == 0 ? base * 0.75 : base
    }

    /// Taille de la flamme de la barre du bas : le niveau et les missions du jour.
    var largeurFlammeBarre: CGFloat { 34 + CGFloat(niveau.rang) * 3 + CGFloat(missionsFaites) * 6 }

    // MARK: Lecture

    var plan: PlanLecture { PlanLecture.avecId(planId) }

    /// Change de plan et repart du premier jour.
    func choisirPlan(_ p: PlanLecture) {
        guard p.id != planId else { return }
        planId = p.id
        d.jourPlan = 1
    }

    func fait(_ m: Mission) -> Bool {
        switch m {
        case .lecture: return d.lecture
        case .priere: return d.priere
        case .examen: return d.examen
        }
    }

    func accomplir(_ m: Mission) {
        nouveauJourSiBesoin()
        guard !fait(m) else { return }
        switch m {
        case .lecture:
            d.lecture = true
            d.jourPlan = d.jourPlan >= plan.duree ? 1 : d.jourPlan + 1
        case .priere: d.priere = true
        case .examen: d.examen = true
        }
        if Calendar.current.component(.hour, from: Date()) < 7 { d.aube = true }
        compterLeJour()
        gagner(m.xp)
    }

    func gagner(_ points: Int) {
        let avant = niveau.rang
        d.xp += points
        gain = "+\(points) XP"
        if niveau.rang > avant {
            d.jokers += 1
            niveauAtteint = niveau
        }
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 1_400_000_000)
            self?.gain = nil
        }
    }

    private func compterLeJour() {
        let a = Jour.aujourdhui
        guard d.dernierJour != a else { return }
        d.serie = d.dernierJour == Jour.hier ? d.serie + 1 : 1
        d.meilleureSerie = max(d.meilleureSerie, d.serie)
        d.dernierJour = a
        d.joursFaits = Array((d.joursFaits + [a]).suffix(60))
    }

    func nouveauJourSiBesoin() {
        let a = Jour.aujourdhui
        if d.jour != a {
            d.jour = a
            d.lecture = false
            d.priere = false
            d.examen = false
        }
        if !d.dernierJour.isEmpty, d.dernierJour != a, d.dernierJour != Jour.hier, d.serie != 0 {
            d.serie = 0
        }
        let s = Jour.semaine
        if d.semaine != s {
            d.semaine = s
            d.jokers = max(d.jokers, 2)
        }
    }

    // MARK: Moment et verrou

    var verrouAffiche: Bool {
        guard verrouActif else { return false }
        if let j = jokerJusqua, j > Date() { return false }
        return true
    }

    var momentEnCours: Moment? {
        guard verrouActif, let id = Partage.defaults.string(forKey: Partage.cleMomentEnCours) else { return nil }
        return tousLesMoments.first { $0.id == id }
    }

    var tousLesMoments: [Moment] { moments + [reveil] }

    var prochainMoment: Moment? {
        let maintenant = Calendar.current.dateComponents([.hour, .minute, .weekday], from: Date())
        let minutes = (maintenant.hour ?? 0) * 60 + (maintenant.minute ?? 0)
        let jour = maintenant.weekday ?? 1
        let actifs = moments.filter { $0.actif && $0.jours.contains(jour) }
        return actifs.first { $0.heure * 60 + $0.minute > minutes } ?? moments.first { $0.actif }
    }

    var secondesPriere: Int { Partage.defaults.integer(forKey: Partage.cleSecondesPriere) }
    var secondesLecture: Int { Partage.defaults.integer(forKey: Partage.cleSecondesLecture) }

    /// Secondes encore dues pour ouvrir le téléphone.
    var resteSecondes: Int {
        guard let m = momentEnCours else { return 0 }
        return max(0, m.priereMin * 60 - secondesPriere) + max(0, m.lectureMin * 60 - secondesLecture)
    }

    var avancementMoment: Double {
        guard let m = momentEnCours, m.dureeTotale > 0 else { return 0 }
        return 1 - Double(resteSecondes) / Double(m.dureeTotale * 60)
    }

    func ajouterPriere(_ s: Int) {
        guard verrouActif else { return }
        Partage.defaults.set(secondesPriere + s, forKey: Partage.cleSecondesPriere)
        objectWillChange.send()
        verifierMoment()
    }

    func ajouterLecture(_ s: Int) {
        guard verrouActif else { return }
        Partage.defaults.set(secondesLecture + s, forKey: Partage.cleSecondesLecture)
        objectWillChange.send()
        verifierMoment()
    }

    private func verifierMoment() {
        if momentEnCours != nil, resteSecondes == 0 { finirMoment() }
    }

    func finirMoment() {
        Bouclier.lever()
        Partage.defaults.set(false, forKey: Partage.cleVerrouActif)
        Partage.defaults.removeObject(forKey: Partage.cleJokerJusqua)
        DeviceActivityCenter().stopMonitoring([DeviceActivityName(rawValue: Partage.activiteJoker)])
        verrouActif = false
        jokerJusqua = nil
        gagner(10)
    }

    /// Ouvre un moment tout de suite (essai depuis l'écran Moments).
    func essayerMaintenant(_ m: Moment) {
        Partage.ouvrirMoment(m.id)
        Bouclier.poser()
        rafraichir()
    }

    /// 15 minutes de téléphone. Le moment est repoussé, pas annulé.
    func utiliserJoker() {
        guard d.jokers > 0 else { return }
        d.jokers -= 1
        d.xp = max(0, d.xp - 10)
        let fin = Date().addingTimeInterval(15 * 60)
        Partage.defaults.set(fin, forKey: Partage.cleJokerJusqua)
        jokerJusqua = fin
        Bouclier.lever()
        Verrou.programmerRetour(apres: fin)
    }

    func rafraichir() {
        nouveauJourSiBesoin()
        verrouActif = Partage.defaults.bool(forKey: Partage.cleVerrouActif)
        jokerJusqua = Partage.defaults.object(forKey: Partage.cleJokerJusqua) as? Date
        if verrouActif, let j = jokerJusqua, j <= Date() {
            jokerJusqua = nil
            Partage.defaults.removeObject(forKey: Partage.cleJokerJusqua)
            Bouclier.poser()
        }
    }

    func garderVerset(_ texte: String) {
        if let i = d.versetsGardes.firstIndex(of: texte) { d.versetsGardes.remove(at: i) } else { d.versetsGardes.append(texte) }
    }
}
