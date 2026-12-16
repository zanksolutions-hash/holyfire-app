import SwiftUI
import FamilyControls
import ManagedSettings

/// « Pourquoi mes applis sont bloquées ? » : le moment, ce qui reste, les applis concernées et comment débloquer.
struct PourquoiVue: View {
    @EnvironmentObject var etat: Etat
    @EnvironmentObject var verrou: Verrou
    @Environment(\.dismiss) private var fermer

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    Text("Pourquoi mes applis sont bloquées ?").font(Style.titre(26))
                    Spacer()
                    BoutonRetour(icone: "xmark") { fermer() }
                }
                Carte {
                    VStack(alignment: .leading, spacing: 12) {
                        ligne("Moment", etat.momentEnCours?.titre ?? "Aucun")
                        if let m = etat.momentEnCours {
                            if m.priereMin > 0 { ligne("Prière", reste(m.priereMin * 60 - etat.secondesPriere)) }
                            if m.lectureMin > 0 { ligne("Lecture", reste(m.lectureMin * 60 - etat.secondesLecture)) }
                        }
                        ligne("Mode", verrou.toutes ? "Tout bloquer" : "Seulement certaines")
                        if let p = etat.prochainTexte { ligne("Prochain moment", p) }
                    }
                }
                Carte {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(verrou.toutes ? "Restent ouvertes" : "En pause").font(Style.texte(16, .heavy))
                        if verrou.toutes {
                            if verrou.nombreExceptions == 0 { note("Aucune exception : seules Holy Fire et les urgences restent ouvertes.") }
                            applis(Array(verrou.exceptions.applicationTokens), [])
                        } else {
                            if verrou.nombreChoisis == 0 { note("Aucune appli choisie.") }
                            applis(Array(verrou.selection.applicationTokens), Array(verrou.selection.categoryTokens))
                        }
                        note("Tu peux changer cette liste dans l'onglet Moments.")
                    }
                }
                Carte {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Pour débloquer").font(Style.texte(16, .heavy))
                        note("Termine les minutes de prière et de lecture prévues : tout se rouvre aussitôt. En cas de besoin, un joker donne 15 minutes de téléphone.")
                    }
                }
                BoutonFeu(titre: "Continuer mon moment") { fermer() }
            }
            .foregroundStyle(Style.encre)
            .padding(20)
        }
        .background(Style.creme.ignoresSafeArea())
    }

    private func ligne(_ nom: String, _ valeur: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(nom).font(Style.texte(14, .semibold)).foregroundStyle(Style.gris)
            Spacer()
            Text(valeur).font(Style.texte(15, .heavy)).multilineTextAlignment(.trailing)
        }
    }

    private func note(_ t: String) -> some View {
        Text(t).font(Style.texte(14, .medium)).foregroundStyle(Style.gris)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func reste(_ s: Int) -> String {
        s <= 0 ? "Fait" : "encore \(Partage.minutes(s)) min"
    }

    @ViewBuilder
    private func applis(_ a: [ApplicationToken], _ c: [ActivityCategoryToken]) -> some View {
        ForEach(Array(c.prefix(6)), id: \.self) { t in Label(t).labelStyle(.titleAndIcon).font(Style.texte(14, .semibold)) }
        ForEach(Array(a.prefix(12)), id: \.self) { t in Label(t).labelStyle(.titleAndIcon).font(Style.texte(14, .semibold)) }
        if a.count > 12 { note("et \(a.count - 12) autres") }
    }
}
