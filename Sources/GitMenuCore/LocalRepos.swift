import Foundation

/// Eine Arbeitskopie auf diesem Mac.
public struct LocalRepo: Sendable, Hashable {
    public let path: URL
    /// Remote für Fetch, Pull und Push – bevorzugt der, der auf GitHub zeigt.
    public let remoteName: String?
    /// Das GitHub-Repo hinter `remoteName`, falls es eins ist.
    public let remote: GitHubRemote?
}

public enum RepoScanner {
    public static let defaultMaxDepth = 3

    /// Ordner, in denen keine eigenen Repos zu erwarten sind und die nur Zeit kosten.
    private static let skippedFolders: Set<String> = ["node_modules", "DerivedData", "Pods"]

    /// Sucht Arbeitskopien unter `roots` und nimmt `extraPaths` (z. B. anderswo Geclontes) dazu.
    public static func scan(roots: [URL], extraPaths: [URL], maxDepth: Int = defaultMaxDepth, git: Git) async -> [LocalRepo] {
        let found = await Task.detached { findRepositories(in: roots, maxDepth: maxDepth) }.value
        var seen = Set<String>()
        let candidates = (found + extraPaths.filter(isWorkingCopy))
            .map(\.standardizedFileURL)
            .filter { seen.insert($0.path).inserted }

        return await withTaskGroup(of: LocalRepo?.self) { group in
            for path in candidates {
                group.addTask { await inspect(path, git: git) }
            }
            var repos: [LocalRepo] = []
            for await repo in group {
                if let repo { repos.append(repo) }
            }
            return repos
        }
    }

    /// Findet Ordner mit `.git` bis `maxDepth` Ebenen unter den Wurzeln. In gefundene Repos wird nicht weiter abgestiegen.
    public static func findRepositories(in roots: [URL], maxDepth: Int = defaultMaxDepth) -> [URL] {
        let keys: Set<URLResourceKey> = [.isDirectoryKey, .isSymbolicLinkKey, .isPackageKey]
        var result: [URL] = []

        func visit(_ folder: URL, depth: Int) {
            if isWorkingCopy(folder) {
                result.append(folder)
                return
            }
            guard depth < maxDepth, !isBareRepository(folder),
                  let children = try? FileManager.default.contentsOfDirectory(
                      at: folder, includingPropertiesForKeys: Array(keys), options: [.skipsHiddenFiles])
            else { return }

            for child in children {
                guard let values = try? child.resourceValues(forKeys: keys),
                      values.isDirectory == true, values.isSymbolicLink != true, values.isPackage != true,
                      !skippedFolders.contains(child.lastPathComponent)
                else { continue }
                visit(child, depth: depth + 1)
            }
        }

        for root in roots {
            visit(root.standardizedFileURL, depth: 0)
        }
        return result
    }

    /// Liest die Remotes eines Ordners; `nil`, wenn er keine Arbeitskopie ist.
    public static func inspect(_ path: URL, git: Git) async -> LocalRepo? {
        guard isWorkingCopy(path) else { return nil }
        let remotes = await git.remotes(at: path)
        let onGitHub = remotes.compactMap { entry in GitHubRemote(remoteURL: entry.url).map { (entry.name, $0) } }
        let preferred = onGitHub.first { $0.0 == "origin" } ?? onGitHub.first
        let fallbackName = remotes.first { $0.name == "origin" }?.name ?? remotes.first?.name
        return LocalRepo(path: path, remoteName: preferred?.0 ?? fallbackName, remote: preferred?.1)
    }

    static func isWorkingCopy(_ folder: URL) -> Bool {
        // `.git` ist ein Ordner, bei Worktrees und Submodulen eine Datei.
        FileManager.default.fileExists(atPath: folder.appending(path: ".git").path)
    }

    private static func isBareRepository(_ folder: URL) -> Bool {
        ["HEAD", "objects", "refs"].allSatisfy { FileManager.default.fileExists(atPath: folder.appending(path: $0).path) }
    }
}
