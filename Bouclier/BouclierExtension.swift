// L'écran qu'iOS affiche à la place d'une appli en pause pendant un moment.
import ManagedSettings
import ManagedSettingsUI
import UIKit

class BouclierExtension: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration { ecran() }
    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration { ecran() }
    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration { ecran() }
    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration { ecran() }

    private func ecran() -> ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterialDark,
            backgroundColor: UIColor(red: 0.071, green: 0.067, blue: 0.090, alpha: 1),
            icon: UIImage(systemName: "flame.fill")?.withTintColor(UIColor(red: 1, green: 0.353, blue: 0.212, alpha: 1), renderingMode: .alwaysOriginal),
            title: ShieldConfiguration.Label(text: "Ce temps est pour Dieu", color: .white),
            subtitle: ShieldConfiguration.Label(
                text: Partage.resteTexte().map { "Encore \($0). Ouvre Holy Fire pour continuer." }
                    ?? "Ouvre Holy Fire pour prier ou lire. Tes applis se rouvrent ensuite.",
                color: UIColor(white: 1, alpha: 0.72)),
            primaryButtonLabel: ShieldConfiguration.Label(text: "D'accord", color: UIColor(red: 0.11, green: 0.07, blue: 0.03, alpha: 1)),
            primaryButtonBackgroundColor: UIColor(red: 1, green: 0.71, blue: 0.28, alpha: 1),
            secondaryButtonLabel: nil
        )
    }
}
