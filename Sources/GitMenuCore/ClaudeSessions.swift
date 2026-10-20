import Foundation

/// Eine Claude-Code-Session der Claude-App – nur die Felder, die GitMenu braucht.
public struct ClaudeSession: Sendable, Hashable, Decodable {
    /// `local_…`, so wie `claude://code/continue` sie erwartet.
    public let sessionId: String
    public let cwd: String?
    /// Ordner, in dem die Session angelegt wurde (bei Worktree-Sessions das Repo, nicht der Worktree).
    public let originCwd: String?
    public let title: String?
    /// Millisekunden seit 1970.
    public let lastActivityAt: Double?
    public let isArchived: Bool?
}

/// Findet Sessions der Claude-App und baut die Links, mit denen sie sich öffnen lassen.
///
/// Die App legt jede Session unter `claude-code-sessions/<Konto>/<Organisation>/local_….json` ab.
/// Das Format ist nicht dokumentiert: Lässt sich etwas nicht lesen, gilt das Repo als ohne Session,
/// und GitMenu startet eine neue.
public enum ClaudeSessions {
    public static var defaultFolder: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Library/Application Support/Claude/claude-code-sessions", directoryHint: .isDirectory)
    }

    /// Jüngste nicht archivierte Session je Repo, Schlüssel ist der Pfad des Repos.
    public static func latest(for repoPaths: [URL], in folder: URL = defaultFolder) -> [String: ClaudeSession] {
        let sessions = load(from: folder).filter { $0.isArchived != true }
        var result: [String: ClaudeSession] = [:]
        for repo in repoPaths {
            let repoPath = repo.standardizedFileURL.path
            let matching = sessions.filter { session in
                guard let folder = session.originCwd ?? session.cwd else { return false }
                let path = URL(fileURLWithPath: folder).standardizedFileURL.path
                return path == repoPath || path.hasPrefix(repoPath + "/")
            }
            result[repoPath] = matching.max { ($0.lastActivityAt ?? 0) < ($1.lastActivityAt ?? 0) }
        }
        return result
    }

    static func load(from folder: URL) -> [ClaudeSession] {
        guard let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
        else { return [] }
        var sessions: [ClaudeSession] = []
        for case let file as URL in files where file.lastPathComponent.hasPrefix("local_") && file.pathExtension == "json" {
            if let data = try? Data(contentsOf: file), let session = try? JSONDecoder().decode(ClaudeSession.self, from: data) {
                sessions.append(session)
            }
        }
        return sessions
    }

    /// Setzt die Session im Code-Tab der Claude-App fort.
    public static func continueURL(for session: ClaudeSession) -> URL? {
        link(path: "/continue", query: ["session": session.sessionId])
    }

    /// Öffnet im Code-Tab eine neue Session mit diesem Ordner. Kennt die Claude-App ihn noch nicht,
    /// fragt sie, ob sie ihm vertrauen soll.
    public static func newSessionURL(folder: URL) -> URL? {
        link(path: "/new", query: ["folder": folder.standardizedFileURL.path])
    }

    private static func link(path: String, query: [String: String]) -> URL? {
        // Die App liest die Parameter mit URLSearchParams – dort wäre ein unkodiertes „+“ ein Leerzeichen.
        let allowed = CharacterSet.urlQueryAllowed.subtracting(CharacterSet(charactersIn: "+&=#"))
        var components = URLComponents()
        components.scheme = "claude"
        components.host = "code"
        components.path = path
        components.percentEncodedQueryItems = query.map { name, value in
            URLQueryItem(name: name, value: value.addingPercentEncoding(withAllowedCharacters: allowed))
        }
        return components.url
    }
}
