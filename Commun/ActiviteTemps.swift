// Le minuteur de prière dans la Dynamic Island et sur l'écran verrouillé (Live Activity).
import ActivityKit
import Foundation

struct ActiviteTemps: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var debut: Date
        var fin: Date
        var etape: String
        var enPause: Bool
        var resteSecondes: Int
    }

    var titre: String
    var rang: Int
}
