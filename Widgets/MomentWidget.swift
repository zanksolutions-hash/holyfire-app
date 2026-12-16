import WidgetKit
import SwiftUI

// Le prochain moment, ou les minutes qui restent pendant un blocage.

/// Ce qui reste du moment en cours, relu dans le groupe d'applis (mêmes clés que Partage.swift).
struct MomentOuvert {
    var priere: Int
    var lecture: Int
    var avancement: Double

    var reste: String {
        var parts: [String] = []
        if priere > 0 { parts.append("\(priere) min de prière") }
        if lecture > 0 { parts.append("\(lecture) min de lecture") }
        return parts.isEmpty ? "Presque fini" : "Reste " + parts.joined(separator: ", ")
    }

    private struct Brut: Decodable {
        var id: String
        var priereMin: Int
        var lectureMin: Int
    }

    static func lire() -> MomentOuvert? {
        let d = Instantane.defaults
        guard d.bool(forKey: "verrouActif"), let id = d.string(forKey: "momentEnCours") else { return nil }
        var tous: [Brut] = [Brut(id: "essai", priereMin: 1, lectureMin: 0)]
        if let donnees = d.data(forKey: "moments"), let liste = try? JSONDecoder().decode([Brut].self, from: donnees) {
            tous += liste
        }
        if let donnees = d.data(forKey: "reveil"), let reveil = try? JSONDecoder().decode(Brut.self, from: donnees) {
            tous.append(reveil)
        } else {
            // Un réveil jamais modifié n'est pas enregistré : valeurs par défaut.
            tous.append(Brut(id: "reveil", priereMin: 5, lectureMin: 5))
        }
        guard let m = tous.first(where: { $0.id == id }) else { return nil }
        let p = max(0, m.priereMin * 60 - d.integer(forKey: "secondesPriere"))
        let l = max(0, m.lectureMin * 60 - d.integer(forKey: "secondesLecture"))
        let total = max(1, (m.priereMin + m.lectureMin) * 60)
        return MomentOuvert(priere: (p + 59) / 60, lecture: (l + 59) / 60,
                            avancement: min(1, max(0, 1 - Double(p + l) / Double(total))))
    }
}

struct EntreeMoment: TimelineEntry {
    let date: Date
    let instantane: Instantane
    var ouvert: MomentOuvert? = nil
    var prochain: MomentCourt? = nil
    var quand: Date? = nil
    /// Le moment commence à cet instant.
    var debut = false
}

struct FournisseurMoment: TimelineProvider {
    private var exemple: EntreeMoment {
        let m = MomentCourt(nom: "Midi", heure: 12, minute: 30, jours: [1, 2, 3, 4, 5, 6, 7], priere: 3, lecture: 0, reveil: false)
        return EntreeMoment(date: Date(), instantane: .exemple, prochain: m, quand: Date().addingTimeInterval(48 * 60))
    }

    func placeholder(in context: Context) -> EntreeMoment { exemple }

    func getSnapshot(in context: Context, completion: @escaping (EntreeMoment) -> Void) {
        completion(context.isPreview ? exemple : maintenant())
    }

    private func maintenant() -> EntreeMoment {
        let i = Instantane.lire()
        let p = MomentCourt.prochain(i.moments ?? [], apres: Date())
        return EntreeMoment(date: Date(), instantane: i, ouvert: MomentOuvert.lire(), prochain: p?.0, quand: p?.1)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<EntreeMoment>) -> Void) {
        let e = maintenant()
        var entrees = [e]
        var suite = Date().addingTimeInterval(3600)
        if e.ouvert != nil {
            suite = Date().addingTimeInterval(30 * 60)
        } else if let m = e.prochain, let q = e.quand {
            entrees.append(EntreeMoment(date: q, instantane: e.instantane, prochain: m, quand: q, debut: true))
            // Juste après le début, on relit l'état : moment ouvert, ou sauté parce que le précédent vient d'être fait.
            suite = q.addingTimeInterval(60)
        }
        completion(Timeline(entries: entrees, policy: .after(suite)))
    }
}

struct MomentWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "moment", provider: FournisseurMoment()) { e in
            MomentWidgetVue(e: e)
        }
        .configurationDisplayName("Prochain moment")
        .description("Ton prochain temps avec Dieu, et les minutes qui restent pour rouvrir tes applis.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

struct MomentWidgetVue: View {
    let e: EntreeMoment
    @Environment(\.widgetFamily) private var famille

    var body: some View {
        contenu
            .containerBackground(for: .widget) {
                if famille == .systemSmall || famille == .systemMedium { Teintes.nuit } else { Color.clear }
            }
            .widgetURL(URL(string: e.ouvert == nil && !e.debut ? "holyfire://moments" : "holyfire://accueil"))
    }

    private var titre: String {
        if e.ouvert != nil { return "Moment en cours" }
        guard let m = e.prochain else { return "Aucun moment" }
        return m.reveil ? "Dès le réveil" : "\(m.nom) · \(m.heureTexte)"
    }

    private var detail: String {
        if let o = e.ouvert { return o.reste }
        return e.prochain?.duree ?? "Règle tes moments dans Holy Fire"
    }

    /// Le temps qui reste avant le moment : iOS le met à jour tout seul.
    @ViewBuilder
    private var compte: some View {
        if e.ouvert == nil, let m = e.prochain, let q = e.quand {
            if e.debut {
                Text("C'est l'heure")
            } else if m.reveil {
                Text("Au prochain lever")
            } else {
                Text("dans \(Text(q, style: .relative))")
            }
        }
    }

    @ViewBuilder
    private var contenu: some View {
        switch famille {
        case .accessoryInline:
            Text(e.ouvert?.reste ?? titre)
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Text(titre).font(.system(size: 14, weight: .heavy, design: .rounded)).widgetAccentable()
                compte.font(.system(size: 12, weight: .semibold, design: .rounded))
                Text(detail).font(.system(size: 12, design: .rounded)).lineLimit(2)
                if let o = e.ouvert { ProgressView(value: o.avancement) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        case .systemMedium:
            HStack(spacing: 16) {
                FlammeSimple(rang: e.instantane.rang, vigueur: e.instantane.vigueur(pour: e.date)).frame(height: 84)
                bloc
            }
            .foregroundStyle(.white)
        default:
            bloc.foregroundStyle(.white)
        }
    }

    private var bloc: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(titre).font(.system(size: famille == .systemMedium ? 21 : 18, weight: .heavy, design: .rounded))
                .minimumScaleFactor(0.7).lineLimit(2)
            compte.font(.system(size: 13, weight: .bold, design: .rounded)).foregroundStyle(Teintes.ambre)
            Text(detail).font(.system(size: 13, weight: .semibold, design: .rounded)).opacity(0.75)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            if let o = e.ouvert { ProgressView(value: o.avancement).tint(Teintes.ambre) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
