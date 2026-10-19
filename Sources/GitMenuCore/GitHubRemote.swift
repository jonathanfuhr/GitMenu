import Foundation

/// Ein GitHub-Repo, erkannt an der Remote-Adresse eines lokalen Klons.
public struct GitHubRemote: Sendable, Hashable {
    public let owner: String
    public let name: String

    /// Vergleichsschlüssel „owner/name“ – GitHub unterscheidet hier keine Groß- und Kleinschreibung.
    public var key: String { "\(owner)/\(name)".lowercased() }

    public var webURL: URL? { URL(string: "https://github.com/\(owner)/\(name)") }

    /// Versteht HTTPS-, SSH- und scp-artige Adressen; liefert `nil`, wenn sie nicht zu GitHub führen.
    public init?(remoteURL: String) {
        let url = remoteURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let host: String
        let path: String

        if url.contains("://") {
            guard let components = URLComponents(string: url), let componentHost = components.host else { return nil }
            host = componentHost
            path = components.path
        } else {
            // scp-Form: [user@]host:owner/name.git
            guard let colon = url.firstIndex(of: ":") else { return nil }
            let hostPart = url[..<colon]
            guard !hostPart.contains("/") else { return nil }
            host = String(hostPart.split(separator: "@").last ?? "")
            path = String(url[url.index(after: colon)...])
        }

        guard Self.isGitHub(host.lowercased()) else { return nil }
        let parts = path.split(separator: "/")
        guard parts.count == 2 else { return nil }
        var name = String(parts[1])
        if name.hasSuffix(".git") { name.removeLast(4) }
        guard !parts[0].isEmpty, !name.isEmpty else { return nil }

        owner = String(parts[0])
        self.name = name
    }

    private static func isGitHub(_ host: String) -> Bool {
        if ["github.com", "www.github.com", "ssh.github.com"].contains(host) { return true }
        // Host-Aliase aus ~/.ssh/config wie „github.com-arbeit“ oder „github-privat“.
        return host.hasPrefix("github.com-") || (host.hasPrefix("github") && !host.contains("."))
    }
}
