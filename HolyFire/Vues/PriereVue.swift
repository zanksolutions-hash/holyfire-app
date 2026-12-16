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
    @State private var etape = 0
    @State private var dernierAuto = 0
    @StateObject private var ecoute = EcouteVoix()
    @AppStorage("priereHard") private var hard = false
    /// Mode Hard : secondes passées dans les étapes où l'on parle, et celles où une voix a été entendue.
    @State private var aParler = 0
    @State private var entendu = 0
    @State private var nonCompte = 0
    @State private var parti: Date?
    @State private var repris = false
    @State private var journal = false
    private let horloge = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    /// Durée gardée une fois la prière finie : le moment se ferme, mais cette prière reste terminée.
    @State private var fige: Int?
    private var total: Int { fige ?? max(60, (etat.momentEnCours?.priereMin ?? 10) * 60) }
    private var etapeAuto: Int { min(4, secondes * 5 / total) }
    /// Part du temps de parole où la voix a été entendue (mode Hard).
    private var partVoix: Double { aParler == 0 ? 0 : Double(entendu) / Double(aParler) }
    /// Le x3 se gagne avec 90 % de voix sur au moins la moitié du temps de parole prévu.
    private var hardGagne: Bool { hard && partVoix >= 0.9 && aParler >= total * 4 / 10 }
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
                Button {
                    Haptique.leger()
                    hard.toggle()
                } label: {
                    Text("Hard").font(Style.texte(13, .heavy))
                        .foregroundStyle(hard ? Style.nuit : Color.white.opacity(0.8))
                        .padding(.horizontal, 12).frame(height: 36)
                        .background(Capsule().fill(hard ? AnyShapeStyle(Style.feu) : AnyShapeStyle(Color.white.opacity(0.08))))
                }
                .accessibilityLabel(hard ? "Mode Hard activé" : "Activer le mode Hard")
                Button { journal = true } label: {
                    Image(systemName: "list.bullet.rectangle").font(.system(size: 16, weight: .bold))
                        .frame(width: 44, height: 44).background(Circle().fill(Color.white.opacity(0.08)))
                }
                .accessibilityLabel("Mes sujets de prière")
            }

            BandeauMoment(ici: .priere, sombre: true)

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
                    Button {
                        withAnimation(.easeInOut(duration: 0.3)) { etape = i }
                    } label: { Text(EtapePriere.toutes[i].nom)
                        .font(Style.texte(13, .heavy))
                        .padding(.horizontal, 11).padding(.vertical, 8)
                        .foregroundStyle(i == etape ? Style.nuit : (i < etape ? Style.ambre : Color.white.opacity(0.55)))
                        .background(Capsule().fill(i == etape ? Color.white : (i < etape ? Style.ambre.opacity(0.18) : Color.white.opacity(0.06))))
                    }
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

            if hard { bandeauHard }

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
                Button {
                    Haptique.leger()
                    withAnimation(.easeInOut(duration: 0.3)) { etape = max(0, etape - 1) }
                } label: {
                    Image(systemName: "chevron.left").font(.system(size: 20, weight: .bold))
                        .frame(width: 60, height: 60).background(Circle().fill(Color.white.opacity(0.1)))
                }
                .disabled(etape == 0)
                .opacity(etape == 0 ? 0.35 : 1)
                .accessibilityLabel("Étape précédente")
                BoutonFeu(titre: etape < 4 ? "Étape suivante" : (reste == 0 ? "Amen" : "Rester dans l'écoute")) {
                    if etape < 4 {
                        withAnimation(.easeInOut(duration: 0.3)) { etape += 1 }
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
            if hard && secondes < total { Task { await ecoute.demarrer() } }
        }
        .onChange(of: hard) { h in
            if h && secondes < total { Task { await ecoute.demarrer() } } else { ecoute.arreter() }
        }
        .onChange(of: secondes) { _ in
            // L'étape avance seule avec le temps, mais on peut revenir en arrière à tout moment.
            if etapeAuto > dernierAuto {
                dernierAuto = etapeAuto
                if etape < etapeAuto { withAnimation(.easeInOut(duration: 0.3)) { etape = etapeAuto } }
            }
        }
        .onDisappear {
            ecoute.arreter()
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
            if hard && etape < 4 {
                ecoute.battement()
                aParler += 1
                if ecoute.voix { entendu += 1 }
            }
            avancer(1)
        }
    }

    private func avancer(_ n: Int) {
        let pas = min(n, total - secondes)
        guard pas > 0 else { return }
        let but = total
        let essai = etat.momentEnCours?.estEssai == true
        secondes += pas
        nonCompte += pas
        if secondes >= but { fige = but }
        etat.ajouterPriere(pas)
        if nonCompte >= 15 {
            vider()
            sauverReprise()
        }
        if secondes >= but {
            vider()
            ecoute.arreter()
            // Une minute d'essai ne compte pas comme la prière du jour.
            if !essai { etat.accomplir(.priere, multiplicateur: hardGagne ? 3 : 1) }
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
            etape = min(4, d.integer(forKey: "priereEtape"))
            dernierAuto = etapeAuto
            aParler = d.integer(forKey: "priereParler")
            entendu = d.integer(forKey: "priereEntendu")
        }
    }

    private func sauverReprise() {
        guard secondes > 0, secondes < total else { return }
        let d = Partage.defaults
        d.set(Jour.aujourdhui, forKey: "priereJour")
        d.set(secondes, forKey: "priereSecondes")
        d.set(etape, forKey: "priereEtape")
        d.set(aParler, forKey: "priereParler")
        d.set(entendu, forKey: "priereEntendu")
    }

    /// Bandeau du mode Hard : part de prière à voix haute et état du micro.
    private var bandeauHard: some View {
        HStack(spacing: 12) {
            Image(systemName: ecoute.refuse ? "mic.slash.fill" : (ecoute.voix ? "waveform" : "mic.fill"))
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(ecoute.voix ? Style.ambre : Color.white.opacity(0.7))
                .frame(width: 40, height: 40)
                .background(Circle().fill(Color.white.opacity(0.08)))
            VStack(alignment: .leading, spacing: 2) {
                if ecoute.refuse {
                    Text("Micro refusé").font(Style.texte(14, .heavy))
                    Text("Autorise le micro dans Réglages > Holy Fire pour jouer en Hard.")
                        .font(Style.texte(12, .semibold)).foregroundStyle(Color.white.opacity(0.65))
                } else if etape == 4 {
                    Text("Écoute : silence permis").font(Style.texte(14, .heavy))
                    Text("Voix haute jusqu'ici : \(Int(partVoix * 100)) %, il faut 90 % pour le x3.")
                        .font(Style.texte(12, .semibold)).foregroundStyle(Color.white.opacity(0.65))
                } else {
                    Text("Hard · XP x3 à 90 % de voix haute").font(Style.texte(14, .heavy))
                    Text("Voix haute : \(Int(partVoix * 100)) %. Garde l'écran ouvert, rien n'est enregistré.")
                        .font(Style.texte(12, .semibold)).foregroundStyle(Color.white.opacity(0.65))
                }
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous)
            .stroke(partVoix >= 0.9 && aParler > 0 ? Style.ambre : Color.white.opacity(0.12), lineWidth: 1.5))
    }
}
