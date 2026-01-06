import Foundation

class RecentFoldersManager {
    static let shared = RecentFoldersManager()
    private let maxRecents = 10
    private let key = "recentFolders"

    private init() {}

    var recentFolders: [String] {
        UserDefaults.standard.stringArray(forKey: key) ?? []
    }

    func addRecentFolder(_ path: String) {
        var recents = recentFolders

        // Remove if already exists (we'll add it to the front)
        recents.removeAll { $0 == path }

        // Add to front
        recents.insert(path, at: 0)

        // Limit to maxRecents
        if recents.count > maxRecents {
            recents = Array(recents.prefix(maxRecents))
        }

        UserDefaults.standard.set(recents, forKey: key)
    }

    func clearRecents() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
