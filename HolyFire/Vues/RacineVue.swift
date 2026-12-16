import SwiftUI

enum Onglet { case accueil, bible, flamme, moments, priere }

struct RacineVue: View {
    @EnvironmentObject var etat: Etat
    @EnvironmentObject var verrou: Verrou
    @ObservedObject private var nav = Navigation.shared
    @ObservedObject private var binome = BinomeService.shared
    @Environment(\.scenePhase) private var phase
    @AppStorage("bienvenueVue") private var bienvenueVue = false
    @State private var onglet: Onglet = .accueil
    @State private var demarrage = true
    private let horloge = Timer.publish(every: 5, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack(alignment: .top) {
            Group {
                if !bienvenueVue {
                    BienvenueVue { essai in
                        bienvenueVue = true
                        verrou.planifier(etat.tousLesMoments)
                        planifierRappels()
                        if essai { etat.essayerMaintenant(.essai) }
                    }
                } else {
                    ZStack(alignment: .bottom) {
                        Group {
                            switch onglet {
                            case .accueil: AccueilVue(onglet: $onglet)
                            case .bible: LectureVue(fermer: { onglet = .accueil }, barre: true)
                            case .flamme: FlammeEcran(onglet: $onglet)
                            case .moments: MomentsVue(retour: { onglet = .accueil })
                            case .priere: PriereVue(fermer: { onglet = .accueil }, barre: true)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        BarreOnglets(onglet: $onglet)
                    }
                    .background(FondDuJour())
                }
            }
            if demarrage {
                DemarrageVue { withAnimation(.easeOut(duration: 0.45)) { demarrage = false } }
                    .transition(.opacity)
                    .zIndex(4)
            }
            if etat.libere {
                LibereVue().transition(.opacity).zIndex(2)
            }
            if let gain = etat.gain, bienvenueVue, onglet != .flamme || etat.libere {
                GainVue(texte: gain, rang: etat.niveau.rang)
                    .padding(.top, 50)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(3)
            }
            if let m = binome.message {
                Bandeau(texte: m)
                    .padding(.top, 6)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(3)
                    .onTapGesture { binome.message = nil }
            }
        }
        .animation(.easeInOut(duration: 0.35), value: etat.libere)
        .animation(.spring(response: 0.45, dampingFraction: 0.65), value: etat.gain)
        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: binome.message)
        .fullScreenCover(item: $etat.niveauAtteint) { n in PalierVue(niveau: n) }
        .onChange(of: phase) { p in
            if p == .active {
                etat.rafraichir()
                if etat.verrouAffiche { onglet = .accueil }
                verrou.rafraichirAutorisation()
                planifierRappels()
                Task {
                    await etat.preparerVersets()
                    await binome.synchroniser(etat)
                }
            } else if p == .background {
                FondBinome.planifier()
                planifierRappels()
            }
        }
        .onChange(of: etat.moments) { _ in
            verrou.planifier(etat.tousLesMoments)
            planifierRappels()
        }
        .onChange(of: etat.reveil) { _ in verrou.planifier(etat.tousLesMoments) }
        .onChange(of: etat.missionsFaites) { _ in
            planifierRappels()
            Task { await binome.synchroniser(etat) }
        }
        .onReceive(horloge) { _ in etat.rafraichir() }
        .onOpenURL { nav.ouvrir(url: $0) }
        .onChange(of: nav.demande) { o in
            guard let o, bienvenueVue else { return }
            onglet = o
            nav.demande = nil
        }
        .task {
            ActiviteEnCours.nettoyer()
            etat.publierInstantane()
            await etat.preparerVersets()
            if let o = nav.demande, bienvenueVue {
                onglet = o
                nav.demande = nil
            }
        }
    }

    private func planifierRappels() {
        guard bienvenueVue else { return }
        Rappels.planifier(etat.moments, faitAujourdhui: etat.missionsFaites > 0)
        let b = etat.bilan(avant: Rappels.prochainBilan)
        Rappels.planifierBilan(minutes: b.minutes, jours: b.jours)
    }
}

/// Le gain d'XP, visible partout : la flamme sourit et les points montent.
struct GainVue: View {
    let texte: String
    let rang: Int

    var body: some View {
        HStack(spacing: 8) {
            FlammeVue(largeur: 32, rang: rang, joyeuse: true)
            Text(texte).font(Style.titre(24)).foregroundStyle(Style.ambre)
        }
        .padding(.leading, 12).padding(.trailing, 20).padding(.vertical, 6)
        .background(Capsule().fill(Style.nuit).shadow(color: Style.encre.opacity(0.3), radius: 14, y: 8))
        .allowsHitTesting(false)
    }
}

/// La barre flottante du bas, avec la flamme au milieu qui grandit.
struct BarreOnglets: View {
    @Binding var onglet: Onglet
    @EnvironmentObject var etat: Etat

    var body: some View {
        HStack(spacing: 0) {
            bouton(.accueil, "house.fill", "Accueil")
            bouton(.bible, "book.fill", "Bible")
            Button {
                Haptique.leger()
                onglet = .flamme
            } label: {
                FlammeVue(largeur: etat.largeurFlammeBarre, rang: etat.niveau.rang, vigueur: etat.vigueur)
                    .frame(width: 70, height: 80, alignment: .bottom)
                    .shadow(color: Style.orange.opacity(0.45), radius: 10, y: 6)
            }
            .frame(maxWidth: .infinity)
            .offset(y: -24)
            .accessibilityLabel("Ma flamme, \(etat.d.serie) jours d'affilée")
            bouton(.moments, "calendar", "Moments")
            bouton(.priere, "heart.fill", "Prière")
        }
        .frame(height: 68)
        .background(
            Capsule().fill(Style.encre)
                .shadow(color: Style.encre.opacity(0.28), radius: 17, y: 14)
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 4)
    }

    private func bouton(_ o: Onglet, _ icone: String, _ nom: String) -> some View {
        Button {
            if onglet != o { Haptique.leger() }
            onglet = o
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icone).font(.system(size: 19, weight: .semibold))
                Text(nom).font(Style.texte(10, .bold))
            }
            .foregroundStyle(onglet == o ? Color.white : Color.white.opacity(0.6))
            .frame(maxWidth: .infinity, minHeight: 52)
        }
    }
}
