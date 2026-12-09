import SwiftUI

/// Prière guidée en 5 étapes, minuteur et flamme qui grandit.
/// Reprend là où on s'était arrêté, continue de compter téléphone verrouillé, et s'affiche dans la Dynamic Island.
struct PriereVue: View {
    var fermer: (() -> Void)? = nil
    /// Affichée comme onglet, au-dessus de la barre du bas.
    var barre = false
    @EnvironmentObject var etat: Etat
    @Environment(\.scenePhase) private var phase
    @State private var secondes = 0
    @State private var enMarche = true
    @State private var etapeChoisie = 0
    @State private var nonCompte = 0
    @State private var parti: Date?
    @State private var repris = false
    @State private var journal = false
    private let horloge = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var total: Int { max(60, (etat.momentEnCours?.priereMin ?? 10) * 60) }
    private var etapeAuto: Int { min(4, secondes * 5 / total) }
    private var etape: Int { max(etapeAuto, etapeChoisie) }
    private var reste: Int { max(0, total - secondes) }

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                if let fermer {
                    Button(action: fermer) {
                        Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold))
                            .frame(width: 44, height: 44).background(Circle().fill(Color.white.opacity(0.08)))
                    }
                    .accessibilityLabel("Retour")
                } else {
                    Color.clear.frame(width: 44, height: 44)
                }
                Spacer()
                Text("Prière guidée · \(total / 60) min").font(Style.texte(14, .bold)).foregroundStyle(Color.white.opacity(0.7))
                Spacer()
                Button { journal = true } label: {
                    Image(systemName: "list.bullet.rectangle").font(.system(size: 16, weight: .bold))
                        .frame(width: 44, height: 44).background(Circle().fill(Color.white.opacity(0.08)))
                }
                .accessibilityLabel("Mes sujets de prière")
            }

            ZStack {
                Circle().fill(RadialGradient(colors: [Style.orange.opacity(0.5), .clear], center: .center, startRadius: 0, endRadius: 95))
                    .frame(width: 190, height: 190)
                Circle().stroke(Color.white.opacity(0.08), lineWidth: 8)
                Circle().trim(from: 0, to: CGFloat(secondes) / CGFloat(total))
                    .stroke(Style.feuOblique, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: secondes)
                VStack(spacing: 4) {
                    FlammeVue(largeur: 56 + 44 * CGFloat(secondes) / CGFloat(total), rang: etat.niveau.rang, interactive: true)
                    Text(String(format: "%d:%02d", reste / 60, reste % 60))
                        .font(.system(size: 34, weight: .heavy, design: .rounded)).monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                }
            }
            .frame(width: 250, height: 250)

            HStack(spacing: 6) {
                ForEach(0..<EtapePriere.toutes.count, id: \.self) { i in
                    Text(EtapePriere.toutes[i].nom)
                        .font(Style.texte(13, .heavy))
                        .padding(.horizontal, 11).padding(.vertical, 8)
                        .foregroundStyle(i == etape ? Style.nuit : (i < etape ? Style.ambre : Color.white.opacity(0.55)))
                        .background(Capsule().fill(i == etape ? Color.white : (i < etape ? Style.ambre.opacity(0.18) : Color.white.opacity(0.06))))
                }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: etape)

            VStack(alignment: .leading, spacing: 10) {
                Text("Étape \(etape + 1) · \(EtapePriere.toutes[etape].nom)".uppercased())
                    .font(Style.texte(12, .heavy)).foregroundStyle(Style.ambre)
                Text(EtapePriere.toutes[etape].invitation).font(Style.verset(22))
                if etape == 3 {
                    let sujets = etat.sujetsEnCours.prefix(4)
                    if sujets.isEmpty {
                        Button("Noter un sujet de prière") { journal = true }
                            .font(Style.texte(14, .heavy)).foregroundStyle(Style.ambre)
                    } else {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(Array(sujets)) { s in
                                HStack(alignment: .top, spacing: 8) {
                                    Circle().fill(Style.ambre).frame(width: 6, height: 6).padding(.top, 7)
                                    Text(s.texte).font(Style.texte(15, .semibold)).foregroundStyle(Color.white.opacity(0.85))
                                }
                            }
                        }
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color.white.opacity(0.06)))
            .id(etape)
            .transition(.opacity.combined(with: .move(edge: .bottom)))

            Spacer(minLength: 0)

            HStack(spacing: 12) {
                Button {
                    Haptique.leger()
                    enMarche.toggle()
                    activite()
                } label: {
                    Image(systemName: enMarche ? "pause.fill" : "play.fill").font(.system(size: 22))
                        .frame(width: 60, height: 60).background(Circle().fill(Color.white.opacity(0.1)))
                }
                .accessibilityLabel(enMarche ? "Pause" : "Reprendre")
                BoutonFeu(titre: etape < 4 ? "Étape suivante" : (reste == 0 ? "Amen" : "Rester dans l'écoute")) {
                    if etape < 4 {
                        withAnimation(.easeInOut(duration: 0.3)) { etapeChoisie = etape + 1 }
                    } else if reste == 0 { fermer?() }
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20).padding(.top, 8)
        .padding(.bottom, barre ? 110 : 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Style.nuit.ignoresSafeArea())
        .sheet(isPresented: $journal) { JournalVue().environmentObject(etat) }
        .onAppear {
            reprendre()
            activite()
        }
        .onDisappear {
            vider()
            sauverReprise()
            ActiviteEnCours.finir()
        }
        .onChange(of: etape) { _ in
            Haptique.leger()
            activite()
        }
        .onChange(of: phase) { p in
            if p == .active {
                rattraper()
                activite()
            } else if parti == nil {
                // Téléphone posé ou verrouillé : on continue de compter (prier les yeux fermés, c'est prier).
                parti = enMarche ? Date() : nil
                sauverReprise()
            }
        }
        .onReceive(horloge) { _ in
            guard enMarche, phase == .active, secondes < total else { return }
            avancer(1)
        }
    }

    private func avancer(_ n: Int) {
        let pas = min(n, total - secondes)
        guard pas > 0 else { return }
        secondes += pas
        nonCompte += pas
        etat.ajouterPriere(pas)
        if nonCompte >= 15 {
            vider()
            sauverReprise()
        }
        if secondes >= total {
            vider()
            etat.accomplir(.priere)
            Partage.defaults.removeObject(forKey: "priereJour")
            ActiviteEnCours.finir()
        }
    }

    private func rattraper() {
        guard let p = parti else { return }
        parti = nil
        avancer(Int(Date().timeIntervalSince(p)))
    }

    private func vider() {
        etat.ajouterTemps(nonCompte)
        nonCompte = 0
    }

    private func activite() {
        guard secondes < total else { return }
        ActiviteEnCours.montrer(titre: "Prière guidée", rang: etat.niveau.rang, reste: reste,
                                etape: EtapePriere.toutes[etape].nom, enPause: !enMarche)
    }

    private func reprendre() {
        guard !repris else { return }
        repris = true
        let d = Partage.defaults
        guard d.string(forKey: "priereJour") == Jour.aujourdhui else { return }
        let s = d.integer(forKey: "priereSecondes")
        if s > 0 && s < total {
            secondes = s
            etapeChoisie = min(4, d.integer(forKey: "priereEtape"))
        }
    }

    private func sauverReprise() {
        guard secondes > 0, secondes < total else { return }
        let d = Partage.defaults
        d.set(Jour.aujourdhui, forKey: "priereJour")
        d.set(secondes, forKey: "priereSecondes")
        d.set(etape, forKey: "priereEtape")
    }
}
