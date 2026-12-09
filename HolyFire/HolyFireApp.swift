import SwiftUI

@main
struct HolyFireApp: App {
    @UIApplicationDelegateAdaptor(Delegue.self) private var delegue
    @StateObject private var etat = Etat()
    @StateObject private var verrou = Verrou()

    var body: some Scene {
        WindowGroup {
            RacineVue()
                .environmentObject(etat)
                .environmentObject(verrou)
        }
    }
}
