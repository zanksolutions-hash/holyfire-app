import SwiftUI

/// La flamme : XP, niveaux, missions du jour et badges.
struct FlammeEcran: View {
    @Binding var onglet: Onglet
    @EnvironmentObject var etat: Etat
    @State private var examen = false
    @State private var binome = false

    @State private var plus = false

    var body: some View {
        // Rien que la flamme : un toucher ou glisser vers le haut pour le reste.
        GeometryReader { g in
            pagFlamme(g.size.height + g.safeAreaInsets.top + g.safeAreaInsets.bottom)
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture {
            Haptique.leger()
            plus = true
        }
        .simultaneousGesture(DragGesture(minimumDistance: 30).onEnded { v in
            if v.translation.height < -60 { plus = true }
        })
        .sheet(isPresented: $plus) { details.environmentObject(etat) }
    }

    /// Missions, joker, choix de la flamme, binôme et badges.
    private var details: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Ma flamme").font(Style.titre(26)).foregroundStyle(Style.encre)
                    Spacer()
                    BoutonRetour(icone: "xmark") { plus = false }
                }
                HStack {
                    Text("Alimente ta flamme").font(Style.titre(17))
                    Spacer()
                    Text("\(etat.missionsFaites) / 3 aujourd'hui").font(Style.texte(12, .bold)).foregroundStyle(Style.gris)
                }
                ForEach(Mission.allCases) { m in ligne(m) }

                repos

                Carte { ChoixFlamme() }

                Button { binome = true } label: { CarteBinome() }

                Text("Badges").font(Style.titre(17)).padding(.top, 4)
                HStack(spacing: 8) {
                    badge("7 j", "7 jours", etat.d.meilleureSerie >= 7)
                    badge("30 j", "30 jours", etat.d.meilleureSerie >= 30)
                    badge("6 h", "Avant l'aube", etat.d.aube)
                    badge("Ps", "Plan fini", etat.d.xp >= 600)
                }
                HStack(spacing: 8) {
                    badge("✓", "Exaucé", !etat.sujetsExauces.isEmpty)
                    badge("1 v", "Verset appris", !etat.d.versetsAppris.isEmpty)
                    badge("4 v", "4 versets", etat.d.versetsAppris.count >= 4)
                    badge("100", "100 jours", etat.d.meilleureSerie >= 100)
                }
            }
            .padding(20)
        }
        .background(Style.creme.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .sheet(isPresented: $examen) { ExamenVue().environmentObject(etat) }
        .sheet(isPresented: $binome) { BinomeVue().environmentObject(etat) }
    }

    /// Le joker de repos : un jour manqué par semaine sans perdre la série.
    private var repos: some View {
        HStack(spacing: 12) {
            Image(systemName: "moon.zzz.fill").font(.system(size: 18, weight: .bold))
                .foregroundStyle(etat.d.reposDispo ? Style.indigo : Style.gris)
                .frame(width: 40, height: 40)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Style.lavande))
            VStack(alignment: .leading, spacing: 1) {
                Text(etat.d.reposDispo ? "Joker de repos disponible" : "Joker de repos utilisé").font(Style.texte(14, .heavy))
                Text(etat.d.reposDispo ? "Un jour manqué cette semaine ne casse pas ta série."
                                       : "Lis deux jours de suite pour le regagner, ou attends lundi.")
                    .font(Style.texte(12, .bold)).foregroundStyle(Style.gris)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(Style.encre)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white))
    }

    /// La flamme dans son monde, en plein écran.
    private func pagFlamme(_ hauteur: CGFloat) -> some View {
        ZStack {
            MondeFlamme(hauteur: hauteur, arrondi: 0, sol: 0.56)
            VStack(spacing: 0) {
                HStack {
                    BoutonRetour { onglet = .accueil }
                    Spacer()
                    HStack(spacing: 4) {
                        FlammeForme().fill(Style.orange).frame(width: 12, height: 16)
                        Text("\(etat.d.serie) j").font(Style.texte(13, .heavy)).foregroundStyle(Style.encre)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Capsule().fill(Color.white))
                    .accessibilityLabel("\(etat.d.serie) jours d'affilée")
                }
                .padding(.horizontal, 20)
                .padding(.top, 60)
                Spacer()
                VStack(spacing: 10) {
                    Text("\(etat.d.xp) XP").font(Style.titre(40)).monospacedDigit()
                        .contentTransition(.numericText())
                    Text("Niv. \(etat.niveau.rang + 1) · \(etat.niveau.nom)").font(Style.texte(15, .heavy)).opacity(0.85)
                    GeometryReader { b in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.18))
                            Capsule().fill(Style.feu).frame(width: max(12, b.size.width * CGFloat(etat.progression)))
                                .animation(.spring(response: 0.6, dampingFraction: 0.7), value: etat.progression)
                        }
                    }
                    .frame(height: 10)
                    Text(etat.niveau.suivant.map { "\($0.seuil - etat.d.xp) XP avant \($0.nom)" } ?? "Niveau maximum")
                        .font(Style.texte(13, .bold)).opacity(0.75)
                }
                .foregroundStyle(.white)
                .padding(18)
                .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Style.nuit.opacity(0.55)))
                .padding(.horizontal, 20)
                VStack(spacing: 2) {
                    Image(systemName: "chevron.compact.up").font(.system(size: 24, weight: .bold))
                    Text("Touche pour tes missions et badges").font(Style.texte(12, .bold))
                }
                .foregroundStyle(.white.opacity(0.7))
                .padding(.top, 10)
                .padding(.bottom, 112)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { plus = true }
            }
        }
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
                case .lecture: plus = false; onglet = .bible
                case .priere: plus = false; onglet = .priere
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
                BoutonRetour(icone: "xmark", sombre: true) { fermer() }
            }
            VStack(alignment: .leading, spacing: 10) {
                Text("Où as-tu vu Dieu aujourd'hui ?")
                Text("Qu'est-ce que tu veux lui confier ce soir ?")
                Text("Pour quoi veux-tu le remercier ?")
            }
            .font(Style.verset(20))
            .foregroundStyle(Color.white.opacity(0.88))
            TextField("Une phrase à garder", text: $note, axis: .vertical)
                .lineLimit(3...5)
                .font(Style.texte(15, .medium))
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.08)))
            Spacer(minLength: 0)
            BoutonFeu(titre: etat.fait(.examen) ? "Déjà fait ce soir" : "Terminer ma journée · +15 XP", actif: !etat.fait(.examen)) {
                let t = note.trimmingCharacters(in: .whitespacesAndNewlines)
                if !t.isEmpty { etat.d.notesDuSoir = Array((etat.d.notesDuSoir + [t]).suffix(100)) }
                etat.accomplir(.examen)
                fermer()
            }
        }
        .foregroundStyle(.white)
        .padding(20).padding(.top, 10)
        .background(
            ZStack(alignment: .top) {
                Style.nuit
                Circle().fill(RadialGradient(colors: [Style.indigo.opacity(0.55), .clear], center: .center, startRadius: 0, endRadius: 220))
                    .frame(width: 440, height: 440).offset(y: -200)
            }
            .ignoresSafeArea()
        )
        .presentationDetents([.large])
        .preferredColorScheme(.dark)
    }
}

/// La célébration d'un nouveau niveau.
struct PalierVue: View {
    let niveau: Niveau
    @Environment(\.dismiss) private var fermer
    @State private var entree = false
    @AppStorage(StyleFlamme.cle) private var style = StyleFlamme.meche.rawValue

    /// Ce qui a changé sur le visage de Mèche.
    private var eveil: String? {
        guard style == StyleFlamme.meche.rawValue else { return nil }
        switch niveau.rang {
        case 1: return "Mèche entrouvre les yeux."
        case 2: return "Ses yeux sont à demi ouverts."
        case 3: return "Elle est bien éveillée."
        case 4: return "Elle te regarde, les yeux grands ouverts."
        default: return nil
        }
    }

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
            if let eveil {
                Text(eveil).font(Style.texte(16, .heavy)).multilineTextAlignment(.center)
            }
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
        .onAppear {
            Haptique.fete()
            withAnimation(.spring(response: 0.8, dampingFraction: 0.55).delay(0.15)) { entree = true }
        }
    }
}
