import Foundation

/// Ein lokaler Klon, verknüpft mit seinem GitHub-Repo, sofern es zum Konto gehört.
public struct RepoEntry: Sendable, Hashable, Identifiable {
    public let local: LocalRepo
    public let github: GitHubRepo?

    public var id: String { local.path.path }

    public var webURL: URL? { github?.htmlURL ?? local.remote?.webURL }

    public func displayName(ownLogin: String?) -> String {
        if let github { return github.displayName(ownLogin: ownLogin) }
        if let remote = local.remote {
            let isOwn = ownLogin.map { remote.owner.caseInsensitiveCompare($0) == .orderedSame } ?? false
            return isOwn ? remote.name : "\(remote.owner)/\(remote.name)"
        }
        return local.path.lastPathComponent
    }
}

/// Führt die Repo-Liste von GitHub und die Klone auf dem Mac zusammen.
public struct RepoCatalog: Sendable {
    /// Alles, was auf diesem Mac liegt – auch Repos, die nicht (oder nicht mehr) zum Konto gehören.
    public let local: [RepoEntry]
    /// Repos des Kontos ohne lokalen Klon.
    public let remoteOnly: [GitHubRepo]

    public init(github: [GitHubRepo], local: [LocalRepo], ownLogin: String?) {
        let byKey = Dictionary(github.map { ($0.key, $0) }, uniquingKeysWith: { first, _ in first })
        let entries = local.map { RepoEntry(local: $0, github: $0.remote.flatMap { byKey[$0.key] }) }
        let cloned = Set(entries.compactMap { $0.github?.key })

        self.local = entries.sorted {
            $0.displayName(ownLogin: ownLogin).localizedStandardCompare($1.displayName(ownLogin: ownLogin)) == .orderedAscending
        }
        remoteOnly = github
            .filter { !cloned.contains($0.key) }
            .sorted {
                $0.displayName(ownLogin: ownLogin).localizedStandardCompare($1.displayName(ownLogin: ownLogin)) == .orderedAscending
            }
    }
}
