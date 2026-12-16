import SwiftUI
import FamilyControls
import ManagedSettings

// MARK: Journal des sujets et des exaucements

struct JournalVue: View {
    @EnvironmentObject var etat: Etat
    @Environment(\.dismiss) private var fermer
    @State private var nouveau = ""
    @State private var onglet = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    Text("Mes sujets de prière").font(Style.titre(26))
                    Spacer()
                    BoutonRetour(icone: "xmark") { fermer() }
                }
                Picker("Liste", selection: $onglet) {
                    Text("En prière (\(etat.sujetsEnCours.count))").tag(0)
                    Text("Exaucés (\(etat.sujetsExauces.count))").tag(1)
                }
                .pickerStyle(.segmented)

                if onglet == 0 {
                    HStack(alignment: .bottom, spacing: 10) {
                        TextField("Ce que tu confies à Dieu", text: $nouveau, axis: .vertical)
                            .lineLimit(1...4)
                            .font(Style.texte(15, .medium))
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white))
                        Button {
                            etat.ajouterSujet(nouveau)
                            nouveau = ""
                        } label: {
                            Image(systemName: "plus").font(.system(size: 18, weight: .heavy)).foregroundStyle(.white)
                                .frame(width: 50, height: 50).background(Circle().fill(Style.orange))
                        }
                        .accessibilityLabel("Ajouter")
                        .disabled(nouveau.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    if etat.sujetsEnCours.isEmpty {
                        Text("Note ici ce que tu confies à Dieu. Le jour où c'est exaucé, reviens le marquer : tu verras le chemin parcouru.")
                            .font(Style.texte(14, .medium)).foregroundStyle(Style.gris)
                    }
                    ForEach(etat.sujetsEnCours) { s in enCours(s) }
                } else {
                    if etat.sujetsExauces.isEmpty {
                        Text("Les prières exaucées apparaîtront ici, avec le temps qu'il a fallu attendre.")
                            .font(Style.texte(14, .medium)).foregroundStyle(Style.gris)
                    }
                    ForEach(etat.sujetsExauces) { s in exauce(s) }
                }
            }
            .padding(20)
        }
        .background(Style.creme.ignoresSafeArea())
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: etat.d.sujets)
    }

    private func enCours(_ s: Sujet) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(s.texte).font(Style.texte(15, .semibold)).foregroundStyle(Style.encre)
                Text("Confié le \(s.cree.formatted(.dateTime.day().month(.wide)))").font(Style.texte(12, .bold)).foregroundStyle(Style.gris)
            }
            Spacer(minLength: 0)
            Button { etat.exaucer(s.id) } label: {
                Text("Exaucé").font(Style.texte(13, .heavy)).foregroundStyle(Color(hex: 0x1C1208))
                    .padding(.horizontal, 14).frame(minHeight: 38)
                    .background(Capsule().fill(Style.feu))
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white))
        .contextMenu {
            Button(role: .destructive) { etat.retirerSujet(s.id) } label: { Label("Retirer", systemImage: "trash") }
        }
        .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .scale.combined(with: .opacity)))
    }

    private func exauce(_ s: Sujet) -> some View {
        let jours = Calendar.current.dateComponents([.day], from: s.cree, to: s.exauce ?? s.cree).day ?? 0
        return HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark").font(.system(size: 14, weight: .heavy)).foregroundStyle(.white)
                .frame(width: 32, height: 32).background(Circle().fill(Style.vert))
            VStack(alignment: .leading, spacing: 4) {
                Text(s.texte).font(Style.texte(15, .semibold)).foregroundStyle(Style.encre)
                Text(jours < 1 ? "Exaucé le jour même" : "Exaucé après \(jours) jour\(jours > 1 ? "s" : "") · le \((s.exauce ?? Date()).formatted(.dateTime.day().month(.wide)))")
                    .font(Style.texte(12, .bold)).foregroundStyle(Style.vert)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Style.sauge.opacity(0.6)))
        .contextMenu {
            Button(role: .destructive) { etat.retirerSujet(s.id) } label: { Label("Retirer", systemImage: "trash") }
        }
    }
}

// MARK: Les 3 versets du jour (à remettre dans l'ordre)

struct VersetSemaineVue: View {
    @EnvironmentObject var etat: Etat
    @Environment(\.dismiss) private var fermer
    @State private var morceaux: [Morceau] = []
    @State private var melange: [Morceau] = []
    @State private var places = 0
    @State private var faux: Int?
    @State private var texte = ""
    @State private var choix = 0

    struct Morceau: Identifiable, Equatable {
        let id: Int
        let texte: String
    }

    private let refs = VersetsChoisis.troisDuJour(Date())
    private var ref: RefVerset { refs[choix] }
    private var fini: Bool { !morceaux.isEmpty && places == morceaux.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("VERSET \(choix + 1) SUR 3 AUJOURD'HUI").font(Style.texte(12, .heavy)).tracking(1.2).foregroundStyle(Style.rouge)
                    Text(ref.reference).font(Style.titre(26))
                }
                Spacer()
                BoutonRetour(icone: "xmark") { fermer() }
            }

            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { i in
                    Button {
                        Haptique.leger()
                        choix = i
                    } label: {
                        HStack(spacing: 5) {
                            if etat.versetAppris(i) { Image(systemName: "checkmark").font(.system(size: 11, weight: .heavy)) }
                            Text(refs[i].reference).font(Style.texte(12, .heavy)).lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .foregroundStyle(i == choix ? Color.white : Style.encre)
                        .padding(.horizontal, 10).frame(maxWidth: .infinity, minHeight: 36)
                        .background(Capsule().fill(i == choix ? Style.encre : Color.white))
                    }
                }
            }

            Text(morceaux.prefix(places).map(\.texte).joined(separator: " ") + (fini ? "" : " …"))
                .font(Style.verset(22)).foregroundStyle(Style.encre)
                .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
                .padding(18)
                .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color.white))
                .animation(.easeOut(duration: 0.2), value: places)

            if fini {
                VStack(spacing: 10) {
                    FlammeVue(largeur: 60, rang: etat.niveau.rang)
                    Text(etat.versetAppris(choix) ? "Gardé dans ton cœur" : "Bravo").font(Style.titre(22))
                    Text(choix < 2 && !etat.versetAppris(choix + 1) ? "Passe au verset suivant, +5 XP chacun." : "Refais-le ce soir de mémoire : c'est ainsi qu'il reste.")
                        .font(Style.texte(14, .medium)).foregroundStyle(Style.gris).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .transition(.scale.combined(with: .opacity))
            } else if morceaux.isEmpty {
                ProgressView().frame(maxWidth: .infinity)
            } else {
                Text("Touche les morceaux dans l'ordre.").font(Style.texte(13, .bold)).foregroundStyle(Style.gris)
                Flux(espace: 8) {
                    ForEach(melange.filter { $0.id >= places }) { m in
                        Button { toucher(m) } label: {
                            Text(m.texte).font(Style.texte(15, .bold)).foregroundStyle(Style.encre)
                                .padding(.horizontal, 14).padding(.vertical, 10)
                                .background(Capsule().fill(faux == m.id ? Style.peche : Color.white))
                                .offset(x: faux == m.id ? 6 : 0)
                        }
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                .animation(.spring(response: 0.35, dampingFraction: 0.7), value: places)
            }

            Spacer(minLength: 0)

            if fini {
                if choix < 2 {
                    BoutonFeu(titre: "Verset suivant") { choix += 1 }
                } else {
                    BoutonFeu(titre: "Recommencer") { preparer() }
                }
            }
        }
        .padding(20)
        .background(Style.creme.ignoresSafeArea())
        .task(id: choix) {
            morceaux = []
            let v = etat.version
            let r = ref
            texte = await Task.detached { r.texte(v) ?? "" }.value
            preparer()
        }
    }

    private func preparer() {
        let mots = texte.split(separator: " ").map(String.init)
        guard !mots.isEmpty else { return }
        let parMorceau = mots.count <= 12 ? 2 : 3
        var liste: [Morceau] = []
        var i = 0
        while i < mots.count {
            let fin = min(i + parMorceau, mots.count)
            liste.append(Morceau(id: liste.count, texte: mots[i..<fin].joined(separator: " ")))
            i = fin
        }
        morceaux = liste
        var m = liste.shuffled()
        if liste.count > 1 { while m == liste { m.shuffle() } }
        melange = m
        places = 0
        faux = nil
    }

    private func toucher(_ m: Morceau) {
        if m.id == places {
            Haptique.leger()
            places += 1
            if fini {
                if etat.versetAppris(choix) { Haptique.succes() } else { etat.apprendreVerset(choix) }
            }
        } else {
            Haptique.erreur()
            withAnimation(.spring(response: 0.15, dampingFraction: 0.2)) { faux = m.id }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { withAnimation { faux = nil } }
        }
    }
}

// MARK: Récap de la semaine

struct CarteRecap: View {
    let recap: RecapSemaine
    let rang: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("MA SEMAINE AVEC DIEU").font(Style.texte(12, .heavy)).tracking(1.4).foregroundStyle(Style.ambre)
                    Text("\(recap.minutes) minutes").font(Style.titre(36))
                }
                Spacer()
                FlammeSimple(rang: rang).frame(height: 70)
            }
            HStack(spacing: 10) {
                case_("\(recap.jours)/7", "jours")
                case_("\(recap.chapitres)", recap.chapitres > 1 ? "chapitres" : "chapitre")
                case_("\(recap.versets)", recap.versets > 1 ? "versets gardés" : "verset gardé")
            }
            HStack {
                Text("Série : \(recap.serie) jour\(recap.serie > 1 ? "s" : "")").font(Style.texte(14, .heavy))
                Spacer()
                if recap.exauces > 0 {
                    Text("\(recap.exauces) prière\(recap.exauces > 1 ? "s" : "") exaucée\(recap.exauces > 1 ? "s" : "")")
                        .font(Style.texte(14, .heavy)).foregroundStyle(Style.ambre)
                }
            }
            Text("Holy Fire").font(Style.texte(12, .heavy)).foregroundStyle(Color.white.opacity(0.45))
        }
        .foregroundStyle(.white)
        .padding(24)
        .background(
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 32, style: .continuous).fill(Style.nuit)
                Circle().fill(RadialGradient(colors: [Style.orange.opacity(0.45), .clear], center: .center, startRadius: 0, endRadius: 120))
                    .frame(width: 240, height: 240).offset(x: 40, y: -40)
            }
            .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
        )
    }

    private func case_(_ valeur: String, _ nom: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(valeur).font(Style.titre(24))
            Text(nom).font(Style.texte(12, .bold)).foregroundStyle(Color.white.opacity(0.65))
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white.opacity(0.07)))
    }
}

/// Les minutes jour par jour, la comparaison avec la semaine passée et le moment le mieux tenu.
struct BilanJours: View {
    let recap: RecapSemaine

    var body: some View {
        let plus = max(1, recap.parJour.map(\.minutes).max() ?? 1)
        Carte {
            VStack(alignment: .leading, spacing: 12) {
                Text("Minutes par jour").font(Style.texte(16, .heavy))
                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(recap.parJour) { j in
                        VStack(spacing: 5) {
                            Text(j.minutes > 0 ? "\(j.minutes)" : "–").font(Style.texte(12, .heavy))
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(j.minutes > 0 ? Style.orange : Style.sable)
                                .frame(height: max(5, 90 * CGFloat(j.minutes) / CGFloat(plus)))
                            Text(j.lettre).font(Style.texte(12, .bold)).foregroundStyle(Style.gris)
                        }
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(j.nom), \(j.minutes) minutes")
                    }
                }
                .frame(height: 135, alignment: .bottom)
                if let c = comparaison { Text(c).font(Style.texte(14, .heavy)).foregroundStyle(Style.rouge) }
                if recap.appris > 0 {
                    ligne("\(recap.appris) verset\(recap.appris > 1 ? "s" : "") appris par cœur.")
                }
                if let m = recap.meilleur { ligne("Ton moment le mieux tenu : \(m.lowercased()).") }
                if let j = recap.difficile { ligne("Le jour manqué : \(j).") }
            }
            .foregroundStyle(Style.encre)
        }
    }

    private func ligne(_ t: String) -> some View {
        Text(t).font(Style.texte(14, .semibold)).foregroundStyle(Style.gris)
    }

    private var comparaison: String? {
        guard recap.minutesAvant > 0 else { return nil }
        let e = recap.minutes - recap.minutesAvant
        if e == 0 { return "Autant que la semaine passée" }
        return "\(abs(e)) min de \(e > 0 ? "plus" : "moins") que la semaine passée"
    }
}

struct RecapVue: View {
    @EnvironmentObject var etat: Etat
    @Environment(\.dismiss) private var fermer
    @State private var image: Image?

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                Text("Ta semaine").font(Style.titre(28))
                Spacer()
                BoutonRetour(icone: "xmark") { fermer() }
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    CarteRecap(recap: etat.recapSemaine, rang: etat.niveau.rang)
                    BilanJours(recap: etat.recapSemaine)
                    Text(phrase).font(Style.texte(15, .medium)).foregroundStyle(Style.encre)
                }
            }
            .scrollIndicators(.hidden)
            if let image {
                ShareLink(item: image, preview: SharePreview("Ma semaine avec Dieu", image: image)) {
                    Text("Partager ma semaine").font(Style.texte(16, .heavy)).foregroundStyle(Color(hex: 0x1C1208))
                        .frame(maxWidth: .infinity, minHeight: 58).background(Capsule().fill(Style.feu))
                }
            }
        }
        .padding(20)
        .background(Style.creme.ignoresSafeArea())
        .onAppear {
            let r = ImageRenderer(content: CarteRecap(recap: etat.recapSemaine, rang: etat.niveau.rang).frame(width: 360).padding(12))
            r.scale = 3
            if let ui = r.uiImage { image = Image(uiImage: ui) }
        }
    }

    private var phrase: String {
        let r = etat.recapSemaine
        if r.jours >= 7 { return "Sept jours sur sept. Ta flamme n'a pas faibli une seule fois cette semaine." }
        if r.jours >= 4 { return "\(r.jours) jours avec Dieu cette semaine. Encore un peu et c'est tous les jours." }
        if r.jours >= 1 { return "Chaque minute compte. La semaine prochaine, vise un jour de plus." }
        return "Une nouvelle semaine commence. Il suffit de quelques minutes pour rallumer la flamme."
    }
}

// MARK: Fin du moment : les applis se rallument une à une

struct LibereVue: View {
    @EnvironmentObject var etat: Etat
    @State private var allumes = 0
    private let applis: [ApplicationToken] = Array(Bouclier.applisBloquees().prefix(12))
    private let symboles = ["message.fill", "camera.fill", "music.note", "play.rectangle.fill", "envelope.fill", "cart.fill",
                            "gamecontroller.fill", "globe", "photo.fill", "bubble.left.and.bubble.right.fill", "newspaper.fill", "map.fill"]
    private var nombre: Int { applis.isEmpty ? symboles.count : applis.count }

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            FlammeVue(largeur: 80, rang: etat.niveau.rang)
            VStack(spacing: 6) {
                Text("Tes applis sont libres").font(Style.titre(28))
                Text("Merci pour ce temps avec Dieu · +10 XP").font(Style.texte(15, .medium)).foregroundStyle(Color.white.opacity(0.7))
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 4), spacing: 14) {
                ForEach(0..<nombre, id: \.self) { i in
                    tuile(i)
                        .scaleEffect(i < allumes ? 1 : 0.6)
                        .opacity(i < allumes ? 1 : 0.15)
                        .grayscale(i < allumes ? 0 : 1)
                }
            }
            .padding(.horizontal, 8)
            Spacer()
            BoutonFeu(titre: "Continuer") { etat.libere = false }
        }
        .foregroundStyle(.white)
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Style.nuit.ignoresSafeArea())
        .task {
            for i in 1...nombre {
                try? await Task.sleep(nanoseconds: 110_000_000)
                withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { allumes = i }
                if i % 2 == 1 { Haptique.leger() }
            }
            Haptique.succes()
        }
    }

    @ViewBuilder
    private func tuile(_ i: Int) -> some View {
        if applis.isEmpty {
            Image(systemName: symboles[i % symboles.count]).font(.system(size: 24, weight: .semibold))
                .frame(width: 62, height: 62)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.12)))
        } else {
            Label(applis[i]).labelStyle(.iconOnly).scaleEffect(1.7).frame(width: 62, height: 62)
        }
    }
}
