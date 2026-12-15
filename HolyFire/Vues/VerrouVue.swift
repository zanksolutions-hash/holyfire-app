import SwiftUI

/// Ce que montre l'appli pendant un moment : le téléphone attend la fin du temps avec Dieu.
struct VerrouVue: View {
    @EnvironmentObject var etat: Etat
    @State private var ouvert: Ecran?
    @State private var urgence = false

    enum Ecran: String, Identifiable {
        case priere, lecture
        var id: String { rawValue }
    }

    var body: some View {
        let m = etat.momentEnCours
        VStack(spacing: 20) {
            TimelineView(.everyMinute) { ctx in
                VStack(spacing: 2) {
                    Text(ctx.date, format: .dateTime.hour().minute())
                        .font(.system(size: 64, weight: .light, design: .rounded))
                    Text(m.map { "Moment du \($0.nom.lowercased())" } ?? "Moment avec Dieu")
                        .font(Style.texte(14, .semibold)).foregroundStyle(Color.white.opacity(0.6))
                }
            }

            ZStack {
                Circle().fill(RadialGradient(colors: [Style.orange.opacity(0.5), .clear], center: .center, startRadius: 0, endRadius: 100))
                    .frame(width: 200, height: 200)
                Circle().stroke(Color.white.opacity(0.08), lineWidth: 10)
                Circle().trim(from: 0, to: etat.avancementMoment)
                    .stroke(Style.feuOblique, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 0.6), value: etat.avancementMoment)
                FlammeVue(largeur: 92, rang: etat.niveau.rang)
            }
            .frame(width: 236, height: 236)

            VStack(spacing: 6) {
                Text("Tes applis dorment encore").font(Style.titre(26))
                Text("Encore \(minutes(etat.resteSecondes)) avec Dieu et ton téléphone se réveille.")
                    .font(Style.texte(15, .medium)).foregroundStyle(Color.white.opacity(0.7))
                    .multilineTextAlignment(.center)
            }

            Spacer(minLength: 0)

            HStack(spacing: 12) {
                if let m, m.priereMin > 0 {
                    grosBouton("Prier", "heart.fill", reste(m.priereMin * 60 - etat.secondesPriere), feu: true) { ouvert = .priere }
                }
                if let m, m.lectureMin > 0 {
                    grosBouton("Lire", "book.fill", reste(m.lectureMin * 60 - etat.secondesLecture), feu: m.priereMin == 0) { ouvert = .lecture }
                }
            }

            HStack {
                Link(destination: URL(string: "tel:112")!) {
                    Label("Urgences 112", systemImage: "phone.fill")
                        .font(Style.texte(14, .bold)).foregroundStyle(.white)
                        .padding(.horizontal, 16).frame(minHeight: 44)
                        .background(Capsule().fill(Color.white.opacity(0.08)))
                }
                Spacer()
                Button("Besoin du téléphone ?") { urgence = true }
                    .font(Style.texte(14, .bold)).foregroundStyle(Style.ambre)
                    .frame(minHeight: 44)
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 24).padding(.top, 20).padding(.bottom, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Style.nuit.ignoresSafeArea())
        .fullScreenCover(item: $ouvert) { e in
            switch e {
            case .priere: PriereVue(fermer: { ouvert = nil })
            case .lecture: LectureVue(fermer: { ouvert = nil })
            }
        }
        .sheet(isPresented: $urgence) { UrgenceVue() }
    }

    private func minutes(_ s: Int) -> String {
        let m = Int((Double(s) / 60).rounded(.up))
        return m <= 1 ? "1 minute" : "\(m) minutes"
    }

    private func reste(_ s: Int) -> String { s <= 0 ? "fait" : "reste \(minutes(s))" }

    private func grosBouton(_ titre: String, _ icone: String, _ sous: String, feu: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: icone).font(.system(size: 22, weight: .bold))
                Text(titre).font(Style.texte(17, .heavy))
                Text(sous).font(Style.texte(13, .bold)).opacity(0.75)
            }
            .foregroundStyle(feu ? Color(hex: 0x1C1208) : Color.white)
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(feu ? AnyShapeStyle(Style.feuOblique) : AnyShapeStyle(Color.white.opacity(0.1)))
            )
        }
    }
}

/// Urgence : appeler sans condition, ou prendre un joker de 15 minutes.
struct UrgenceVue: View {
    @EnvironmentObject var etat: Etat
    @Environment(\.dismiss) private var fermer
    /// Dixièmes de seconde tenus sur le bouton du joker.
    @State private var attente = 0
    @State private var enCours = false
    private let duree = 100
    private let horloge = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Besoin du téléphone ?").font(Style.titre(24))
                Spacer()
                BoutonRetour(icone: "xmark") { fermer() }
            }
            Text("Les appels passent toujours. Rien ici ne te bloque en cas de vrai besoin.")
                .font(Style.texte(14, .medium)).foregroundStyle(Style.gris)

            Link(destination: URL(string: "tel:112")!) {
                ligne("112", "Appeler les urgences", "Sans condition, à tout moment", Style.rouge, .white)
            }

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Joker · 15 min de téléphone").font(Style.texte(16, .heavy))
                    Spacer()
                    Text("\(etat.d.jokers) restant\(etat.d.jokers > 1 ? "s" : "")").font(Style.texte(13, .bold)).foregroundStyle(Style.ambre)
                }
                Text("Ton moment est repoussé, pas annulé. La flamme perd 10 XP.")
                    .font(Style.texte(13, .medium)).foregroundStyle(Color.white.opacity(0.7))
                // Il faut garder le doigt posé 10 secondes : relâcher annule.
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.1))
                    GeometryReader { g in
                        Capsule().fill(Style.feu).frame(width: g.size.width * CGFloat(attente) / CGFloat(duree))
                    }
                    Text(libelle).font(Style.texte(15, .heavy)).frame(maxWidth: .infinity)
                }
                .frame(height: 54)
                .clipShape(Capsule())
                .contentShape(Capsule())
                .opacity(etat.d.jokers == 0 ? 0.5 : 1)
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { _ in lancer() }
                    .onEnded { _ in relacher() })
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Garde le doigt posé 10 secondes")
            }
            .foregroundStyle(.white)
            .padding(18)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Style.encre))

            Spacer(minLength: 0)
        }
        .padding(20)
        .padding(.top, 10)
        .background(Style.creme.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .onReceive(horloge) { _ in
            guard enCours else { return }
            attente += 1
            if attente >= duree {
                enCours = false
                etat.utiliserJoker()
                fermer()
            }
        }
    }

    private var libelle: String {
        if enCours { return "Garde le doigt… \((duree - attente + 9) / 10) s" }
        return etat.d.jokers == 0 ? "Plus de joker cette semaine" : "Maintiens 10 s pour un joker"
    }

    private func lancer() {
        guard !enCours, attente == 0, etat.d.jokers > 0 else { return }
        attente = 0
        enCours = true
        Haptique.leger()
    }

    private func relacher() {
        guard enCours else { return }
        enCours = false
        withAnimation(.easeOut(duration: 0.25)) { attente = 0 }
    }

    private func ligne(_ sigle: String, _ titre: String, _ sous: String, _ fond: Color, _ texte: Color) -> some View {
        HStack(spacing: 14) {
            Text(sigle).font(Style.texte(14, .heavy)).foregroundStyle(texte)
                .frame(width: 48, height: 48)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(fond))
            VStack(alignment: .leading, spacing: 2) {
                Text(titre).font(Style.texte(16, .heavy)).foregroundStyle(Style.encre)
                Text(sous).font(Style.texte(13, .semibold)).foregroundStyle(Style.gris)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(Style.gris)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white))
    }
}
