import AppKit

/// Apps, in denen sich ein Repo-Ordner öffnen lässt.
@MainActor
struct ExternalApp {
    static let terminal = ExternalApp(bundleID: "com.apple.Terminal")
    static let vsCode = ExternalApp(bundleID: "com.microsoft.VSCode")
    static let claude = ExternalApp(bundleID: "com.anthropic.claudefordesktop")

    private static var icons: [String: NSImage] = [:]

    let bundleID: String

    var url: URL? { NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) }

    var isInstalled: Bool { url != nil }

    /// Programmsymbol in Menügröße.
    var icon: NSImage? {
        if let cached = Self.icons[bundleID] { return cached }
        guard let url else { return nil }
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        icon.size = NSSize(width: 16, height: 16)
        Self.icons[bundleID] = icon
        return icon
    }

    func open(_ folder: URL) {
        guard let url else { return }
        NSWorkspace.shared.open([folder], withApplicationAt: url, configuration: NSWorkspace.OpenConfiguration())
    }
}
