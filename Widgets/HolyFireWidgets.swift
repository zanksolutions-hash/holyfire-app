import WidgetKit
import SwiftUI
import ActivityKit

@main
struct HolyFireWidgets: WidgetBundle {
    var body: some Widget {
        FlammeWidget()
        MomentWidget()
        VersetWidget()
        ActiviteWidget()
    }
}

// MARK: Données

struct Entree: TimelineEntry {
    let date: Date
    let instantane: Instantane
}

extension Instantane {
    static var exemple: Instantane {
        var i = Instantane()
        i.serie = 12
        i.rang = 2
        i.niveau = "Flambeau"
        i.missions = 2
        i.jour = CleJour.de(Date())
        i.dernierJour = CleJour.de(Date())
        i.versets = [VersetJour(jour: CleJour.de(Date()), reference: "Psaume 63:2",
                                texte: "O Dieu! tu es mon Dieu, je te cherche; mon âme a soif de toi.")]
        return i
    }
}

/// Une entrée maintenant, puis une chaque minuit pendant une semaine (verset du jour, flamme qui pâlit).
struct Fournisseur: TimelineProvider {
    func placeholder(in context: Context) -> Entree { Entree(date: Date(), instantane: .exemple) }

    func getSnapshot(in context: Context, completion: @escaping (Entree) -> Void) {
        let i = Instantane.lire()
        completion(Entree(date: Date(), instantane: i.versets.isEmpty ? .exemple : i))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entree>) -> Void) {
        let i = Instantane.lire()
        let cal = Calendar.current
        var entrees = [Entree(date: Date(), instantane: i)]
        var jour = cal.startOfDay(for: Date())
        for _ in 0..<7 {
            jour = cal.date(byAdding: .day, value: 1, to: jour) ?? jour
            entrees.append(Entree(date: jour, instantane: i))
        }
        completion(Timeline(entries: entrees, policy: .atEnd))
    }
}

// MARK: Flamme

struct FlammeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "flamme", provider: Fournisseur()) { e in
            FlammeWidgetVue(e: e)
        }
        .configurationDisplayName("Ma flamme")
        .description("Ta série et tes missions du jour. Touche pour prier tout de suite.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryInline])
    }
}

struct FlammeWidgetVue: View {
    let e: Entree
    @Environment(\.widgetFamily) private var famille

    var body: some View {
        let i = e.instantane
        let serie = i.serie(pour: e.date)
        let missions = i.missions(pour: e.date)
        contenu(i, serie, missions)
            .containerBackground(for: .widget) {
                if famille == .systemSmall || famille == .systemMedium { Teintes.nuit } else { Color.clear }
            }
            .widgetURL(URL(string: "holyfire://priere"))
    }

    @ViewBuilder
    private func contenu(_ i: Instantane, _ serie: Int, _ missions: Int) -> some View {
        switch famille {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    FlammeSimple(rang: i.rang).frame(height: 22).widgetAccentable()
                    Text("\(serie)").font(.system(size: 15, weight: .heavy, design: .rounded))
                }
            }
        case .accessoryInline:
            Label("\(serie) j avec Dieu · \(missions)/3", systemImage: "flame.fill")
        case .systemMedium:
            HStack(spacing: 14) {
                colonne(nom: "Moi", rang: i.rang, vigueur: i.vigueur(pour: e.date), serie: serie, sous: phrase(missions))
                if let p = i.binomePrenom {
                    Rectangle().fill(Color.white.opacity(0.12)).frame(width: 1)
                    let v = Instantane.vigueur(dernierJour: i.binomeDernierJour ?? "", pour: e.date)
                    colonne(nom: p, rang: i.binomeRang ?? 0, vigueur: v, serie: v >= 0.8 ? (i.binomeSerie ?? 0) : 0,
                            sous: v >= 1 ? "a prié aujourd'hui" : "pas encore")
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(missions)/3").font(.system(size: 30, weight: .heavy, design: .rounded))
                        Text("missions du jour").font(.system(size: 12, weight: .bold, design: .rounded)).opacity(0.65)
                        Spacer(minLength: 0)
                        Text(i.prochainMoment.map { "Prochain : \($0)" } ?? "Touche pour prier")
                            .font(.system(size: 12, weight: .heavy, design: .rounded)).foregroundStyle(Teintes.ambre)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .foregroundStyle(.white)
        default:
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .top) {
                    FlammeSimple(rang: i.rang, vigueur: i.vigueur(pour: e.date)).frame(height: 50)
                    Spacer()
                    Text("\(missions)/3").font(.system(size: 12, weight: .heavy, design: .rounded))
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Capsule().fill(Color.white.opacity(0.12)))
                }
                Spacer(minLength: 0)
                Text("\(serie)").font(.system(size: 34, weight: .heavy, design: .rounded))
                Text(serie > 1 ? "jours d'affilée" : "jour d'affilée").font(.system(size: 12, weight: .bold, design: .rounded)).opacity(0.7)
                Text(phrase(missions)).font(.system(size: 11, weight: .heavy, design: .rounded)).foregroundStyle(Teintes.ambre)
            }
            .foregroundStyle(.white)
        }
    }

    private func phrase(_ missions: Int) -> String {
        switch missions {
        case 0: return "Ta flamme t'attend"
        case 3: return "Tout est fait"
        default: return "Encore \(3 - missions) mission\(missions == 2 ? "" : "s")"
        }
    }

    private func colonne(nom: String, rang: Int, vigueur: Double, serie: Int, sous: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            FlammeSimple(rang: rang, vigueur: vigueur).frame(height: 44)
            Spacer(minLength: 0)
            Text(nom).font(.system(size: 13, weight: .heavy, design: .rounded)).lineLimit(1)
            Text("\(serie) j").font(.system(size: 24, weight: .heavy, design: .rounded))
            Text(sous).font(.system(size: 11, weight: .bold, design: .rounded)).foregroundStyle(Teintes.ambre).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: Verset du jour

struct VersetWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "verset", provider: Fournisseur()) { e in
            VersetWidgetVue(e: e)
        }
        .configurationDisplayName("Verset du jour")
        .description("Un verset chaque jour, sur l'écran d'accueil ou l'écran verrouillé.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

struct VersetWidgetVue: View {
    let e: Entree
    @Environment(\.widgetFamily) private var famille

    var body: some View {
        let v = e.instantane.verset(pour: e.date)
        let texte = v?.texte ?? "Ouvre Holy Fire pour recevoir le verset du jour."
        let ref = v?.reference ?? "Holy Fire"
        contenu(texte, ref)
            .containerBackground(for: .widget) {
                if famille == .systemSmall || famille == .systemMedium { Teintes.creme } else { Color.clear }
            }
            .widgetURL(URL(string: "holyfire://lecture"))
    }

    @ViewBuilder
    private func contenu(_ texte: String, _ ref: String) -> some View {
        switch famille {
        case .accessoryInline:
            Text(ref)
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Text(ref).font(.system(size: 12, weight: .heavy, design: .rounded)).widgetAccentable()
                Text(texte).font(.system(size: 12, design: .serif)).lineLimit(3)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    FlammeSimple(rang: e.instantane.rang).frame(height: 14)
                    Text("VERSET DU JOUR").font(.system(size: 10, weight: .heavy, design: .rounded)).tracking(1)
                        .foregroundStyle(Teintes.orange)
                }
                Text(texte)
                    .font(.system(size: famille == .systemSmall ? 14 : 17, design: .serif))
                    .foregroundStyle(Teintes.encre)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                Text(ref).font(.system(size: 12, weight: .heavy, design: .rounded)).foregroundStyle(Teintes.gris)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: Minuteur de prière (Live Activity et Dynamic Island)

struct Chrono: View {
    let s: ActiviteTemps.ContentState

    var body: some View {
        Group {
            if s.enPause || s.fin <= s.debut {
                Text(String(format: "%d:%02d", s.resteSecondes / 60, s.resteSecondes % 60))
            } else {
                Text(timerInterval: s.debut...s.fin, countsDown: true)
            }
        }
        .monospacedDigit()
    }
}

struct ActiviteWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ActiviteTemps.self) { ctx in
            HStack(spacing: 14) {
                FlammeSimple(rang: ctx.attributes.rang).frame(height: 46)
                VStack(alignment: .leading, spacing: 2) {
                    Text(ctx.attributes.titre).font(.system(size: 16, weight: .heavy, design: .rounded))
                    Text(ctx.state.enPause ? "En pause" : ctx.state.etape)
                        .font(.system(size: 13, weight: .bold, design: .rounded)).foregroundStyle(Teintes.ambre)
                }
                Spacer()
                Chrono(s: ctx.state).font(.system(size: 32, weight: .heavy, design: .rounded))
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 110, alignment: .trailing)
            }
            .foregroundStyle(.white)
            .padding(16)
            .activityBackgroundTint(Teintes.nuit)
            .activitySystemActionForegroundColor(.white)
            .widgetURL(URL(string: "holyfire://priere"))
        } dynamicIsland: { ctx in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    FlammeSimple(rang: ctx.attributes.rang).frame(height: 40)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Chrono(s: ctx.state).font(.system(size: 26, weight: .heavy, design: .rounded))
                        .frame(maxWidth: 90, alignment: .trailing)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text(ctx.attributes.titre).font(.system(size: 14, weight: .heavy, design: .rounded))
                        Spacer()
                        Text(ctx.state.enPause ? "En pause" : ctx.state.etape)
                            .font(.system(size: 14, weight: .bold, design: .rounded)).foregroundStyle(Teintes.ambre)
                    }
                }
            } compactLeading: {
                FlammeSimple(rang: ctx.attributes.rang).frame(height: 18)
            } compactTrailing: {
                Chrono(s: ctx.state).font(.system(size: 14, weight: .heavy, design: .rounded))
                    .frame(maxWidth: 48)
            } minimal: {
                FlammeSimple(rang: ctx.attributes.rang).frame(height: 18)
            }
            .widgetURL(URL(string: "holyfire://priere"))
            .keylineTint(Teintes.orange)
        }
    }
}
