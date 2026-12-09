import SwiftUI

/// Petite carte du binôme (accueil et écran de la flamme).
struct CarteBinome: View {
    @EnvironmentObject var etat: Etat
    @ObservedObject private var service = BinomeService.shared

    var body: some View {
        HStack(spacing: 12) {
            if let p = service.partenaire {
                HStack(spacing: -8) {
                    FlammeVue(largeur: 26, rang: etat.niveau.rang, vigueur: etat.vigueur)
                    FlammeVue(largeur: 26, rang: p.rang, vigueur: p.vigueur)
                }
                .frame(width: 48, height: 44)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Avec \(p.prenom)").font(Style.texte(15, .heavy))
                    Text(p.aPrieAujourdhui ? "\(p.prenom) a prié aujourd'hui · \(p.serie) j"
                                           : "Pas encore aujourd'hui · \(p.serie) j")
                        .font(Style.texte(12, .bold)).foregroundStyle(Style.gris)
                }
                Spacer(minLength: 0)
                Image(systemName: "hands.sparkles.fill").font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white).frame(width: 40, height: 40).background(Circle().fill(Style.orange))
            } else {
                Image(systemName: "person.2.fill").font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Style.rouge).frame(width: 40, height: 40)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Style.peche))
                VStack(alignment: .leading, spacing: 1) {
                    Text("Prier à deux").font(Style.texte(15, .heavy))
                    Text("Invite un binôme : vous voyez la flamme l'un de l'autre.")
                        .font(Style.texte(12, .bold)).foregroundStyle(Style.gris)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .heavy)).foregroundStyle(Style.gris)
            }
        }
        .foregroundStyle(Style.encre)
        .multilineTextAlignment(.leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white))
    }
}

/// Le binôme : créer son code, lier quelqu'un, voir sa flamme, prier pour lui.
struct BinomeVue: View {
    @EnvironmentObject var etat: Etat
    @ObservedObject private var service = BinomeService.shared
    @Environment(\.dismiss) private var fermer
    @State private var prenom = ""
    @State private var code = ""
    @State private var confirmer = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    Text("Mon binôme").font(Style.titre(28))
                    Spacer()
                    BoutonRetour(icone: "xmark") { fermer() }
                }
                if service.compte == nil {
                    inscription
                } else if let p = service.partenaire {
                    ensemble(p)
                } else {
                    invitation
                }
                if let e = service.erreur {
                    Text(e).font(Style.texte(13, .bold)).foregroundStyle(Style.rouge)
                }
                Text("Ton binôme voit seulement ton prénom, ta série, ton niveau et si tu as prié aujourd'hui. Rien de ce que tu lis, notes ou demandes ne quitte ton téléphone.")
                    .font(Style.texte(12, .medium)).foregroundStyle(Style.gris)
                if service.compte != nil {
                    Button("Supprimer mon compte binôme") { confirmer = true }
                        .font(Style.texte(13, .bold)).foregroundStyle(Style.gris)
                }
            }
            .padding(20)
        }
        .background(Style.creme.ignoresSafeArea())
        .disabled(service.occupe)
        .confirmationDialog("Supprimer ton compte binôme ?", isPresented: $confirmer, titleVisibility: .visible) {
            Button("Supprimer", role: .destructive) { Task { await service.supprimer() } }
            Button("Annuler", role: .cancel) {}
        } message: {
            Text("Ton code et ton lien avec ton binôme sont effacés du serveur.")
        }
        .task { await service.synchroniser(etat) }
    }

    private var inscription: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Prier à deux, c'est tenir plus longtemps. Choisis un prénom : c'est tout ce que ton binôme verra de toi.")
                .font(Style.texte(15, .medium)).foregroundStyle(Style.encre)
            champ("Ton prénom", $prenom)
            BoutonFeu(titre: service.occupe ? "Un instant…" : "Créer mon code", actif: !prenom.trimmingCharacters(in: .whitespaces).isEmpty) {
                Task { await service.inscrire(prenom: prenom) }
            }
        }
    }

    private var invitation: some View {
        VStack(alignment: .leading, spacing: 14) {
            Carte {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Ton code").font(Style.texte(13, .bold)).foregroundStyle(Style.gris)
                    Text(service.compte?.code ?? "").font(.system(size: 40, weight: .heavy, design: .monospaced)).tracking(4)
                    ShareLink(item: "Prions ensemble sur Holy Fire. Mon code binôme : \(service.compte?.code ?? "")") {
                        Label("Envoyer mon code", systemImage: "square.and.arrow.up")
                            .font(Style.texte(14, .heavy)).foregroundStyle(.white)
                            .padding(.horizontal, 16).frame(minHeight: 44)
                            .background(Capsule().fill(Style.encre))
                    }
                }
            }
            Text("Tu as reçu un code ?").font(Style.titre(17))
            champ("Code à 6 caractères", $code)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
            BoutonFeu(titre: "Devenir binômes", actif: code.filter { $0.isLetter || $0.isNumber }.count == 6) {
                Task { await service.lier(code: code, etat: etat) }
            }
        }
    }

    private func ensemble(_ p: Partenaire) -> some View {
        VStack(spacing: 16) {
            HStack(alignment: .bottom, spacing: 24) {
                flamme(service.compte?.prenom ?? "Moi", etat.niveau.rang, etat.vigueur, etat.d.serie, etat.missionsFaites > 0)
                flamme(p.prenom, p.rang, p.vigueur, p.serie, p.aPrieAujourdhui)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: 0xFFE2CF), Color(hex: 0xFFF6EE)], startPoint: .top, endPoint: .bottom))
            )
            BoutonFeu(titre: service.peutPrier ? "Je prie pour \(p.prenom)" : "Prière envoyée", actif: service.peutPrier) {
                Task { await service.prier() }
            }
            Text("\(p.prenom) reçoit « \(service.compte?.prenom ?? "") prie pour toi ».")
                .font(Style.texte(12, .semibold)).foregroundStyle(Style.gris)
            Button("Ne plus être binômes") { Task { await service.delier() } }
                .font(Style.texte(13, .bold)).foregroundStyle(Style.gris)
        }
    }

    private func flamme(_ nom: String, _ rang: Int, _ vigueur: Double, _ serie: Int, _ fait: Bool) -> some View {
        VStack(spacing: 8) {
            FlammeVue(largeur: 70, rang: rang, vigueur: vigueur)
                .frame(height: 110, alignment: .bottom)
            Text(nom).font(Style.texte(16, .heavy))
            Text("\(serie) jour\(serie > 1 ? "s" : "")").font(Style.texte(13, .bold)).foregroundStyle(Style.brun)
            Pastille(texte: fait ? "A prié aujourd'hui" : "Pas encore", fond: fait ? Style.sauge : Color.white,
                     couleur: fait ? Style.vert : Style.gris)
        }
        .foregroundStyle(Style.encre)
    }

    private func champ(_ titre: String, _ texte: Binding<String>) -> some View {
        TextField(titre, text: texte)
            .font(Style.texte(17, .semibold))
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white))
    }
}
