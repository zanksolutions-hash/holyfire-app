import AVFoundation
import SwiftUI

/// Mode Hard de la prière guidée : écoute le volume du micro pour savoir si la personne prie à voix haute.
/// Seul le niveau sonore est mesuré, rien n'est enregistré ni envoyé.
@MainActor
final class EcouteVoix: ObservableObject {
    @Published private(set) var actif = false
    @Published private(set) var refuse = false
    /// Vrai si une voix a été entendue dans la dernière seconde et demie.
    @Published private(set) var voix = false

    private let moteur = AVAudioEngine()
    private var derniereVoix = Date.distantPast
    /// Bruit de fond estimé (dB), suivi lentement.
    private var plancher: Float = -60

    func demarrer() async {
        guard !actif else { return }
        let ok = await AVAudioApplication.requestRecordPermission()
        guard ok else { refuse = true; return }
        refuse = false
        do {
            let s = AVAudioSession.sharedInstance()
            try s.setCategory(.playAndRecord, mode: .measurement, options: [.mixWithOthers, .defaultToSpeaker])
            try s.setActive(true)
            let entree = moteur.inputNode
            let format = entree.outputFormat(forBus: 0)
            entree.removeTap(onBus: 0)
            entree.installTap(onBus: 0, bufferSize: 2048, format: format) { [weak self] buffer, _ in
                guard let canal = buffer.floatChannelData?[0] else { return }
                let n = Int(buffer.frameLength)
                guard n > 0 else { return }
                var somme: Float = 0
                for i in 0..<n { somme += canal[i] * canal[i] }
                let db = 10 * log10(max(somme / Float(n), 1e-10))
                Task { @MainActor in self?.mesure(db) }
            }
            try moteur.start()
            actif = true
            UIApplication.shared.isIdleTimerDisabled = true
        } catch {
            arreter()
        }
    }

    func arreter() {
        if moteur.isRunning { moteur.stop() }
        moteur.inputNode.removeTap(onBus: 0)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        actif = false
        voix = false
        UIApplication.shared.isIdleTimerDisabled = false
    }

    /// À appeler chaque seconde : met à jour `voix`.
    func battement() {
        voix = actif && Date().timeIntervalSince(derniereVoix) < 1.5
    }

    private func mesure(_ db: Float) {
        // Le plancher descend vite vers le silence et remonte lentement.
        plancher = db < plancher ? db : plancher + (db - plancher) * 0.002
        let seuil = max(-48, min(plancher + 14, -28))
        if db > seuil { derniereVoix = Date() }
    }
}
