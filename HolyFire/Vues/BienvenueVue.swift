import SwiftUI
import FamilyControls

/// Premier lancement en 3 écrans : le lieu secret, son moment, son premier plan. Puis les autorisations.
struct BienvenueVue: View {
    var termine: () -> Void
    @EnvironmentObject var verrou: Verrou
    @EnvironmentObject var etat: Etat
    @State private var page = 0
    @State private var heure = Calendar.current.date(bySettingHour: 6, minute: 30, second: 0, of: Date()) ?? Date()
    @State private var duree = 10
    @State private var planId = PlanLecture.parDefaut
    @State private var enCours = false
    @State private var choixApplis = false

    private let plansProposes = ["psaumes-soif", "marc", "confiance"]

    var body: some View {
        VStack(spacing: 18) {
            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { i in
                    Capsule().fill(i <= page ? Style.ambre : Color.white.opacity(0.15))
                        .frame(width: i == page ? 24 : 8, height: 8)
                }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: page)
            .padding(.top, 8)

            ZStack {
                switch page {
                case 0: intro.transition(transition)
                case 1: moment.transition(transition)
                default: plans.transition(transition)
                }
            }
            .frame(maxHeight: .infinity)

            BoutonFeu(titre: page == 0 ? "Commencer" : (page == 1 ? "Continuer" : (enCours ? "Un instant…" : "Allumer ma flamme")),
                      actif: !enCours) { suivant() }
            Button(page == 0 ? " " : "Retour") {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { page = max(0, page - 1) }
            }
            .font(Style.texte(14, .bold)).foregroundStyle(Color.white.opacity(0.6))
            .frame(minHeight: 30)
            .disabled(page == 0)
        }
        .foregroundStyle(.white)
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Style.nuit.ignoresSafeArea())
        .preferredColorScheme(.dark)
        // Sans applis choisies, le verrou du réveil ne mettrait rien en pause.
        .familyActivityPicker(isPresented: $choixApplis, selection: $verrou.selection)
        .onChange(of: choixApplis) { ouvert in if !ouvert { termine() } }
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

    private var moment: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Ton moment avec Dieu").font(Style.titre(30))
            Text("Choisis l'heure où tu veux le retrouver chaque jour. Tu pourras en ajouter d'autres ensuite.")
                .font(Style.texte(15, .medium)).foregroundStyle(Color.white.opacity(0.72))
            DatePicker("Heure", selection: $heure, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .frame(maxWidth: .infinity)
                .environment(\.locale, Locale(identifier: "fr_BE"))
            Text("Combien de temps ?").font(Style.titre(18))
            HStack(spacing: 10) {
                ForEach([5, 10, 15], id: \.self) { m in
                    Button {
                        Haptique.leger()
                        duree = m
                    } label: {
                        VStack(spacing: 2) {
                            Text("\(m) min").font(Style.texte(17, .heavy))
                            Text(detail(m)).font(Style.texte(11, .bold)).opacity(0.7)
                        }
                        .foregroundStyle(duree == m ? Color(hex: 0x1C1208) : .white)
                        .frame(maxWidth: .infinity, minHeight: 64)
                        .background(RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(duree == m ? AnyShapeStyle(Style.feuOblique) : AnyShapeStyle(Color.white.opacity(0.08))))
                    }
                }
            }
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

    private func detail(_ m: Int) -> String {
        let r = repartition(m)
        return r.lecture > 0 ? "\(r.priere) prière · \(r.lecture) lecture" : "prière"
    }

    private func repartition(_ m: Int) -> (priere: Int, lecture: Int) {
        switch m {
        case 5: return (3, 2)
        case 15: return (10, 5)
        default: return (5, 5)
        }
    }

    private func suivant() {
        Haptique.leger()
        if page < 2 {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { page += 1 }
            return
        }
        guard !enCours else { return }
        enCours = true
        let c = Calendar.current.dateComponents([.hour, .minute], from: heure)
        let h = c.hour ?? 6
        let r = repartition(duree)
        if let i = etat.moments.firstIndex(where: { $0.id == "matin" }) {
            var m = etat.moments[i]
            m.heure = h
            m.minute = c.minute ?? 30
            m.nom = h < 12 ? "Matin" : (h < 18 ? "Après-midi" : "Soir")
            m.priereMin = r.priere
            m.lectureMin = r.lecture
            m.actif = true
            etat.moments[i] = m
        }
        etat.choisirPlan(PlanLecture.avecId(planId))
        Task {
            await verrou.demander()
            await Rappels.demander()
            Haptique.fete()
            if verrou.autorise && verrou.nombreChoisis == 0 { choixApplis = true } else { termine() }
        }
    }
}
