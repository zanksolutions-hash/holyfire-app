// Réveillé par iOS à l'heure de chaque moment : pose le voile sur les applis choisies.
// Il ne le lève jamais : c'est l'appli qui le lève quand le temps avec Dieu est fait.
import DeviceActivity
import Foundation

class MoniteurExtension: DeviceActivityMonitor {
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

        Partage.ouvrirMoment(id)
        Bouclier.poser()
    }
}
