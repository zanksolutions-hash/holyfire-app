import SwiftUI

/// Un chapitre du jour avec son texte dans la version choisie.
private struct Bloc: Identifiable {
    let chapitre: Chapitre
    let versets: [(Int, String)]
    var id: Chapitre { chapitre }
}

/// Lecture du jour : plan choisi, version choisie, chronomètre, versets à garder.
struct LectureVue: View {
    var fermer: (() -> Void)? = nil
    @EnvironmentObject var etat: Etat
    @Environment(\.scenePhase) private var phase
    @State private var secondes = 0
    @State private var blocs: [Bloc] = []
    @State private var chargement = true
    @State private var plans = false
    private let horloge = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var requis: Int { max(60, (etat.momentEnCours?.lectureMin ?? 5) * 60) }
    private var plan: PlanLecture { etat.plan }
    private var cle: String { "\(etat.planId)-\(etat.d.jourPlan)-\(etat.version.rawValue)" }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center) {
                if let fermer {
                    Button(action: fermer) {
                        Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold)).foregroundStyle(Style.encre)
                            .frame(width: 44, height: 44).background(Circle().fill(Color.white))
                    }
                    .accessibilityLabel("Retour")
                }
                Button { plans = true } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            Text(plan.titre).lineLimit(1)
                            Image(systemName: "chevron.down").font(.system(size: 10, weight: .heavy))
                        }
                        .font(Style.texte(13, .bold)).foregroundStyle(Style.rouge)
                        Text("Jour \(etat.d.jourPlan) sur \(plan.duree)").font(Style.titre(28)).foregroundStyle(Style.encre)
                    }
                }
                .accessibilityHint("Choisir un autre plan de lecture")
                Spacer()
                Label(String(format: "%d:%02d / %d:00", secondes / 60, secondes % 60, requis / 60), systemImage: "timer")
                    .font(Style.texte(13, .heavy).monospacedDigit())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12).padding(.vertical, 10)
                    .background(Capsule().fill(Style.encre))
            }

            avancement

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(plan.reference(jour: etat.d.jourPlan)).font(Style.verset(30)).foregroundStyle(Style.encre)
                        Spacer()
                        Menu {
                            ForEach(["Français", "English"], id: \.self) { langue in
                                Section(langue) {
                                    ForEach(Version.allCases.filter { $0.langue == langue }) { v in
                                        Button { etat.version = v } label: {
                                            if v == etat.version { Label(v.nom, systemImage: "checkmark") } else { Text(v.nom) }
                                        }
                                    }
                                }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Text(etat.version.court)
                                Image(systemName: "chevron.down").font(.system(size: 9, weight: .heavy))
                            }
                            .font(Style.texte(12, .heavy)).foregroundStyle(Style.encre)
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(Capsule().fill(Style.creme))
                        }
                        .accessibilityLabel("Version : \(etat.version.nom)")
                    }

                    if chargement {
                        ProgressView().frame(maxWidth: .infinity).padding(.vertical, 40)
                    } else if blocs.allSatisfy({ $0.versets.isEmpty }) {
                        Text("Ouvre ta Bible à \(plan.reference(jour: etat.d.jourPlan)) et lis lentement. Le chronomètre compte ton temps de lecture.")
                            .font(Style.verset(20)).foregroundStyle(Style.encre)
                    } else {
                        ForEach(blocs) { bloc in
                            if blocs.count > 1 {
                                Text(bloc.chapitre.reference).font(Style.titre(20)).foregroundStyle(Style.encre).padding(.top, 8)
                            }
                            ForEach(0..<bloc.versets.count, id: \.self) { i in
                                verset(bloc.chapitre, bloc.versets[i])
                            }
                        }
                        Text("Touche un verset pour le garder.").font(Style.texte(12, .semibold)).foregroundStyle(Style.gris)
                    }
                }
                .padding(20)
            }
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Color.white))

            BoutonFeu(titre: etat.fait(.lecture) ? "Lu aujourd'hui" : (secondes >= requis ? "J'ai lu · +20 à la flamme" : "Encore \(Int((Double(requis - secondes) / 60).rounded(.up))) min de lecture"),
                      actif: secondes >= requis && !etat.fait(.lecture)) {
                etat.accomplir(.lecture)
                fermer?()
            }
        }
        .padding(.horizontal, 20).padding(.top, 8)
        .padding(.bottom, fermer == nil ? 110 : 16)
        .background(Style.creme.ignoresSafeArea())
        .sheet(isPresented: $plans) { PlansVue().environmentObject(etat) }
        .task(id: cle) {
            chargement = true
            let lecture = plan.lecture(jour: etat.d.jourPlan)
            let version = etat.version
            blocs = await Task.detached(priority: .userInitiated) {
                lecture.map { Bloc(chapitre: $0, versets: Bible.versets($0, version: version)) }
            }.value
            chargement = false
        }
        .onReceive(horloge) { _ in
            guard phase == .active else { return }
            secondes += 1
            etat.ajouterLecture(1)
        }
    }

    /// Barre d'avancement du plan : une case par jour pour les plans courts, une jauge sinon.
    @ViewBuilder private var avancement: some View {
        if plan.duree <= 40 {
            HStack(spacing: 4) {
                ForEach(1...plan.duree, id: \.self) { j in
                    Capsule()
                        .fill(j < etat.d.jourPlan ? Style.orange : (j == etat.d.jourPlan ? Style.ambre : Color(hex: 0xE4DED4)))
                        .frame(height: 6)
                }
            }
        } else {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(hex: 0xE4DED4))
                    Capsule().fill(Style.feuOblique)
                        .frame(width: max(6, g.size.width * CGFloat(etat.d.jourPlan - 1) / CGFloat(plan.duree)))
                }
            }
            .frame(height: 6)
        }
    }

    private func verset(_ c: Chapitre, _ v: (Int, String)) -> some View {
        let cle = "\(c.reference):\(v.0)"
        let garde = etat.d.versetsGardes.contains(cle)
        return Button { etat.garderVerset(cle) } label: {
            (Text("\(v.0) ").font(Style.texte(11, .heavy)).foregroundColor(Style.rouge)
             + Text(v.1).font(Style.verset(20)).foregroundColor(Style.encre))
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(garde ? Color(hex: 0xFFE9DD) : Color.clear))
        }
        .accessibilityHint(garde ? "Verset gardé" : "Toucher pour garder ce verset")
    }
}

/// Choix du plan de lecture.
struct PlansVue: View {
    @EnvironmentObject var etat: Etat
    @Environment(\.dismiss) private var dismiss
    @State private var aConfirmer: PlanLecture?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(PlanLecture.tous) { p in
                        Button { choisir(p) } label: { ligne(p) }
                    }
                }
                .padding(20)
            }
            .background(Style.creme.ignoresSafeArea())
            .navigationTitle("Plans de lecture")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") { dismiss() }.font(Style.texte(15, .heavy)).foregroundStyle(Style.rouge)
                }
            }
            .confirmationDialog("Changer de plan ?", isPresented: Binding(get: { aConfirmer != nil }, set: { if !$0 { aConfirmer = nil } }), titleVisibility: .visible) {
                Button("Commencer « \(aConfirmer?.titre ?? "") »") {
                    if let p = aConfirmer { etat.choisirPlan(p); dismiss() }
                }
                Button("Annuler", role: .cancel) { aConfirmer = nil }
            } message: {
                Text("Tu en es au jour \(etat.d.jourPlan) de « \(etat.plan.titre) ». Le nouveau plan commence au jour 1.")
            }
        }
    }

    private func choisir(_ p: PlanLecture) {
        guard p.id != etat.planId else { dismiss(); return }
        if etat.d.jourPlan > 1 { aConfirmer = p } else { etat.choisirPlan(p); dismiss() }
    }

    private func ligne(_ p: PlanLecture) -> some View {
        let actuel = p.id == etat.planId
        return HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous).fill(actuel ? AnyShapeStyle(Style.feu) : AnyShapeStyle(Style.creme))
                Image(systemName: "book.closed.fill").font(.system(size: 18, weight: .bold))
                    .foregroundStyle(actuel ? Color.white : Style.brun)
            }
            .frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 3) {
                Text(p.titre).font(Style.texte(16, .heavy)).foregroundStyle(Style.encre)
                Text(actuel ? "En cours · jour \(etat.d.jourPlan) sur \(p.duree)" : p.resume)
                    .font(Style.texte(13, .semibold)).foregroundStyle(actuel ? Style.rouge : Style.gris)
            }
            Spacer()
            if actuel { Image(systemName: "checkmark.circle.fill").font(.system(size: 22)).foregroundStyle(Style.orange) }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white))
        .multilineTextAlignment(.leading)
    }
}
