import SwiftUI

/// La flamme : XP, niveaux, missions du jour et badges.
struct FlammeEcran: View {
    @Binding var onglet: Onglet
    @EnvironmentObject var etat: Etat
    @State private var examen = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    BoutonRetour { onglet = .accueil }
                    Text("Ma flamme").font(Style.titre(28))
                    Spacer()
                    HStack(spacing: 4) {
                        FlammeForme().fill(Style.orange).frame(width: 12, height: 16)
                        Text("\(etat.d.serie) j").font(Style.texte(13, .heavy))
                    }
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Capsule().fill(Color.white))
                    Text("\(etat.d.xp) XP").font(Style.texte(13, .heavy)).monospacedDigit()
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(Capsule().fill(Style.encre))
                }

                heros

                HStack {
                    Text("Alimente ta flamme").font(Style.titre(17))
                    Spacer()
                    Text("\(etat.missionsFaites) / 3 aujourd'hui").font(Style.texte(12, .bold)).foregroundStyle(Style.gris)
                }
                ForEach(Mission.allCases) { m in ligne(m) }

                Text("Badges").font(Style.titre(17)).padding(.top, 4)
                HStack(spacing: 8) {
                    badge("7 j", "7 jours", etat.d.meilleureSerie >= 7)
                    badge("30 j", "30 jours", etat.d.meilleureSerie >= 30)
                    badge("6 h", "Avant l'aube", etat.d.aube)
                    badge("Ps", "Plan fini", etat.d.xp >= 600)
                }
            }
            .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 130)
        }
        .sheet(isPresented: $examen) { ExamenVue() }
    }

    private var heros: some View {
        VStack(spacing: 10) {
            ZStack(alignment: .bottom) {
                Circle().fill(RadialGradient(colors: [Style.orange.opacity(0.4), .clear], center: .center, startRadius: 0, endRadius: 115))
                    .frame(width: 230, height: 230).offset(y: 40)
                Braises().frame(height: 170)
                FlammeVue(largeur: etat.largeurFlamme, rang: etat.niveau.rang)
                if let g = etat.gain {
                    Text(g).font(Style.titre(20)).foregroundStyle(Style.rouge)
                        .offset(x: 80, y: -120)
                        .transition(.asymmetric(insertion: .scale.combined(with: .opacity), removal: .move(edge: .top).combined(with: .opacity)))
                }
            }
            .frame(height: 180)
            .clipped()
            .animation(.spring(response: 0.5, dampingFraction: 0.6), value: etat.gain)

            HStack(alignment: .firstTextBaseline) {
                Text("Niv. \(etat.niveau.rang + 1) · \(etat.niveau.nom)").font(Style.titre(20))
                Spacer()
                Text(etat.niveau.suivant.map { "\($0.seuil - etat.d.xp) XP avant \($0.nom)" } ?? "Niveau maximum")
                    .font(Style.texte(13, .bold)).foregroundStyle(Style.brun)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Style.encre.opacity(0.08))
                    Capsule().fill(Style.feu).frame(width: max(12, g.size.width * CGFloat(etat.progression)))
                        .animation(.spring(response: 0.6, dampingFraction: 0.7), value: etat.progression)
                }
            }
            .frame(height: 12)
            if etat.d.serie == 0 {
                Text("Un jour sans temps avec Dieu ramène la flamme à l'étincelle. Elle repart dès aujourd'hui.")
                    .font(Style.texte(12, .semibold)).foregroundStyle(Style.brun)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0xFFE2CF), Color(hex: 0xFFF6EE)], startPoint: .top, endPoint: .bottom))
        )
    }

    private func ligne(_ m: Mission) -> some View {
        let fait = etat.fait(m)
        return HStack(spacing: 12) {
            Text(m.lettre).font(Style.texte(15, .heavy)).foregroundStyle(m.couleurs.1)
                .frame(width: 40, height: 40)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(m.couleurs.0))
            VStack(alignment: .leading, spacing: 1) {
                Text(m.titre).font(Style.texte(14, .heavy))
                Text(m.sousTitre).font(Style.texte(12, .bold)).foregroundStyle(Style.gris)
            }
            Spacer()
            Button {
                switch m {
                case .lecture: onglet = .bible
                case .priere: onglet = .priere
                case .examen: examen = true
                }
            } label: {
                Text(fait ? "Fait" : "+\(m.xp) XP")
                    .font(Style.texte(13, .heavy))
                    .foregroundStyle(fait ? Style.gris : Color(hex: 0x1C1208))
                    .frame(minWidth: 76, minHeight: 40)
                    .background(Capsule().fill(fait ? AnyShapeStyle(Style.sable) : AnyShapeStyle(Style.feu)))
            }
            .disabled(fait)
        }
        .foregroundStyle(Style.encre)
        .padding(.leading, 12).padding(.trailing, 10).padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white))
    }

    private func badge(_ sigle: String, _ nom: String, _ gagne: Bool) -> some View {
        VStack(spacing: 4) {
            Text(sigle).font(Style.texte(14, .heavy))
                .foregroundStyle(gagne ? Color(hex: 0x1C1208) : Color(hex: 0x9A948B))
                .frame(width: 54, height: 54)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(gagne ? AnyShapeStyle(Style.feuOblique) : AnyShapeStyle(Color(hex: 0xECE6DD)))
                )
            Text(nom).font(Style.texte(10, .heavy)).foregroundStyle(gagne ? Style.encre : Style.gris)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityValue(gagne ? "obtenu" : "à gagner")
    }
}

/// Examen du soir : relire sa journée avec Dieu.
struct ExamenVue: View {
    @EnvironmentObject var etat: Etat
    @Environment(\.dismiss) private var fermer
    @State private var note = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                Text("Relis ta journée avec Dieu").font(Style.titre(26))
                Spacer()
                BoutonRetour(icone: "xmark") { fermer() }
            }
            VStack(alignment: .leading, spacing: 10) {
                Text("Où as-tu vu Dieu aujourd'hui ?")
                Text("Qu'est-ce que tu veux lui confier ce soir ?")
                Text("Pour quoi veux-tu le remercier ?")
            }
            .font(Style.verset(20))
            TextField("Une phrase à garder", text: $note, axis: .vertical)
                .lineLimit(3...5)
                .font(Style.texte(15, .medium))
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white))
            Spacer(minLength: 0)
            BoutonFeu(titre: etat.fait(.examen) ? "Déjà fait ce soir" : "Terminer ma journée · +15 XP", actif: !etat.fait(.examen)) {
                let t = note.trimmingCharacters(in: .whitespacesAndNewlines)
                if !t.isEmpty { etat.d.notesDuSoir = Array((etat.d.notesDuSoir + [t]).suffix(100)) }
                etat.accomplir(.examen)
                fermer()
            }
        }
        .padding(20).padding(.top, 10)
        .background(Style.creme.ignoresSafeArea())
        .presentationDetents([.large])
    }
}

/// La célébration d'un nouveau niveau.
struct PalierVue: View {
    let niveau: Niveau
    @Environment(\.dismiss) private var fermer
    @State private var entree = false

    var body: some View {
        VStack(spacing: 16) {
            Text("NOUVEAU NIVEAU").font(Style.texte(12, .heavy)).tracking(1.5).foregroundStyle(Style.ambre)
            ZStack(alignment: .bottom) {
                Circle().fill(RadialGradient(colors: [Style.corail.opacity(0.55), .clear], center: .center, startRadius: 0, endRadius: 160))
                    .frame(width: 320, height: 320).offset(y: 60)
                Braises(nombre: 10).frame(height: 280)
                FlammeVue(largeur: 150, rang: niveau.rang)
                    .scaleEffect(entree ? 1 : 0.4, anchor: .bottom)
                    .opacity(entree ? 1 : 0)
            }
            .frame(height: 290)
            .clipped()
            Text("Niveau \(niveau.rang + 1)").font(Style.texte(15, .bold)).foregroundStyle(Color.white.opacity(0.65))
            Text(niveau.nom).font(Style.titre(44))
            if let s = niveau.suivant {
                Text("Prochain palier : \(s.nom), à \(s.seuil) XP.")
                    .font(Style.texte(15, .medium)).foregroundStyle(Color.white.opacity(0.72))
            }
            HStack(spacing: 12) {
                Text("+1").font(Style.texte(15, .heavy)).foregroundStyle(Color(hex: 0x1C1208))
                    .frame(width: 42, height: 42)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Style.feuOblique))
                Text(niveau.recompense).font(Style.texte(14, .heavy))
                Spacer(minLength: 0)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white.opacity(0.07)))
            Spacer(minLength: 0)
            BoutonFeu(titre: "Continuer") { fermer() }
        }
        .foregroundStyle(.white)
        .padding(22).padding(.top, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Style.nuit.ignoresSafeArea())
        .onAppear { withAnimation(.spring(response: 0.8, dampingFraction: 0.55).delay(0.15)) { entree = true } }
    }
}

/// Premier lancement : le lieu secret, puis l'autorisation Temps d'écran.
struct BienvenueVue: View {
    var termine: () -> Void
    @EnvironmentObject var verrou: Verrou

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            ZStack(alignment: .bottom) {
                Circle().fill(RadialGradient(colors: [Style.orange.opacity(0.5), .clear], center: .center, startRadius: 0, endRadius: 120))
                    .frame(width: 240, height: 240).offset(y: 50)
                Braises().frame(height: 200)
                FlammeVue(largeur: 110, rang: 2)
            }
            .frame(height: 210)
            .clipped()
            Text("Holy Fire").font(Style.titre(40))
            Text("« Mais quand tu pries, entre dans ta chambre, ferme ta porte, et prie ton Père qui est là dans le lieu secret. »")
                .font(Style.verset(20)).multilineTextAlignment(.center)
            Text("Matthieu 6:6 · Segond 1910").font(Style.texte(13, .bold)).foregroundStyle(Style.ambre)
            Text("Aux moments que tu choisis, tes applis se mettent en pause jusqu'à la fin de ton temps avec Dieu.")
                .font(Style.texte(15, .medium)).foregroundStyle(Color.white.opacity(0.72)).multilineTextAlignment(.center)
            Spacer()
            BoutonFeu(titre: "Commencer") {
                Task {
                    await verrou.demander()
                    termine()
                }
            }
        }
        .foregroundStyle(.white)
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Style.nuit.ignoresSafeArea())
    }
}
