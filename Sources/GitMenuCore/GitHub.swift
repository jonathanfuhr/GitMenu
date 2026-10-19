import Foundation

public struct GitHubUser: Decodable, Sendable, Hashable {
    public let login: String
}

public struct GitHubRepo: Decodable, Sendable, Hashable {
    public let id: Int
    public let name: String
    public let fullName: String
    public let htmlURL: URL
    public let cloneURL: String
    public let sshURL: String
    public let owner: GitHubUser
    public let isPrivate: Bool
    public let archived: Bool
    public let fork: Bool
    public let defaultBranch: String?
    public let pushedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, name, owner, archived, fork
        case fullName = "full_name"
        case htmlURL = "html_url"
        case cloneURL = "clone_url"
        case sshURL = "ssh_url"
        case isPrivate = "private"
        case defaultBranch = "default_branch"
        case pushedAt = "pushed_at"
    }

    /// Vergleichsschlüssel wie bei `GitHubRemote.key`.
    public var key: String { fullName.lowercased() }

    public func isOwned(by login: String?) -> Bool {
        guard let login else { return false }
        return owner.login.caseInsensitiveCompare(login) == .orderedSame
    }

    /// Eigene Repos nur mit Namen, fremde mit „owner/name“.
    public func displayName(ownLogin: String?) -> String {
        isOwned(by: ownLogin) ? name : fullName
    }
}

public enum GitHubError: LocalizedError {
    case unauthorized
    case http(Int, String)
    case invalidResponse

    public var errorDescription: String? {
        switch self {
        case .unauthorized: "GitHub lehnt die Anmeldung ab. Bitte neu verbinden."
        case let .http(code, message): "GitHub meldet Fehler \(code): \(message)"
        case .invalidResponse: "GitHub hat unerwartet geantwortet."
        }
    }
}

public struct GitHubClient: Sendable {
    public let token: String

    public init(token: String) {
        self.token = token
    }

    public func currentUser() async throws -> GitHubUser {
        let (data, _) = try await get(URL(string: "https://api.github.com/user")!)
        return try Self.decoder.decode(GitHubUser.self, from: data)
    }

    /// Alle Repos, auf die das Konto Zugriff hat: eigene, als Mitarbeiter und über Organisationen.
    public func repositories() async throws -> [GitHubRepo] {
        var next = URL(string: "https://api.github.com/user/repos?per_page=100&sort=full_name")
        var repos: [GitHubRepo] = []
        while let url = next {
            let (data, response) = try await get(url)
            repos += try Self.decoder.decode([GitHubRepo].self, from: data)
            next = Self.nextPageURL(fromLinkHeader: response.value(forHTTPHeaderField: "Link"))
        }
        return repos
    }

    private func get(_ url: URL) async throws -> (Data, HTTPURLResponse) {
        var request = URLRequest(url: url)
        // GitHub erlaubt 60 Sekunden Cache – nach „Aktualisieren“ soll aber der echte Stand kommen.
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        request.setValue("GitMenu", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw GitHubError.invalidResponse }
        switch http.statusCode {
        case 200..<300:
            return (data, http)
        case 401:
            throw GitHubError.unauthorized
        default:
            struct Message: Decodable { let message: String }
            let message = (try? JSONDecoder().decode(Message.self, from: data))?.message
                ?? HTTPURLResponse.localizedString(forStatusCode: http.statusCode)
            throw GitHubError.http(http.statusCode, message)
        }
    }

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    /// Liest die nächste Seite aus dem `Link`-Header der GitHub-API.
    static func nextPageURL(fromLinkHeader header: String?) -> URL? {
        guard let header, let match = header.firstMatch(of: /<([^>]+)>\s*;\s*rel="next"/) else { return nil }
        return URL(string: String(match.1))
    }
}
