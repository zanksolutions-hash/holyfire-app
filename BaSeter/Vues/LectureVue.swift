import SwiftUI

/// Lecture du jour : plan de 30 jours, chronomètre, versets à garder.
struct LectureVue: View {
    var fermer: (() -> Void)? = nil
    @EnvironmentObject var etat: Etat
    @Environment(\.scenePhase) private var phase
    @State private var secondes = 0
    private let horloge = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var requis: Int { max(60, (etat.momentEnCours?.lectureMin ?? 5) * 60) }
    private var passage: Passage { Plan.passage(jour: etat.d.jourPlan) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center) {
                if let fermer {
                    Button(action: fermer) {
                        Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold)).foregroundStyle(Style.encre)
                            .frame(width: 44, height: 44).background(Circle().fill(Color.white))
                    }
                    .accessibilityLabel("Retour")
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Plan · \(Plan.titre)").font(Style.texte(13, .bold)).foregroundStyle(Style.gris)
                    Text("Jour \(etat.d.jourPlan) sur \(Plan.jours)").font(Style.titre(28))
                }
                Spacer()
                Label(String(format: "%d:%02d / %d:00", secondes / 60, secondes % 60, requis / 60), systemImage: "timer")
                    .font(Style.texte(13, .heavy).monospacedDigit())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12).padding(.vertical, 10)
                    .background(Capsule().fill(Style.encre))
            }

            HStack(spacing: 4) {
                ForEach(1...Plan.jours, id: \.self) { j in
                    Capsule()
                        .fill(j < etat.d.jourPlan ? Style.orange : (j == etat.d.jourPlan ? Style.ambre : Color(hex: 0xE4DED4)))
                        .frame(height: 6)
                }
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text(passage.reference).font(Style.verset(32))
                        Spacer()
                        Pastille(texte: "Segond 1910")
                    }
                    if passage.versets.isEmpty {
                        Text("Ouvre ta Bible au \(passage.reference) et lis-le lentement. Le chronomètre compte ton temps de lecture.")
                            .font(Style.verset(20)).foregroundStyle(Style.encre)
                    } else {
                        ForEach(0..<passage.versets.count, id: \.self) { i in
                            let v = passage.versets[i]
                            let garde = etat.d.versetsGardes.contains("\(passage.reference):\(v.0)")
                            Button { etat.garderVerset("\(passage.reference):\(v.0)") } label: {
                                (Text("\(v.0) ").font(Style.texte(11, .heavy)).foregroundColor(Style.rouge)
                                 + Text(v.1).font(Style.verset(20)).foregroundColor(Style.encre))
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 12).padding(.vertical, 8)
                                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(garde ? Color(hex: 0xFFE9DD) : Color.clear))
                            }
                            .accessibilityHint(garde ? "Verset gardé" : "Toucher pour garder ce verset")
                        }
                        Text("Touche un verset pour le garder.").font(Style.texte(12, .semibold)).foregroundStyle(Style.gris)
                    }
                }
                .padding(20)
            }
            .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Color.white))

            BoutonFeu(titre: etat.fait(.lecture) ? "Lu aujourd'hui" : (secondes >= requis ? "J'ai lu · +20 à la flamme" : "Encore \(Int((Double(requis - secondes) / 60).rounded(.up))) min de lecture"),
                      actif: secondes >= requis && !etat.fait(.lecture)) {
                etat.accomplir(.lecture)
                fermer?()
            }
        }
        .padding(.horizontal, 20).padding(.top, 8)
        .padding(.bottom, fermer == nil ? 110 : 16)
        .background(Style.creme.ignoresSafeArea())
        .onReceive(horloge) { _ in
            guard phase == .active else { return }
            secondes += 1
            etat.ajouterLecture(1)
        }
    }
}
