import SwiftUI
import FamilyControls
import ManagedSettings

/// Les moments programmés à l'avance et le réglage du verrou.
struct MomentsVue: View {
    var retour: (() -> Void)? = nil
    @EnvironmentObject var etat: Etat
    @EnvironmentObject var verrou: Verrou
    @State private var edition: Moment?
    @State private var choixApplis = false
    @State private var choixExceptions = false
    @State private var questionnaire = false
    @AppStorage(StyleFlamme.cle) private var styleFlamme = StyleFlamme.meche.rawValue

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    if let retour { BoutonRetour(action: retour) }
                    Text("Mes moments").font(Style.titre(28))
                    Spacer()
                    Button {
                        edition = Moment(id: UUID().uuidString, nom: "Nouveau", heure: 7, minute: 0,
                                         jours: [1, 2, 3, 4, 5, 6, 7], priereMin: 5, lectureMin: 5, actif: true)
                    } label: {
                        Image(systemName: "plus").font(.system(size: 18, weight: .heavy)).foregroundStyle(.white)
                            .frame(width: 46, height: 46).background(Circle().fill(Style.orange))
                    }
                    .accessibilityLabel("Ajouter un moment")
                }
                Text("À l'heure prévue, tes applis se mettent en pause. Elles se libèrent quand tu as fait la prière et la lecture prévues, dans l'onglet Prière et dans la Bible.")
                    .font(Style.texte(14, .medium)).foregroundStyle(Style.gris)

                Button { questionnaire = true } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "slider.horizontal.3").font(.system(size: 18, weight: .bold)).foregroundStyle(Style.orange)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Régler avec le questionnaire").font(Style.texte(16, .heavy)).foregroundStyle(Style.encre)
                            Text("4 questions pour fixer les moments et les durées").font(Style.texte(13, .semibold)).foregroundStyle(Style.gris)
                        }
                        .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(Style.gris)
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white))
                }
                .buttonStyle(.plain)

                flammeCarte

                reveilCarte

                ForEach(Array(etat.moments.enumerated()), id: \.element.id) { i, m in
                    carte(m, index: i)
                }

                verrouCarte
            }
            .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 120)
        }
        .sheet(item: $edition) { m in
            MomentEdition(moment: m) { nouveau in
                if nouveau.estReveil {
                    etat.reveil = nouveau
                } else if let i = etat.moments.firstIndex(where: { $0.id == nouveau.id }) {
                    etat.moments[i] = nouveau
                } else {
                    etat.moments.append(nouveau)
                }
            } supprimer: { id in
                etat.moments.removeAll { $0.id == id }
            }
        }
        .fullScreenCover(isPresented: $questionnaire, onDismiss: {
            // Sans appli choisie, le programme ne mettrait rien en pause.
            if verrou.autorise && !verrou.pret { choixApplis = true }
        }) {
            QuestionnaireVue(retour: { questionnaire = false }) { r, lignes in
                etat.appliquer(lignes, jours: r.jours)
                verrou.toutes = r.tout
                Haptique.succes()
                questionnaire = false
            }
            .environmentObject(etat)
        }
        .familyActivityPicker(isPresented: $choixApplis, selection: $verrou.selection)
        .background(Color.clear.familyActivityPicker(isPresented: $choixExceptions, selection: $verrou.exceptions))
    }

    private func carte(_ m: Moment, index: Int) -> some View {
        let fonce = index % 3 == 2
        let fond = [Style.peche, Style.sauge, Style.encre][index % 3]
        let detail = fonce ? Color.white.opacity(0.7) : [Style.brun, Style.vert, Style.gris][index % 3]
        return HStack(spacing: 12) {
                Button { edition = m } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(m.heureTexte).font(Style.titre(26))
                            Text(m.nom).font(Style.texte(15, .heavy))
                        }
                        Text(resume(m)).font(Style.texte(13, .bold)).foregroundStyle(detail)
                        Text(joursTexte(m.jours)).font(Style.texte(13, .bold)).foregroundStyle(detail)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Modifier ce moment")
                Toggle("", isOn: Binding(
                    get: { etat.moments[index].actif },
                    set: { etat.moments[index].actif = $0 }))
                    .labelsHidden()
                    .tint(Style.orange)
                    .accessibilityLabel("Moment du \(m.nom.lowercased())")
            }
            .foregroundStyle(fonce ? Color.white : Style.encre)
            .padding(.horizontal, 18).padding(.vertical, 16)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(fond))
            .opacity(m.actif ? 1 : 0.55)
    }

    /// Verrou posé pendant la nuit : au réveil, le téléphone s'ouvre sur Holy Fire.
    private var reveilCarte: some View {
        let r = etat.reveil
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: "sunrise.fill").font(.system(size: 20, weight: .bold)).foregroundStyle(Style.ambre)
                    .frame(width: 44, height: 44)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white.opacity(0.1)))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Dès le réveil").font(Style.texte(17, .heavy))
                    Text(r.actif ? resume(r) : "Éteint").font(Style.texte(13, .bold)).foregroundStyle(Color.white.opacity(0.7))
                }
                Spacer()
                Toggle("", isOn: $etat.reveil.actif).labelsHidden().tint(Style.orange)
                    .accessibilityLabel("Verrou dès le réveil")
            }
            Text("Ton premier regard sur le téléphone est pour Dieu. Les applis se mettent en pause à \(r.heureTexte), pendant ton sommeil, et se libèrent quand tu as fait \(resume(r)). Un moment qui commence moins de 3 h après (le matin, par exemple) ne bloque plus.")
                .font(Style.texte(13, .medium)).foregroundStyle(Color.white.opacity(0.7))
                .fixedSize(horizontal: false, vertical: true)
            if r.actif && verrouDisponible && (!verrou.autorise || !verrou.pret) {
                Button {
                    if verrou.autorise { choixApplis = true }
                    else { Task { await verrou.demander(); verrou.planifier(etat.tousLesMoments) } }
                } label: {
                    Text(verrou.autorise ? "Aucune appli choisie : rien ne sera mis en pause. Choisir les applis"
                                         : "Temps d'écran n'est pas autorisé : rien ne sera mis en pause. Autoriser")
                        .font(Style.texte(13, .heavy)).foregroundStyle(Style.orange)
                        .multilineTextAlignment(.leading)
                        .frame(minHeight: 44)
                }
            }
            Button { edition = r } label: {
                Text("Régler l'heure et la durée").font(Style.texte(14, .heavy)).foregroundStyle(Style.ambre)
                    .frame(minHeight: 44)
            }
        }
        .foregroundStyle(.white)
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Style.encre))
    }

    /// Choix de l'apparence de la flamme, partout dans l'appli.
    private var flammeCarte: some View {
        Carte { ChoixFlamme() }
    }

    /// Les applis et catégories choisies, avec leur icône et leur nom (fournis par iOS).
    private func listeApplis(_ applis: [ApplicationToken], _ categories: [ActivityCategoryToken], titre: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(titre.uppercased()).font(Style.texte(11, .heavy)).tracking(1).foregroundStyle(Style.gris)
            ForEach(Array(categories.prefix(6)), id: \.self) { c in
                Label(c).labelStyle(.titleAndIcon).font(Style.texte(14, .semibold))
            }
            ForEach(Array(applis.prefix(12)), id: \.self) { a in
                Label(a).labelStyle(.titleAndIcon).font(Style.texte(14, .semibold))
            }
            if applis.count > 12 { Text("et \(applis.count - 12) autres").font(Style.texte(12, .bold)).foregroundStyle(Style.gris) }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Style.sable))
    }

    private var verrouCarte: some View {
        Carte {
            VStack(alignment: .leading, spacing: 12) {
                Text("Verrou des applis").font(Style.texte(16, .heavy))
                if !verrouDisponible {
                    Text("Version d'essai : le verrou arrive dès qu'Apple a accordé l'accès à Temps d'écran. Tu peux déjà essayer un moment dans l'appli.")
                        .font(Style.texte(13, .medium)).foregroundStyle(Style.gris)
                } else if !verrou.autorise {
                    Text("Holy Fire a besoin de Temps d'écran pour mettre tes applis en pause.")
                        .font(Style.texte(13, .medium)).foregroundStyle(Style.gris)
                    BoutonFeu(titre: "Autoriser Temps d'écran") { Task { await verrou.demander(); verrou.planifier(etat.tousLesMoments) } }
                } else {
                    Picker("Ce que Holy Fire bloque", selection: $verrou.toutes) {
                        Text("Seulement certaines").tag(false)
                        Text("Tout bloquer").tag(true)
                    }
                    .pickerStyle(.segmented)
                    if verrou.toutes {
                        Button { choixExceptions = true } label: {
                            HStack {
                                Text("Sauf ces applis").font(Style.texte(15, .bold))
                                Spacer()
                                Text(verrou.nombreExceptions == 0 ? "Aucune" : "\(verrou.nombreExceptions)")
                                    .font(Style.texte(13, .heavy)).foregroundStyle(Style.rouge)
                            }
                            .foregroundStyle(Style.encre)
                            .frame(minHeight: 44)
                        }
                        if verrou.nombreExceptions > 0 {
                            listeApplis(Array(verrou.exceptions.applicationTokens), [], titre: "Restent ouvertes")
                        }
                        Text("Pendant tes moments, TOUTES tes applis se mettent en pause, sauf Holy Fire, les appels d'urgence et celles choisies ci-dessus. Pour ne bloquer qu'une appli, choisis « Seulement certaines ».")
                            .font(Style.texte(12, .medium)).foregroundStyle(Style.gris)
                    } else {
                        Button { choixApplis = true } label: {
                            HStack {
                                Text("Applis à mettre en pause").font(Style.texte(15, .bold))
                                Spacer()
                                Text(verrou.nombreChoisis == 0 ? "Choisir" : "\(verrou.nombreChoisis) choisies")
                                    .font(Style.texte(13, .heavy)).foregroundStyle(Style.rouge)
                            }
                            .foregroundStyle(Style.encre)
                            .frame(minHeight: 44)
                        }
                        if verrou.nombreChoisis > 0 {
                            listeApplis(Array(verrou.selection.applicationTokens), Array(verrou.selection.categoryTokens), titre: "En pause pendant tes moments")
                        }
                        if !verrou.selection.categoryTokens.isEmpty {
                            Text("Tu as coché une catégorie entière : toutes ses applis seront en pause. Pour une seule appli, ouvre la catégorie et coche seulement l'appli.")
                                .font(Style.texte(12, .bold)).foregroundStyle(Style.rouge)
                        }
                        Text("Seules les applis listées ici sont mises en pause. Les autres restent ouvertes.")
                            .font(Style.texte(12, .medium)).foregroundStyle(Style.gris)
                    }
                }
                if let e = verrou.erreur {
                    Text(e).font(Style.texte(12, .bold)).foregroundStyle(Style.rouge)
                }
                if !etat.verrouActif {
                    Button("Faire l'essai d'une minute") { etat.essayerMaintenant(.essai) }
                        .font(Style.texte(14, .heavy)).foregroundStyle(Style.rouge)
                        .frame(minHeight: 44)
                }
            }
        }
    }

    private func resume(_ m: Moment) -> String {
        var parts: [String] = []
        if m.priereMin > 0 { parts.append("\(m.priereMin) min de prière") }
        if m.lectureMin > 0 { parts.append("\(m.lectureMin) min de lecture") }
        return parts.isEmpty ? "Rien à faire" : parts.joined(separator: " + ")
    }

    private func joursTexte(_ jours: [Int]) -> String {
        if jours.count == 7 { return "Tous les jours" }
        if Set(jours) == Set([2, 3, 4, 5, 6]) { return "Du lundi au vendredi" }
        let noms = [1: "dim", 2: "lun", 3: "mar", 4: "mer", 5: "jeu", 6: "ven", 7: "sam"]
        return [2, 3, 4, 5, 6, 7, 1].filter { jours.contains($0) }.compactMap { noms[$0] }.joined(separator: ", ")
    }
}

/// Réglage d'un moment : heure, jours, durées.
struct MomentEdition: View {
    @State var moment: Moment
    var enregistrer: (Moment) -> Void
    var supprimer: (String) -> Void
    @Environment(\.dismiss) private var fermer

    private let lettres: [(Int, String)] = [(2, "L"), (3, "M"), (4, "M"), (5, "J"), (6, "V"), (7, "S"), (1, "D")]

    var body: some View {
        NavigationStack {
            Form {
                if moment.estReveil {
                    Section {
                        DatePicker("Pause des applis à", selection: heure, displayedComponents: .hourAndMinute)
                    } header: { Text("Pendant ton sommeil") } footer: {
                        Text("Choisis une heure où tu dors déjà, par exemple 3:00. iOS ne sait pas quand tu te réveilles : le verrou t'attend.")
                    }
                } else {
                    Section("Moment") {
                        TextField("Nom", text: $moment.nom)
                        DatePicker("Heure", selection: heure, displayedComponents: .hourAndMinute)
                    }
                }
                Section("Jours") {
                    HStack(spacing: 6) {
                        ForEach(0..<lettres.count, id: \.self) { i in
                            let j = lettres[i]
                            let choisi = moment.jours.contains(j.0)
                            Button {
                                if choisi { moment.jours.removeAll { $0 == j.0 } } else { moment.jours.append(j.0) }
                            } label: {
                                Text(j.1).font(Style.texte(15, .heavy))
                                    .foregroundStyle(choisi ? Color.white : Style.encre)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(choisi ? Style.encre : Style.sable))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Section("Temps avec Dieu") {
                    Stepper("Prière : \(moment.priereMin) min", value: $moment.priereMin, in: 0...60)
                    Stepper("Lecture : \(moment.lectureMin) min", value: $moment.lectureMin, in: 0...60)
                }
                if !moment.estReveil {
                    Section {
                        Button("Supprimer ce moment", role: .destructive) { supprimer(moment.id); fermer() }
                    }
                }
            }
            .navigationTitle(moment.estReveil ? "Dès le réveil" : moment.nom)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { fermer() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") { enregistrer(moment); fermer() }
                        .disabled(moment.jours.isEmpty || moment.dureeTotale == 0)
                }
            }
        }
    }

    private var heure: Binding<Date> {
        Binding(
            get: { Calendar.current.date(bySettingHour: moment.heure, minute: moment.minute, second: 0, of: Date()) ?? Date() },
            set: { d in
                let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                moment.heure = c.hour ?? 0
                moment.minute = c.minute ?? 0
            })
    }
}
