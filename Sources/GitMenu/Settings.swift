import Foundation

/// Einstellungen in den UserDefaults der App.
@MainActor
final class Settings {
    static let domain = "de.fuhrzwei.GitMenu"

    // Beim Testlauf ohne App-Bundle (--dump) dieselben Einstellungen lesen wie die App.
    private let defaults = Bundle.main.bundleIdentifier == Settings.domain
        ? UserDefaults.standard
        : UserDefaults(suiteName: Settings.domain) ?? .standard

    /// Ordner, die nach Repos durchsucht werden.
    var scanRoots: [URL] {
        get { defaults.stringArray(forKey: "scanRoots")?.map(Self.folderURL) ?? [Self.defaultRoot] }
        set { defaults.set(newValue.map(\.path), forKey: "scanRoots") }
    }

    /// Einzelne Repos außerhalb der Suchordner (dorthin geclont oder von Hand zugewiesen).
    var extraRepoPaths: [URL] {
        get { (defaults.stringArray(forKey: "extraRepoPaths") ?? []).map(Self.folderURL) }
        set { defaults.set(newValue.map(\.path), forKey: "extraRepoPaths") }
    }

    var authSource: AuthSource? {
        get { defaults.string(forKey: "authSource").flatMap(AuthSource.init(rawValue:)) }
        set { defaults.set(newValue?.rawValue, forKey: "authSource") }
    }

    func addExtraRepoPath(_ folder: URL) {
        let folder = folder.standardizedFileURL
        if !extraRepoPaths.contains(where: { $0.path == folder.path }) {
            extraRepoPaths.append(folder)
        }
    }

    private static let defaultRoot = FileManager.default.homeDirectoryForCurrentUser
        .appending(path: "Claude", directoryHint: .isDirectory)

    private static func folderURL(_ path: String) -> URL {
        URL(fileURLWithPath: path, isDirectory: true)
    }
}
