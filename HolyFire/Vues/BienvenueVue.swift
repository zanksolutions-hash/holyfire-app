import SwiftUI
import FamilyControls

/// Premier lancement : l'intro, le questionnaire, le premier plan, les autorisations, puis un essai d'une minute.
struct BienvenueVue: View {
    /// Vrai pour lancer l'essai d'une minute.
    var termine: (Bool) -> Void
    @EnvironmentObject var verrou: Verrou
    @EnvironmentObject var etat: Etat
    @State private var page: Page = .intro
    @State private var planId = PlanLecture.parDefaut
    @State private var enCours = false
    @State private var choixApplis = false
    @State private var choixExceptions = false

    enum Page { case intro, questions, plan, essai }

    private let plansProposes = ["psaumes-soif", "marc", "confiance"]

    var body: some View {
        Group {
            if page == .questions {
                QuestionnaireVue(retour: { aller(.intro) }) { r, lignes in
                    etat.appliquer(lignes, jours: r.jours)
                    verrou.toutes = r.tout
                    aller(.plan)
                }
            } else {
                etape
            }
        }
        .preferredColorScheme(.dark)
        // Sans applis choisies, le verrou du réveil ne mettrait rien en pause.
        .familyActivityPicker(isPresented: $choixApplis, selection: $verrou.selection)
        .background(Color.clear.familyActivityPicker(isPresented: $choixExceptions, selection: $verrou.exceptions))
        .onChange(of: choixApplis) { ouvert in if !ouvert { aller(.essai) } }
        .onChange(of: choixExceptions) { ouvert in if !ouvert { aller(.essai) } }
    }

    private var etape: some View {
        VStack(spacing: 18) {
            ZStack {
                switch page {
                case .plan: plans.transition(transition)
                case .essai: essai.transition(transition)
                default: intro.transition(transition)
                }
            }
            .frame(maxHeight: .infinity)

            BoutonFeu(titre: libelle, actif: !enCours) { suivant() }
            if page == .plan {
                secondaire("Retour") { aller(.questions) }.disabled(enCours)
            } else if page == .essai && essaiPossible {
                secondaire("Plus tard") { termine(false) }
            }
        }
        .foregroundStyle(.white)
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Style.nuit.ignoresSafeArea())
    }

    private var essaiPossible: Bool { verrou.autorise && verrou.pret }

    private var libelle: String {
        switch page {
        case .plan: return enCours ? "Un instant…" : "Allumer ma flamme"
        case .essai: return essaiPossible ? "Faire l'essai d'une minute" : "Commencer"
        default: return "Commencer"
        }
    }

    private func aller(_ p: Page) {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { page = p }
    }

    private func secondaire(_ titre: String, action: @escaping () -> Void) -> some View {
        Button(titre, action: action)
            .font(Style.texte(14, .bold)).foregroundStyle(Color.white.opacity(0.6))
            .frame(minHeight: 44)
    }

    private var essai: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 0)
            FlammeVue(largeur: 130, rang: etat.niveau.rang, interactive: true, joyeuse: true)
            Text("Ton programme est prêt").font(Style.titre(30)).multilineTextAlignment(.center)
            Text(essaiPossible
                 ? "Envie de voir comment ça marche ? L'essai met tes applis en pause. Prie une minute et tout se rouvre. Tu peux l'arrêter à tout moment."
                 : "Temps d'écran n'est pas réglé : tes applis ne se mettront pas en pause. Tu peux le faire plus tard dans l'onglet Moments.")
                .font(Style.texte(16, .medium)).foregroundStyle(Color.white.opacity(0.72)).multilineTextAlignment(.center)
            Spacer(minLength: 0)
        }
    }

    private var transition: AnyTransition {
        .asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity))
    }

    private var intro: some View {
        VStack(spacing: 20) {
            Spacer(minLength: 0)
            ZStack(alignment: .bottom) {
                Circle().fill(RadialGradient(colors: [Style.orange.opacity(0.5), .clear], center: .center, startRadius: 0, endRadius: 120))
                    .frame(width: 240, height: 240).offset(y: 50)
                Braises().frame(height: 200)
                FlammeVue(largeur: 110, rang: 2, interactive: true)
            }
            .frame(height: 210)
            .clipped()
            Text("Holy Fire").font(Style.titre(40))
            Text("« Mais quand tu pries, entre dans ta chambre, ferme ta porte, et prie ton Père qui est là dans le lieu secret. »")
                .font(Style.verset(20)).multilineTextAlignment(.center)
            Text("Matthieu 6:6 · Segond 1910").font(Style.texte(13, .bold)).foregroundStyle(Style.ambre)
            Text("Aux moments que tu choisis, tes applis se mettent en pause jusqu'à la fin de ton temps avec Dieu.")
                .font(Style.texte(15, .medium)).foregroundStyle(Color.white.opacity(0.72)).multilineTextAlignment(.center)
            Spacer(minLength: 0)
        }
    }

    private var plans: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Ton premier plan").font(Style.titre(30))
            Text("Un passage par jour. Tu pourras en changer quand tu veux.")
                .font(Style.texte(15, .medium)).foregroundStyle(Color.white.opacity(0.72))
            ForEach(plansProposes, id: \.self) { id in
                let p = PlanLecture.avecId(id)
                Button {
                    Haptique.leger()
                    planId = id
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "book.closed.fill").font(.system(size: 18, weight: .bold))
                            .foregroundStyle(planId == id ? Color(hex: 0x1C1208) : Style.ambre)
                            .frame(width: 46, height: 46)
                            .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(planId == id ? AnyShapeStyle(Style.feuOblique) : AnyShapeStyle(Color.white.opacity(0.08))))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(p.titre).font(Style.texte(16, .heavy))
                            Text(p.resume).font(Style.texte(13, .semibold)).opacity(0.65)
                        }
                        Spacer()
                        if planId == id { Image(systemName: "checkmark.circle.fill").font(.system(size: 22)).foregroundStyle(Style.ambre) }
                    }
                    .foregroundStyle(.white)
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(planId == id ? Style.ambre : Color.white.opacity(0.1), lineWidth: 1.5))
                }
            }
            Spacer(minLength: 0)
        }
    }

    private func suivant() {
        Haptique.leger()
        switch page {
        case .intro: aller(.questions)
        case .questions: break
        case .essai: termine(essaiPossible)
        case .plan:
            guard !enCours else { return }
            enCours = true
            etat.choisirPlan(PlanLecture.avecId(planId))
            Task {
                await verrou.demander()
                await Rappels.demander()
                Haptique.fete()
                enCours = false
                if verrou.autorise && verrou.toutes {
                    choixExceptions = true
                } else if verrou.autorise && !verrou.pret {
                    choixApplis = true
                } else {
                    aller(.essai)
                }
            }
        }
    }
}
