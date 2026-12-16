// Réveillé par iOS à l'heure de chaque moment : pose le voile sur les applis choisies.
// Il ne le lève jamais : c'est l'appli qui le lève quand le temps avec Dieu est fait.
import DeviceActivity
import Foundation

class MoniteurExtension: DeviceActivityMonitor {
    /// Un joker de 15 minutes est en cours : le voile reviendra à sa fin.
    private var jokerEnCours: Bool {
        guard let j = Partage.defaults.object(forKey: Partage.cleJokerJusqua) as? Date else { return false }
        return j > Date()
    }

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        let nom = activity.rawValue
        let d = Partage.defaults

        // Fin d'un joker : le moment reprend s'il n'est pas terminé.
        if nom == Partage.activiteJoker {
            d.removeObject(forKey: Partage.cleJokerJusqua)
            if d.bool(forKey: Partage.cleVerrouActif) { Bouclier.poser() }
            return
        }

        guard nom.hasPrefix(Partage.prefixeMoment) else { return }
        let id = String(nom.dropFirst(Partage.prefixeMoment.count))
        guard let m = Partage.tousLesMoments().first(where: { $0.id == id }), m.actif, m.dureeTotale > 0 else { return }
        let jour = Calendar.current.component(.weekday, from: Date())
        guard m.jours.contains(jour) else { return }

        // Un moment pas encore fait (par exemple le réveil quand le matin commence) :
        // le voile reste, et le temps déjà passé avec Dieu n'est pas remis à zéro.
        // Un essai oublié ne doit pas remplacer un vrai moment.
        let essai = d.string(forKey: Partage.cleMomentEnCours) == Moment.idEssai
        if d.bool(forKey: Partage.cleVerrouActif), !essai {
            if !jokerEnCours { Bouclier.poser() }
            return
        }

        // Un moment tout juste terminé (par exemple le réveil fait à 6 h) dispense du suivant (le matin à 6 h 30).
        if let fini = d.object(forKey: Partage.cleDernierMomentFini) as? Date,
           Date().timeIntervalSince(fini) < Partage.dispense { return }

        Partage.ouvrirMoment(id)
        Bouclier.poser()
    }

    /// Fin de la fenêtre de 30 minutes : si le moment n'est pas fait, le voile est reposé par sécurité.
    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        guard activity.rawValue.hasPrefix(Partage.prefixeMoment),
              Partage.defaults.bool(forKey: Partage.cleVerrouActif), !jokerEnCours else { return }
        Bouclier.poser()
    }
}
