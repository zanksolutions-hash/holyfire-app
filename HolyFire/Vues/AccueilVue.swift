import SwiftUI

struct AccueilVue: View {
    @Binding var onglet: Onglet
    @EnvironmentObject var etat: Etat
    @State private var feuille: Feuille?
    @State private var urgence = false

    enum Feuille: String, Identifiable {
        case journal, verset, recap, binome
        var id: String { rawValue }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(Jour.dateLongue).font(Style.texte(13, .bold)).foregroundStyle(Style.gris)
                    Text(salutation).font(Style.titre(30)).foregroundStyle(Style.encre)
                }

                if etat.verrouAffiche { momentEnCours }

                heros

                HStack {
                    Text("Au programme").font(Style.titre(18))
                    Spacer()
                    Button("Mes moments") { onglet = .moments }
                        .font(Style.texte(13, .heavy)).foregroundStyle(Style.rouge)
                }

                HStack(spacing: 12) {
                    tuile(.lecture, etat.plan.reference(jour: etat.d.jourPlan), "Jour \(etat.d.jourPlan)/\(etat.plan.duree)") { onglet = .bible }
                    tuile(.priere, "Prière guidée", "5 étapes") { onglet = .priere }
                }

                semaine

                Button { feuille = .binome } label: { CarteBinome() }

                HStack(spacing: 12) {
                    petiteCarte("Verset de la semaine", VersetsChoisis.deLaSemaine(Date()).reference,
                                etat.versetApprisCetteSemaine ? "Appris" : "+15 XP", Style.lavande, Style.indigo) { feuille = .verset }
                    petiteCarte("Mes sujets", sousTitreSujets, etat.sujetsExauces.isEmpty ? "Journal" : "\(etat.sujetsExauces.count) exaucé\(etat.sujetsExauces.count > 1 ? "s" : "")",
                                Style.sauge, Style.vert) { feuille = .journal }
                }

                recap
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 120)
        }
        .sheet(item: $feuille) { f in
            Group {
                switch f {
                case .journal: JournalVue()
                case .verset: VersetSemaineVue()
                case .recap: RecapVue()
                case .binome: BinomeVue()
                }
            }
            .environmentObject(etat)
        }
    }

    private var sousTitreSujets: String {
        let n = etat.sujetsEnCours.count
        return n == 0 ? "Confier un sujet" : "\(n) en prière"
    }

    private func petiteCarte(_ titre: String, _ sous: String, _ pastille: String, _ fond: Color, _ couleur: Color,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Text(pastille).font(Style.texte(11, .heavy)).foregroundStyle(couleur)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Capsule().fill(Color.white))
                VStack(alignment: .leading, spacing: 2) {
                    Text(titre).font(Style.texte(15, .heavy)).foregroundStyle(Style.encre)
                    Text(sous).font(Style.texte(12, .bold)).foregroundStyle(Style.gris).lineLimit(1)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(fond))
        }
        .multilineTextAlignment(.leading)
    }

    /// Le récap de la semaine, mis en avant le dimanche.
    private var recap: some View {
        let dimanche = Calendar.current.component(.weekday, from: Date()) == 1
        let r = etat.recapSemaine
        return Button { feuille = .recap } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(dimanche ? "Ton récap du dimanche" : "Ta semaine avec Dieu").font(Style.texte(15, .heavy))
                    Text("\(r.minutes) min · \(r.jours)/7 jours · \(r.chapitres) chapitre\(r.chapitres > 1 ? "s" : "")")
                        .font(Style.texte(12, .bold)).opacity(0.7)
                }
                Spacer()
                Image(systemName: "arrow.up.right").font(.system(size: 14, weight: .heavy))
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(dimanche ? Color.white : Style.sable))
                    .foregroundStyle(Style.encre)
            }
            .foregroundStyle(dimanche ? Color.white : Style.encre)
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(dimanche ? AnyShapeStyle(Style.encre) : AnyShapeStyle(Color.white)))
        }
    }

    private var salutation: String {
        let h = Calendar.current.component(.hour, from: Date())
        return h < 18 ? "Bonjour" : "Bonsoir"
    }

    /// Pendant un moment : où en est le temps avec Dieu, et par quoi commencer.
    private var momentEnCours: some View {
        let m = etat.momentEnCours
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                ZStack {
                    Circle().stroke(Color.white.opacity(0.12), lineWidth: 6)
                    Circle().trim(from: 0, to: etat.avancementMoment)
                        .stroke(Style.feuOblique, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.easeOut(duration: 0.6), value: etat.avancementMoment)
                    FlammeVue(largeur: 30, rang: etat.niveau.rang)
                }
                .frame(width: 64, height: 64)
                VStack(alignment: .leading, spacing: 3) {
                    Text(m.map { "Moment du \($0.nom.lowercased())" } ?? "Moment avec Dieu")
                        .font(Style.texte(13, .bold)).foregroundStyle(Color.white.opacity(0.65))
                    Text("Tes applis dorment encore").font(Style.titre(20))
                    Text("Encore \(minutesRestantes) avec Dieu.")
                        .font(Style.texte(14, .medium)).foregroundStyle(Color.white.opacity(0.75))
                }
            }
            HStack(spacing: 10) {
                if let m, m.priereMin > 0 {
                    actionMoment("Prier", "heart.fill", m.priereMin * 60 - etat.secondesPriere, feu: true) { onglet = .priere }
                }
                if let m, m.lectureMin > 0 {
                    actionMoment("Lire", "book.fill", m.lectureMin * 60 - etat.secondesLecture, feu: m.priereMin == 0) { onglet = .bible }
                }
            }
            Button("Besoin du téléphone ?") { urgence = true }
                .font(Style.texte(13, .heavy)).foregroundStyle(Style.ambre)
                .frame(minHeight: 36)
        }
        .foregroundStyle(.white)
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Style.nuit))
        .sheet(isPresented: $urgence) { UrgenceVue() }
    }

    private var minutesRestantes: String {
        let m = Int((Double(etat.resteSecondes) / 60).rounded(.up))
        return m <= 1 ? "1 minute" : "\(m) minutes"
    }

    private func actionMoment(_ titre: String, _ icone: String, _ reste: Int, feu: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icone).font(.system(size: 15, weight: .bold))
                VStack(alignment: .leading, spacing: 1) {
                    Text(titre).font(Style.texte(15, .heavy))
                    Text(reste <= 0 ? "fait" : "\(Int((Double(reste) / 60).rounded(.up))) min")
                        .font(Style.texte(12, .bold)).opacity(0.75)
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(feu ? Color(hex: 0x1C1208) : Color.white)
            .padding(.horizontal, 14).frame(maxWidth: .infinity, minHeight: 54)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(feu ? AnyShapeStyle(Style.feuOblique) : AnyShapeStyle(Color.white.opacity(0.1))))
        }
    }

    private var heros: some View {
        let m = etat.prochainMoment
        return VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 10) {
                    Pastille(texte: m.map { "Prochain moment · \($0.nom) \($0.heureTexte)" } ?? "Aucun moment programmé",
                             fond: Color.white.opacity(0.12), couleur: .white)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(etat.missionsFaites)").font(Style.titre(44))
                        Text("/ 3 missions").font(Style.texte(20, .bold)).foregroundStyle(Color.white.opacity(0.6))
                    }
                    Text("Ta flamme grandit à chaque temps passé avec Dieu.")
                        .font(Style.texte(14, .medium)).foregroundStyle(Color.white.opacity(0.72))
                        .frame(maxWidth: 190, alignment: .leading)
                }
                Spacer(minLength: 0)
                FlammeVue(largeur: 90, rang: etat.niveau.rang, vigueur: etat.vigueur, interactive: true)
            }
            ProgressView(value: Double(etat.missionsFaites), total: 3)
                .tint(Style.orange)
            Button {
                Haptique.leger()
                onglet = etat.fait(.priere) ? .bible : .priere
            } label: {
                HStack {
                    Text(etat.missionsFaites == 3 ? "Revoir ma flamme" : "Commencer mon temps avec Dieu")
                        .font(Style.texte(15, .heavy)).foregroundStyle(Style.encre)
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 40, height: 40).background(Circle().fill(Style.orange))
                }
                .padding(.leading, 20).padding(.trailing, 8)
                .frame(minHeight: 54)
                .background(Capsule().fill(Color.white))
            }
        }
        .foregroundStyle(.white)
        .padding(22)
        .background(
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 32, style: .continuous).fill(Style.encre)
                Circle().fill(RadialGradient(colors: [Style.orange.opacity(0.45), .clear], center: .center, startRadius: 0, endRadius: 100))
                    .frame(width: 200, height: 200).offset(x: 30, y: -20)
            }
            .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
        )
    }

    private func tuile(_ m: Mission, _ titre: String, _ sous: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 14) {
                Text(m.lettre).font(Style.texte(15, .heavy)).foregroundStyle(m.couleurs.1)
                    .frame(width: 40, height: 40)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                VStack(alignment: .leading, spacing: 2) {
                    Text(titre).font(Style.texte(16, .heavy)).foregroundStyle(Style.encre)
                    Text(etat.fait(m) ? "Fait aujourd'hui" : sous).font(Style.texte(13, .bold)).foregroundStyle(Style.gris)
                }
                if m == .lecture {
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.7))
                            Capsule().fill(Style.feuOblique)
                                .frame(width: max(6, g.size.width * CGFloat(etat.d.jourPlan - 1) / CGFloat(max(1, etat.plan.duree))))
                        }
                    }
                    .frame(height: 6)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(m.couleurs.0))
        }
    }

    private var semaine: some View {
        Carte {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("\(etat.d.serie) jour\(etat.d.serie > 1 ? "s" : "") d'affilée").font(Style.texte(15, .heavy))
                    Spacer()
                    Text("Niveau \(etat.niveau.nom)").font(Style.texte(13, .bold)).foregroundStyle(Style.gris)
                }
                HStack {
                    ForEach(Jour.semaineGlissante) { j in
                        let fait = etat.d.joursFaits.contains(j.cle)
                        let repos = etat.d.joursRepos.contains(j.cle)
                        VStack(spacing: 6) {
                            ZStack {
                                Circle().fill(fait ? AnyShapeStyle(Style.feuOblique) : AnyShapeStyle(repos ? Style.lavande : Style.sable))
                                if repos && !fait {
                                    Image(systemName: "moon.fill").font(.system(size: 13, weight: .bold)).foregroundStyle(Style.indigo)
                                } else {
                                    FlammeForme().fill(fait ? Color.white : Color(hex: 0xC9C3BA))
                                        .frame(width: 12, height: 16)
                                }
                            }
                            .frame(width: 34, height: 34)
                            Text(j.lettre).font(Style.texte(11, .bold)).foregroundStyle(Style.gris)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }
}
