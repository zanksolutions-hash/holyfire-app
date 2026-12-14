import SwiftUI

/// Ouverture de l'appli : la flamme s'allume dans la nuit, le nom apparaît, puis le tableau de bord.
struct DemarrageVue: View {
    var fini: () -> Void
    @EnvironmentObject var etat: Etat
    @Environment(\.accessibilityReduceMotion) private var reduire
    @State private var allumee = false
    @State private var lueur = false
    @State private var nom = false

    var body: some View {
        ZStack {
            Style.nuit.ignoresSafeArea()
            Circle()
                .fill(RadialGradient(colors: [Style.orange.opacity(0.55), .clear], center: .center, startRadius: 0, endRadius: 170))
                .frame(width: 340, height: 340)
                .scaleEffect(lueur ? 1 : 0.3)
                .opacity(lueur ? 1 : 0)
                .offset(y: -40)
            VStack(spacing: 22) {
                FlammeVue(largeur: 110, rang: etat.niveau.rang)
                    .scaleEffect(allumee ? 1 : 0.05, anchor: .bottom)
                    .opacity(allumee ? 1 : 0)
                Text("Holy Fire")
                    .font(Style.titre(34)).foregroundStyle(.white)
                    .opacity(nom ? 1 : 0)
                    .offset(y: nom ? 0 : 12)
            }
            Braises(nombre: 9)
                .frame(width: 240, height: 360)
                .opacity(lueur ? 0.9 : 0)
        }
        .onAppear(perform: lancer)
        .accessibilityElement()
        .accessibilityLabel("Holy Fire")
    }

    private func lancer() {
        if reduire {
            allumee = true; lueur = true; nom = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { fini() }
            return
        }
        withAnimation(.spring(response: 0.55, dampingFraction: 0.55).delay(0.15)) { allumee = true }
        withAnimation(.easeOut(duration: 0.8).delay(0.2)) { lueur = true }
        withAnimation(.easeOut(duration: 0.5).delay(0.6)) { nom = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { Haptique.leger() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.7) { fini() }
    }
}
