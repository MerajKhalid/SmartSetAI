import Foundation

/// The little that the Home Screen widget needs to know. The app writes it to a file they share,
/// so the widget never opens the workouts themselves.
struct WidgetContent: Codable, Equatable {
    struct Saved: Codable, Equatable, Identifiable {
        let id: String
        let name: String
    }

    static let empty = WidgetContent()
    /// How many workouts fit in the widget.
    static let maxSaved = 4

    /// The workout in progress, if any.
    var activeName: String?
    var activeSince: Date?
    var saved: [Saved] = []

    /// Nil if the shared folder isn't available.
    static var sharedURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: "group.apps.SmartSetAI")?
            .appending(path: "widget.json")
    }

    static func load(from url: URL?) -> WidgetContent? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(WidgetContent.self, from: data)
    }

    func save(to url: URL) throws {
        // Readable while the iPhone is locked, because the widget can be refreshed then.
        try JSONEncoder().encode(self)
            .write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}
