import SwiftUI
import DeviceActivity
import WidgetKit

/// Temps, chapitres et versets d'une journée (pour le récap du dimanche).
struct StatJour: Codable {
    var secondes = 0
    var chapitres = 0
    var versets = 0
}

/// Un sujet de prière, et le jour où il a été exaucé.
struct Sujet: Codable, Identifiable, Equatable {
    var id = UUID()
    var texte: String
    var cree = Date()
    var exauce: Date? = nil
}

/// Un jour du bilan de la semaine.
struct JourBilan: Identifiable {
    let id: String
    let lettre: String
    let nom: String
    let minutes: Int
}

struct RecapSemaine {
    var parJour: [JourBilan] = []
    var minutesAvant = 0
    var appris = 0
    /// Le moment le plus souvent tenu, et le seul jour manqué s'il y en a un.
    var meilleur: String?
    var difficile: String?
    var minutes = 0
    var jours = 0
    var chapitres = 0
    var versets = 0
    var serie = 0
    var exauces = 0
}

/// Ce que l'appli garde sur le téléphone. Chaque champ a une valeur par défaut :
/// une version plus récente relit sans perte les données d'une plus ancienne.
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
    /// Joker de repos : un jour manqué par semaine sans casser la série.
    var reposDispo = true
    var joursRepos: [String] = []
    var joursLecture: [String] = []
    var stats: [String: StatJour] = [:]
    var chapitresLus = 0
    var sujets: [Sujet] = []
    var versetsAppris: [String] = []
    /// Moments terminés, « jour|nom », pour le bilan du dimanche.
    var momentsFaits: [String] = []

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func v<T: Decodable>(_ k: CodingKeys, _ defaut: T) -> T {
            (try? c.decodeIfPresent(T.self, forKey: k)) ?? defaut
        }
        xp = v(.xp, 0)
        serie = v(.serie, 0)
        meilleureSerie = v(.meilleureSerie, 0)
        dernierJour = v(.dernierJour, "")
        joursFaits = v(.joursFaits, [])
        jour = v(.jour, "")
        lecture = v(.lecture, false)
        priere = v(.priere, false)
        examen = v(.examen, false)
        jourPlan = v(.jourPlan, 1)
        jokers = v(.jokers, 2)
        semaine = v(.semaine, "")
        versetsGardes = v(.versetsGardes, [])
        aube = v(.aube, false)
        notesDuSoir = v(.notesDuSoir, [])
        reposDispo = v(.reposDispo, true)
        joursRepos = v(.joursRepos, [])
        joursLecture = v(.joursLecture, [])
        stats = v(.stats, [:])
        chapitresLus = v(.chapitresLus, 0)
        sujets = v(.sujets, [])
        versetsAppris = v(.versetsAppris, [])
        momentsFaits = v(.momentsFaits, [])
    }
}

@MainActor
final class Etat: ObservableObject {
    @Published var d: Donnees { didSet { sauver() } }
    @Published var moments: [Moment] { didSet { Partage.enregistrerMoments(moments) } }
    @Published var reveil: Moment { didSet { Partage.enregistrerReveil(reveil) } }
    @Published var niveauAtteint: Niveau?
    @Published var gain: String?
    /// Vrai juste après la fin d'un moment : les applis se rallument une à une.
    @Published var libere = false
    @Published private(set) var verrouActif = false
    @Published private(set) var jokerJusqua: Date?
    /// Plan de lecture et version choisis (gardés à part pour ne pas casser les anciennes données).
    @Published var planId: String { didSet { Partage.defaults.set(planId, forKey: "plan") } }
    @Published var version: Version {
        didSet {
            Partage.defaults.set(version.rawValue, forKey: "version")
            Task { await self.preparerVersets(force: true) }
        }
    }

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
        let tous = m.isEmpty ? Moment.parDefaut : m
        moments = tous
        Partage.enregistrerMoments(tous)
        reveil = Partage.reveil()
        rafraichir()
    }

    private func sauver() {
        if let data = try? JSONEncoder().encode(d) { Partage.defaults.set(data, forKey: "etat") }
        publierInstantane()
    }

    // MARK: Widgets

    /// Met à jour ce que voient les widgets, et ne les recharge que si quelque chose a changé.
    func publierInstantane() {
        var i = Instantane.lire()
        i.serie = d.serie
        i.rang = niveau.rang
        i.niveau = niveau.nom
        i.missions = missionsFaites
        i.jour = d.jour
        i.dernierJour = d.dernierJour
        i.prochainMoment = prochainMoment.map { "\($0.nom) \($0.heureTexte)" }
        i.moments = momentsCourts
        if i.ecrire() { WidgetCenter.shared.reloadAllTimelines() }
    }

    /// Prépare les versets du jour des deux semaines à venir (texte de la version choisie).
    func preparerVersets(force: Bool = false) async {
        let cleVersion = "versetsVersion"
        if !force, Instantane.lire().versets.first?.jour == Jour.aujourdhui,
           Partage.defaults.string(forKey: cleVersion) == version.rawValue { return }
        let v = version
        let jours = (0..<14).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: Date()) }
        let liste: [VersetJour] = await Task.detached(priority: .utility) {
            jours.compactMap { date in
                let r = VersetsChoisis.duJour(date)
                guard let t = r.texte(v) else { return nil }
                return VersetJour(jour: CleJour.de(date), reference: r.reference, texte: t)
            }
        }.value
        guard !liste.isEmpty else { return }
        var i = Instantane.lire()
        i.versets = liste
        Partage.defaults.set(v.rawValue, forKey: cleVersion)
        if i.ecrire() { WidgetCenter.shared.reloadAllTimelines() }
    }

    // MARK: Flamme

    var niveau: Niveau { Niveau.pour(d.xp) }

    /// Part du chemin parcourue vers le niveau suivant (0 à 1).
    var progression: Double {
        guard let s = niveau.suivant else { return 1 }
        return min(1, Double(d.xp - niveau.seuil) / Double(s.seuil - niveau.seuil))
    }

    var missionsFaites: Int { Mission.allCases.filter { fait($0) }.count }

    /// 1 si la flamme a été nourrie aujourd'hui, un peu plus pâle chaque jour sans prière (jamais éteinte).
    var vigueur: Double { Instantane.vigueur(dernierJour: d.dernierJour, pour: Date()) }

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

    func accomplir(_ m: Mission, multiplicateur: Int = 1) {
        nouveauJourSiBesoin()
        guard !fait(m) else { return }
        let a = Jour.aujourdhui
        switch m {
        case .lecture:
            let chapitres = plan.lecture(jour: d.jourPlan).count
            d.lecture = true
            d.jourPlan = d.jourPlan >= plan.duree ? 1 : d.jourPlan + 1
            d.chapitresLus += chapitres
            d.stats[a, default: StatJour()].chapitres += chapitres
            d.joursLecture = Array((d.joursLecture.filter { $0 != a } + [a]).suffix(14))
            if !d.reposDispo, d.joursLecture.contains(Jour.hier) {
                d.reposDispo = true
            }
        case .priere: d.priere = true
        case .examen: d.examen = true
        }
        if Calendar.current.component(.hour, from: Date()) < 7 { d.aube = true }
        let prolongee = compterLeJour()
        gagner(m.xp * multiplicateur)
        if prolongee { Haptique.fete() } else { Haptique.succes() }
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
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            self?.gain = nil
        }
    }

    /// Compte le jour dans la série ; vrai si la série vient de s'allonger.
    @discardableResult
    private func compterLeJour() -> Bool {
        let a = Jour.aujourdhui
        guard d.dernierJour != a else { return false }
        let prolongee = d.dernierJour == Jour.hier
        d.serie = prolongee ? d.serie + 1 : 1
        d.meilleureSerie = max(d.meilleureSerie, d.serie)
        d.dernierJour = a
        d.joursFaits = Array((d.joursFaits + [a]).suffix(60))
        return prolongee && d.serie > 1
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
            if d.dernierJour == Jour.avantHier, d.reposDispo {
                // Un seul jour manqué : le joker de repos le couvre, la série continue.
                d.reposDispo = false
                d.joursRepos = Array((d.joursRepos + [Jour.hier]).suffix(30))
                d.dernierJour = Jour.hier
            } else {
                d.serie = 0
            }
        }
        let s = Jour.semaine
        if d.semaine != s {
            d.semaine = s
            d.jokers = max(d.jokers, 2)
            d.reposDispo = true
            if d.stats.count > 70 {
                let garder = Set(d.stats.keys.sorted().suffix(60))
                d.stats = d.stats.filter { garder.contains($0.key) }
            }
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
        if id == Moment.idEssai { return .essai }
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

    /// Les moments actifs, pour les widgets et la page « Pourquoi ».
    var momentsCourts: [MomentCourt] {
        tousLesMoments.filter { $0.actif && $0.dureeTotale > 0 }.map {
            MomentCourt(nom: $0.nom, heure: $0.heure, minute: $0.minute, jours: $0.jours.sorted(),
                        priere: $0.priereMin, lecture: $0.lectureMin, reveil: $0.estReveil)
        }
    }

    var prochainTexte: String? {
        MomentCourt.prochain(momentsCourts, apres: Date()).map { $0.0.quand($0.1, depuis: Date()) }
    }

    /// Remplace les moments du questionnaire ; ceux ajoutés à la main ne bougent pas.
    func appliquer(_ lignes: [LigneProgramme], jours: [Int]) {
        var liste = moments
        for i in liste.indices where Moment.idsProgramme.contains(liste[i].id) { liste[i].actif = false }
        var r = reveil
        r.actif = false
        for l in lignes {
            // Le voile du réveil se pose 2 h avant le lever ; un coucher après minuit tombe le lendemain.
            let pose = l.id == "reveil" ? l.heure - 120 : l.heure
            let lendemain = pose >= 1440
            let minutes = (pose + 1440) % 1440
            let m = Moment(id: l.id == "reveil" ? Moment.idReveil : l.id,
                           nom: CreneauJour.tous.first { $0.id == l.id }?.nom ?? "Moment",
                           heure: minutes / 60, minute: minutes % 60,
                           jours: lendemain ? jours.map { $0 % 7 + 1 } : jours,
                           priereMin: l.priere, lectureMin: l.lecture, actif: true)
            if l.id == "reveil" {
                r = m
            } else if let i = liste.firstIndex(where: { $0.id == m.id }) {
                liste[i] = m
            } else {
                liste.append(m)
            }
        }
        liste.sort { $0.heure * 60 + $0.minute < $1.heure * 60 + $1.minute }
        reveil = r
        moments = liste
        publierInstantane()
    }

    /// Le widget du moment suit les minutes faites.
    private func rafraichirWidget() { WidgetCenter.shared.reloadTimelines(ofKind: "moment") }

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
        let avant = secondesPriere / 60
        Partage.defaults.set(secondesPriere + s, forKey: Partage.cleSecondesPriere)
        if secondesPriere / 60 != avant { rafraichirWidget() }
        objectWillChange.send()
        verifierMoment()
    }

    func ajouterLecture(_ s: Int) {
        guard verrouActif else { return }
        let avant = secondesLecture / 60
        Partage.defaults.set(secondesLecture + s, forKey: Partage.cleSecondesLecture)
        if secondesLecture / 60 != avant { rafraichirWidget() }
        objectWillChange.send()
        verifierMoment()
    }

    private func verifierMoment() {
        if momentEnCours != nil, resteSecondes == 0 { finirMoment() }
    }

    func finirMoment() {
        let m = momentEnCours
        Bouclier.lever()
        Partage.defaults.set(false, forKey: Partage.cleVerrouActif)
        // Un essai ne dispense pas du prochain vrai moment.
        if let m, !m.estEssai {
            Partage.defaults.set(Date(), forKey: Partage.cleDernierMomentFini)
            d.momentsFaits = Array((d.momentsFaits + ["\(Jour.aujourdhui)|\(m.nom)"]).suffix(200))
        }
        Partage.defaults.removeObject(forKey: Partage.cleJokerJusqua)
        DeviceActivityCenter().stopMonitoring([DeviceActivityName(rawValue: Partage.activiteJoker)])
        verrouActif = false
        jokerJusqua = nil
        rafraichirWidget()
        if m?.estEssai != true { gagner(10) }
        libere = true
    }

    /// Arrête l'essai d'une minute : tout se rouvre, sans XP.
    func arreterEssai() {
        guard momentEnCours?.estEssai == true else { return }
        Bouclier.lever()
        Partage.defaults.set(false, forKey: Partage.cleVerrouActif)
        rafraichirWidget()
        rafraichir()
    }

    /// Ouvre un moment tout de suite (essai depuis l'écran Moments).
    func essayerMaintenant(_ m: Moment) {
        Partage.ouvrirMoment(m.id)
        Bouclier.poser()
        rafraichirWidget()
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
        if let i = d.versetsGardes.firstIndex(of: texte) {
            d.versetsGardes.remove(at: i)
        } else {
            d.versetsGardes.append(texte)
            d.stats[Jour.aujourdhui, default: StatJour()].versets += 1
        }
        Haptique.leger()
    }

    // MARK: Temps passé et récap

    /// Ajoute du temps passé avec Dieu (prière ou lecture), pour le récap.
    func ajouterTemps(_ s: Int) {
        guard s > 0 else { return }
        d.stats[Jour.aujourdhui, default: StatJour()].secondes += s
    }

    var recapSemaine: RecapSemaine {
        let cles = (0..<7).map { CleJour.decale(Date(), jours: -$0) }
        var r = RecapSemaine()
        for k in cles {
            let s = d.stats[k] ?? StatJour()
            r.minutes += s.secondes
            r.chapitres += s.chapitres
            r.versets += s.versets
            if d.joursFaits.contains(k) { r.jours += 1 }
        }
        r.minutes = Int((Double(r.minutes) / 60).rounded())
        r.serie = d.serie
        let secondesAvant = (7..<14).reduce(0) { $0 + (d.stats[CleJour.decale(Date(), jours: -$1)]?.secondes ?? 0) }
        r.minutesAvant = Int((Double(secondesAvant) / 60).rounded())
        r.appris = d.versetsAppris.filter { v in cles.contains { v.hasPrefix($0) } }.count
        let nomJour = DateFormatter()
        nomJour.locale = Locale(identifier: "fr_BE")
        nomJour.dateFormat = "EEEE"
        r.parJour = (0..<7).reversed().map { (recul: Int) -> JourBilan in
            let date = Calendar.current.date(byAdding: .day, value: -recul, to: Date()) ?? Date()
            let nom = nomJour.string(from: date)
            let s = d.stats[CleJour.de(date)]?.secondes ?? 0
            return JourBilan(id: CleJour.de(date), lettre: String(nom.prefix(1)).uppercased(), nom: nom,
                             minutes: Int((Double(s) / 60).rounded()))
        }
        // Aujourd'hui n'est pas fini : il ne compte pas comme un jour manqué.
        let manques = r.parJour.dropLast().filter { !d.joursFaits.contains($0.id) }
        if manques.count == 1, r.jours >= 3 { r.difficile = manques.first?.nom }
        var tenus: [String: Int] = [:]
        for f in d.momentsFaits {
            let p = f.split(separator: "|", maxSplits: 1).map(String.init)
            if p.count == 2, cles.contains(p[0]) { tenus[p[1], default: 0] += 1 }
        }
        if let m = tenus.max(by: { $0.value < $1.value }), m.value >= 2 { r.meilleur = m.key }
        let debut = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        r.exauces = d.sujets.filter { ($0.exauce ?? .distantPast) > debut }.count
        return r
    }

    /// Minutes et jours de la semaine qui finit au dimanche donné, pour la notification du bilan.
    func bilan(avant dimanche: Date) -> (minutes: Int, jours: Int) {
        let cles = (0..<7).map { CleJour.decale(dimanche, jours: -$0) }
        let s = cles.reduce(0) { $0 + (d.stats[$1]?.secondes ?? 0) }
        return (Int((Double(s) / 60).rounded()), cles.filter { d.joursFaits.contains($0) }.count)
    }

    // MARK: Journal des sujets

    var sujetsEnCours: [Sujet] { d.sujets.filter { $0.exauce == nil } }

    var sujetsExauces: [Sujet] {
        d.sujets.filter { $0.exauce != nil }.sorted { ($0.exauce ?? .distantPast) > ($1.exauce ?? .distantPast) }
    }

    func ajouterSujet(_ texte: String) {
        let t = texte.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        d.sujets.insert(Sujet(texte: String(t.prefix(300))), at: 0)
        Haptique.leger()
    }

    func exaucer(_ id: UUID) {
        guard let i = d.sujets.firstIndex(where: { $0.id == id }), d.sujets[i].exauce == nil else { return }
        d.sujets[i].exauce = Date()
        gagner(5)
        Haptique.fete()
    }

    func retirerSujet(_ id: UUID) { d.sujets.removeAll { $0.id == id } }

    // MARK: Versets du jour (trois à apprendre par cœur)

    func versetAppris(_ i: Int) -> Bool { d.versetsAppris.contains("\(Jour.aujourdhui)-\(i)") }
    var versetsApprisAujourdhui: Int { (0..<3).filter(versetAppris).count }

    func apprendreVerset(_ i: Int) {
        guard !versetAppris(i) else { return }
        d.versetsAppris = Array((d.versetsAppris + ["\(Jour.aujourdhui)-\(i)"]).suffix(400))
        gagner(5)
        Haptique.fete()
    }
}
