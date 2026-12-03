import SwiftUI

enum Onglet { case accueil, bible, flamme, moments, priere }

struct RacineVue: View {
    @EnvironmentObject var etat: Etat
    @EnvironmentObject var verrou: Verrou
    @Environment(\.scenePhase) private var phase
    @AppStorage("bienvenueVue") private var bienvenueVue = false
    @State private var onglet: Onglet = .accueil
    private let horloge = Timer.publish(every: 5, on: .main, in: .common).autoconnect()

    var body: some View {
        Group {
            if !bienvenueVue {
                BienvenueVue { bienvenueVue = true; verrou.planifier(etat.tousLesMoments) }
            } else if etat.verrouAffiche {
                VerrouVue()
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
                .background(Style.creme.ignoresSafeArea())
            }
        }
        .sheet(item: $etat.niveauAtteint) { n in PalierVue(niveau: n) }
        .onChange(of: phase) { p in
            if p == .active {
                etat.rafraichir()
                verrou.rafraichirAutorisation()
            }
        }
        .onChange(of: etat.moments) { _ in verrou.planifier(etat.tousLesMoments) }
        .onChange(of: etat.reveil) { _ in verrou.planifier(etat.tousLesMoments) }
        .onReceive(horloge) { _ in etat.rafraichir() }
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
            Button { onglet = .flamme } label: {
                FlammeVue(largeur: etat.largeurFlammeBarre, rang: etat.niveau.rang)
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
        Button { onglet = o } label: {
            VStack(spacing: 3) {
                Image(systemName: icone).font(.system(size: 19, weight: .semibold))
                Text(nom).font(Style.texte(10, .bold))
            }
            .foregroundStyle(onglet == o ? Color.white : Color.white.opacity(0.6))
            .frame(maxWidth: .infinity, minHeight: 52)
        }
    }
}
