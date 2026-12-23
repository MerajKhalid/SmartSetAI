import Foundation
import SwiftData

/// Turns a stored item's id into plain text and back, for the widget and the watch. They only
/// hand it back to the app, which is the only one that can look it up.
extension PersistentIdentifier {
    var token: String? {
        let encoder = JSONEncoder()
        // Otherwise the same id could give different text each time, and texts get compared.
        encoder.outputFormatting = .sortedKeys
        return try? encoder.encode(self).base64EncodedString()
    }

    init?(token: String) {
        guard let data = Data(base64Encoded: token),
              let id = try? JSONDecoder().decode(PersistentIdentifier.self, from: data)
        else { return nil }
        self = id
    }
}
