import SwiftUI

/// Les réponses au questionnaire, gardées pour pouvoir le refaire depuis Moments.
struct Reponses: Codable {
    var quand: [String] = ["reveil", "soir"]
    /// Minutes depuis minuit ; le coucher peut dépasser 24 h (1:00 = 1500).
    var lever = 390
    var coucher = 1350
    var total = 15
    var part = "moitie"
    /// Jours au format de Calendar : 1 = dimanche.
    var jours: [Int] = [1, 2, 3, 4, 5, 6, 7]
    var tout = false

    private static let cle = "questionnaire"

    static func lire() -> Reponses {
        guard let d = Partage.defaults.data(forKey: cle),
              let r = try? JSONDecoder().decode(Reponses.self, from: d) else { return Reponses() }
        return r
    }

    func garder() {
        if let d = try? JSONEncoder().encode(self) { Partage.defaults.set(d, forKey: Reponses.cle) }
    }

    func heure(_ cle: String) -> Int {
        switch cle {
        case "reveil": return lever
        case "midi": return 750
        case "travail": return 1080
        default: return coucher - 30
        }
    }

    /// Répartit le temps du jour entre les moments choisis (le réveil compte double, 3 minutes au moins chacun).
    func programme() -> [LigneProgramme] {
        let choisis = CreneauJour.tous.filter { quand.contains($0.id) }
        guard !choisis.isEmpty else { return [] }
        let poids = choisis.map { $0.id == "reveil" ? 2 : 1 }
        let somme = poids.reduce(0, +)
        var durees = poids.map { max(3, total * $0 / somme) }
        let reste = total - durees.reduce(0, +)
        if reste > 0 { durees[0] += reste }
        return choisis.enumerated().map { i, c in
            let t = durees[i]
            let lecture: Int
            switch part {
            case "prier": lecture = t >= 5 ? t / 5 : 0
            case "lire": lecture = t * 7 / 10
            default: lecture = t / 2
            }
            return LigneProgramme(id: c.id, heure: heure(c.id), priere: t - lecture, lecture: lecture)
        }
    }
}

struct LigneProgramme: Identifiable {
    let id: String
    let heure: Int
    var priere: Int
    var lecture: Int
}

struct CreneauJour: Identifiable {
    let id: String
    let titre: String
    let detail: String
    /// Nom du moment créé.
    let nom: String

    static let tous: [CreneauJour] = [
        CreneauJour(id: "reveil", titre: "Dès le réveil", detail: "Avant de regarder autre chose", nom: "Réveil"),
        CreneauJour(id: "midi", titre: "À midi", detail: "Une courte pause, vers 12:30", nom: "Midi"),
        CreneauJour(id: "travail", titre: "Après le travail", detail: "Vers 18:00", nom: "Fin de journée"),
        CreneauJour(id: "soir", titre: "Avant de dormir", detail: "30 minutes avant le coucher", nom: "Soir")
    ]
}

/// Quatre questions rapides, puis un programme de moments à ajuster avant de l'activer.
struct QuestionnaireVue: View {
    var retour: () -> Void
    var activer: (Reponses, [LigneProgramme]) -> Void
    @EnvironmentObject var etat: Etat
    @State private var r = Reponses.lire()
    @State private var page = 0
    @State private var lignes: [LigneProgramme] = []

    private let lettres: [(Int, String, String)] = [
        (2, "L", "lundi"), (3, "M", "mardi"), (4, "M", "mercredi"), (5, "J", "jeudi"),
        (6, "V", "vendredi"), (7, "S", "samedi"), (1, "D", "dimanche")
    ]

    private var complet: Bool {
        switch page {
        case 0: return !r.quand.isEmpty
        case 3: return !r.jours.isEmpty
        case 4: return lignes.allSatisfy { $0.priere + $0.lecture > 0 }
        default: return true
        }
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 6) {
                ForEach(0..<5, id: \.self) { i in
                    Capsule().fill(i <= page ? Style.ambre : Color.white.opacity(0.15))
                        .frame(width: i == page ? 24 : 8, height: 8)
                }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: page)
            .padding(.top, 8)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Étape \(page + 1) sur 5")

            ScrollView {
                VStack(alignment: .leading, spacing: 14) { contenu }
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
            .id(page)
            .transition(.opacity)

            BoutonFeu(titre: page == 4 ? "Activer ce programme" : (page == 3 ? "Voir mon programme" : "Continuer"),
                      actif: complet) { suivant() }
            Button("Retour") {
                if page == 0 { retour() } else { withAnimation(.easeInOut(duration: 0.25)) { page -= 1 } }
            }
            .font(Style.texte(14, .bold)).foregroundStyle(Color.white.opacity(0.6))
            .frame(minHeight: 44)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 24).padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Style.nuit.ignoresSafeArea())
    }

    private func suivant() {
        Haptique.leger()
        if page == 4 {
            r.garder()
            activer(r, lignes)
            return
        }
        if page == 3 { lignes = r.programme() }
        withAnimation(.easeInOut(duration: 0.25)) { page += 1 }
    }

    @ViewBuilder
    private var contenu: some View {
        switch page {
        case 0: pageQuand
        case 1: pageRythme
        case 2: pageTemps
        case 3: pageJours
        default: pageProgramme
        }
    }

    // MARK: Pages

    @ViewBuilder
    private var pageQuand: some View {
        entete("Quand veux-tu retrouver Dieu ?", "Choisis un ou plusieurs moments.")
        ForEach(CreneauJour.tous) { c in
            option(c.titre, c.detail, choisi: r.quand.contains(c.id)) {
                if r.quand.contains(c.id) { r.quand.removeAll { $0 == c.id } } else { r.quand.append(c.id) }
            }
        }
    }

    @ViewBuilder
    private var pageRythme: some View {
        entete("Ton rythme", "Pour placer les moments aux bonnes heures.")
        heureCarte("Je me lève vers", r.lever) { r.lever = min(720, max(240, r.lever + $0 * 15)) }
        heureCarte("Je me couche vers", r.coucher) { r.coucher = min(1500, max(1170, r.coucher + $0 * 15)) }
    }

    @ViewBuilder
    private var pageTemps: some View {
        entete("Combien de temps par jour ?", "Mieux vaut peu, mais chaque jour.")
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            option("5 min", "Je commence", choisi: r.total == 5) { r.total = 5 }
            option("10 min", "Régulier", choisi: r.total == 10) { r.total = 10 }
            option("15 min", "Engagé", choisi: r.total == 15) { r.total = 15 }
            option("30 min", "Profond", choisi: r.total == 30) { r.total = 30 }
        }
        Text("Plutôt prier ou lire ?").font(Style.titre(20)).padding(.top, 8)
        option("Surtout prier", nil, choisi: r.part == "prier") { r.part = "prier" }
        option("Moitié-moitié", nil, choisi: r.part == "moitie") { r.part = "moitie" }
        option("Surtout lire la Bible", nil, choisi: r.part == "lire") { r.part = "lire" }
    }

    @ViewBuilder
    private var pageJours: some View {
        Text("Quels jours ?").font(Style.titre(28))
        HStack(spacing: 6) {
            ForEach(lettres, id: \.0) { j in
                let choisi = r.jours.contains(j.0)
                Button {
                    Haptique.leger()
                    if choisi { r.jours.removeAll { $0 == j.0 } } else { r.jours.append(j.0) }
                } label: {
                    Text(j.1).font(Style.texte(16, .heavy))
                        .foregroundStyle(choisi ? Style.nuit : Color.white)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(choisi ? Style.ambre : Color.white.opacity(0.08)))
                }
                .accessibilityLabel(j.2)
                .accessibilityAddTraits(choisi ? .isSelected : [])
            }
        }
        Text("Que mettre en pause ?").font(Style.titre(20)).padding(.top, 10)
        option("Seulement certaines applis", "Conseillé. Tu les choisis juste après.", choisi: !r.tout) { r.tout = false }
        option("Tout le téléphone", "Sauf les applis que tu autorises", choisi: r.tout) { r.tout = true }
        Text("Les appels d'urgence marchent toujours.")
            .font(Style.texte(14, .medium)).foregroundStyle(Color.white.opacity(0.7))
    }

    @ViewBuilder
    private var pageProgramme: some View {
        entete("Voici ton programme",
               "\(lignes.reduce(0) { $0 + $1.priere + $1.lecture }) min par jour · \(joursTexte)")
        ForEach($lignes) { $l in
            VStack(spacing: 8) {
                HStack {
                    Text(CreneauJour.tous.first { $0.id == l.id }?.titre ?? "").font(Style.texte(18, .heavy))
                    Spacer()
                    Text((l.id == "reveil" ? "vers " : "") + heureTexte(l.heure))
                        .font(Style.texte(18, .heavy)).foregroundStyle(Style.ambre)
                }
                reglage("\(l.priere) min de prière") { l.priere = min(60, max(0, l.priere + $0)) }
                reglage("\(l.lecture) min de lecture") { l.lecture = min(60, max(0, l.lecture + $0)) }
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white.opacity(0.08)))
        }
        Text("\(r.tout ? "Toutes tes applis" : "Tes applis choisies") se rouvrent dès que les minutes sont faites.\(noteProche)\(noteAutres)")
            .font(Style.texte(14, .medium)).foregroundStyle(Color.white.opacity(0.7))
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: Morceaux

    private var noteProche: String {
        let proches = zip(lignes, lignes.dropFirst()).contains { $1.heure > $0.heure && $1.heure - $0.heure < 180 }
        return proches ? " Deux moments à moins de 3 h : le second ne bloque pas si le premier est fait." : ""
    }

    /// Les moments ajoutés à la main ne sont pas touchés par le questionnaire.
    private var noteAutres: String {
        etat.moments.contains { $0.actif && !Moment.idsProgramme.contains($0.id) }
            ? " Les moments que tu as ajoutés toi-même restent actifs." : ""
    }

    private var joursTexte: String {
        if r.jours.count == 7 { return "Tous les jours" }
        if Set(r.jours) == Set([2, 3, 4, 5, 6]) { return "Du lundi au vendredi" }
        return lettres.filter { r.jours.contains($0.0) }.map { String($0.2.prefix(3)) }.joined(separator: ", ")
    }

    private func heureTexte(_ m: Int) -> String {
        let n = (m + 1440) % 1440
        return "\(n / 60):" + String(format: "%02d", n % 60)
    }

    @ViewBuilder
    private func entete(_ titre: String, _ sous: String) -> some View {
        Text(titre).font(Style.titre(28)).fixedSize(horizontal: false, vertical: true)
        Text(sous).font(Style.texte(15, .medium)).foregroundStyle(Color.white.opacity(0.72))
    }

    private func option(_ titre: String, _ sous: String?, choisi: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptique.leger()
            action()
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(titre).font(Style.texte(16, .heavy))
                    if let sous { Text(sous).font(Style.texte(13, .semibold)).opacity(0.65) }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: choisi ? "checkmark.circle.fill" : "circle").font(.system(size: 22))
                    .foregroundStyle(choisi ? Style.ambre : Color.white.opacity(0.3))
            }
            .foregroundStyle(.white)
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(choisi ? Style.ambre.opacity(0.14) : Color.white.opacity(0.07)))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(choisi ? Style.ambre : Color.clear, lineWidth: 2))
        }
        .accessibilityAddTraits(choisi ? .isSelected : [])
    }

    private func heureCarte(_ titre: String, _ minutes: Int, changer: @escaping (Int) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(titre).font(Style.texte(15, .semibold)).foregroundStyle(Color.white.opacity(0.72))
            reglage(heureTexte(minutes), taille: 34, changer: changer)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white.opacity(0.08)))
    }

    private func reglage(_ texte: String, taille: CGFloat = 16, changer: @escaping (Int) -> Void) -> some View {
        HStack {
            rond("minus", "Moins") { changer(-1) }
            Spacer()
            Text(texte).font(Style.texte(taille, .heavy)).monospacedDigit()
            Spacer()
            rond("plus", "Plus") { changer(1) }
        }
    }

    private func rond(_ icone: String, _ nom: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptique.leger()
            action()
        } label: {
            Image(systemName: icone).font(.system(size: 16, weight: .heavy)).foregroundStyle(.white)
                .frame(width: 44, height: 44).background(Circle().fill(Color.white.opacity(0.12)))
        }
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(nom)
    }
}
