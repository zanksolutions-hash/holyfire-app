import SwiftUI

/// Un verset du passage du jour, avec le titre du chapitre s'il en commence un (passages de plusieurs chapitres).
private struct Ligne: Identifiable {
    let id: String
    let titre: String?
    let chapitre: Chapitre
    let numero: Int
    let texte: String
}

/// Versets visibles à l'écran, gardés hors de l'état de la vue pour ne pas la redessiner à chaque défilement.
private final class Visibles {
    var indices = Set<Int>()
}

/// Lecture du jour : plan choisi, version choisie, chronomètre, versets à garder.
struct LectureVue: View {
    var fermer: (() -> Void)? = nil
    /// Affichée comme onglet, au-dessus de la barre du bas.
    var barre = false
    @EnvironmentObject var etat: Etat
    @Environment(\.scenePhase) private var phase
    @State private var secondes = 0
    @State private var lignes: [Ligne] = []
    @State private var chargement = true
    @State private var plans = false
    @State private var visibles = Visibles()
    @State private var cible: String?
    @State private var nonCompte = 0
    @State private var coche = false
    private let horloge = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    /// Durée gardée une fois atteinte, même si le moment se ferme.
    @State private var fige: Int?
    private var requis: Int { fige ?? max(60, (etat.momentEnCours?.lectureMin ?? 5) * 60) }
    private var plan: PlanLecture { etat.plan }
    private var cle: String { "\(etat.planId)-\(etat.d.jourPlan)-\(etat.version.rawValue)" }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center) {
                if let fermer { BoutonRetour(action: fermer) }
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

            BandeauMoment(ici: .bible)

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 14) {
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
                        } else if lignes.isEmpty {
                            Text("Ouvre ta Bible à \(plan.reference(jour: etat.d.jourPlan)) et lis lentement. Le chronomètre compte ton temps de lecture.")
                                .font(Style.verset(20)).foregroundStyle(Style.encre)
                        } else {
                            ForEach(Array(lignes.enumerated()), id: \.element.id) { i, l in
                                VStack(alignment: .leading, spacing: 8) {
                                    if let t = l.titre {
                                        Text(t).font(Style.titre(20)).foregroundStyle(Style.encre).padding(.top, 8)
                                    }
                                    verset(l)
                                }
                                .id(l.id)
                                .onAppear { vu(i, true) }
                                .onDisappear { vu(i, false) }
                            }
                            Text("Touche un verset pour le garder.").font(Style.texte(12, .semibold)).foregroundStyle(Style.gris)
                        }
                    }
                    .padding(20)
                }
                .onChange(of: cible) { id in
                    guard let id else { return }
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 250_000_000)
                        withAnimation(.easeInOut(duration: 0.4)) { proxy.scrollTo(id, anchor: .top) }
                        cible = nil
                    }
                }
            }
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Color.white))
            .overlay {
                if coche {
                    ZStack {
                        Circle().fill(Style.feuOblique).frame(width: 120, height: 120)
                            .shadow(color: Style.orange.opacity(0.5), radius: 24, y: 10)
                        Image(systemName: "checkmark").font(.system(size: 54, weight: .heavy)).foregroundStyle(.white)
                    }
                    .transition(.scale(scale: 0.3).combined(with: .opacity))
                }
            }

            BoutonFeu(titre: etat.fait(.lecture) ? "Lu aujourd'hui" : (secondes >= requis ? "J'ai lu · +20 à la flamme" : "Encore \(Int((Double(requis - secondes) / 60).rounded(.up))) min de lecture"),
                      actif: secondes >= requis && !etat.fait(.lecture) && !coche) {
                vider()
                withAnimation(.spring(response: 0.4, dampingFraction: 0.55)) { coche = true }
                etat.accomplir(.lecture)
                Partage.defaults.removeObject(forKey: "lecturePosition")
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    withAnimation(.easeOut(duration: 0.25)) { coche = false }
                    fermer?()
                }
            }
        }
        .padding(.horizontal, 20).padding(.top, 8)
        .padding(.bottom, barre ? 110 : 16)
        .background(FondDuJour())
        .sheet(isPresented: $plans) { PlansVue().environmentObject(etat) }
        .task(id: cle) {
            chargement = true
            let lecture = plan.lecture(jour: etat.d.jourPlan)
            let version = etat.version
            lignes = await Task.detached(priority: .userInitiated) {
                var r: [Ligne] = []
                for c in lecture {
                    for v in Bible.versets(c, version: version) {
                        let titre = lecture.count > 1 && r.last?.chapitre != c ? c.reference : nil
                        r.append(Ligne(id: "\(c.reference):\(v.0)", titre: titre, chapitre: c, numero: v.0, texte: v.1))
                    }
                }
                return r
            }.value
            chargement = false
            visibles.indices = []
            // Reprise : temps déjà lu et dernier verset vu sur ce passage.
            let d = Partage.defaults
            secondes = d.string(forKey: "lectureCle") == cle ? d.integer(forKey: "lectureSecondes") : 0
            if let pos = d.string(forKey: "lecturePosition"), pos.hasPrefix(cle + "|") {
                let id = String(pos.dropFirst(cle.count + 1))
                // Au début du passage, on reste en haut pour voir le titre et le premier verset.
                if let i = lignes.firstIndex(where: { $0.id == id }), i >= 6 { cible = id }
            }
        }
        .onReceive(horloge) { _ in
            guard phase == .active, !chargement else { return }
            let but = requis
            secondes += 1
            nonCompte += 1
            if secondes >= but { fige = but }
            etat.ajouterLecture(1)
            if nonCompte >= 10 {
                vider()
                Partage.defaults.set(cle, forKey: "lectureCle")
                Partage.defaults.set(secondes, forKey: "lectureSecondes")
            }
        }
        .onDisappear {
            vider()
            Partage.defaults.set(cle, forKey: "lectureCle")
            Partage.defaults.set(secondes, forKey: "lectureSecondes")
        }
    }

    private func vider() {
        etat.ajouterTemps(nonCompte)
        nonCompte = 0
    }

    /// Retient le premier verset visible, pour reprendre la lecture au même endroit.
    private func vu(_ i: Int, _ visible: Bool) {
        if visible { visibles.indices.insert(i) } else { visibles.indices.remove(i) }
        // On n'enregistre qu'à l'apparition d'un verset : en quittant l'écran, les versets disparaissent
        // un à un et la position retenue glissait vers un verset au hasard (souvent le 4).
        guard visible, let premier = visibles.indices.min(), premier < lignes.count else { return }
        Partage.defaults.set("\(cle)|\(lignes[premier].id)", forKey: "lecturePosition")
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

    private func verset(_ l: Ligne) -> some View {
        let cle = l.id
        let garde = etat.d.versetsGardes.contains(cle)
        return Button { etat.garderVerset(cle) } label: {
            (Text("\(l.numero) ").font(Style.texte(11, .heavy)).foregroundColor(Style.rouge)
             + Text(l.texte).font(Style.verset(20)).foregroundColor(Style.encre))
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
