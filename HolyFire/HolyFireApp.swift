import SwiftUI

@main
struct HolyFireApp: App {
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
