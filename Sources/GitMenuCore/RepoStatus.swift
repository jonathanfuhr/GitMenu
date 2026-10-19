import Foundation

/// Zustand einer Arbeitskopie laut `git status --porcelain=v2 --branch`.
public struct RepoStatus: Sendable, Hashable {
    /// Ausgecheckter Branch, `nil` bei „detached HEAD“.
    public var branch: String?
    public var upstream: String?
    public var ahead = 0
    public var behind = 0
    /// Ein Upstream ist eingetragen, den Branch gibt es auf dem Remote aber nicht mehr.
    public var upstreamGone = false
    /// Geänderte, neue und konfliktbehaftete Dateien.
    public var changes = 0
    public var conflicts = 0

    public var hasUpstream: Bool { upstream != nil && !upstreamGone }

    public init(porcelainV2 output: String) {
        var sawAheadBehind = false
        for line in output.split(separator: "\n") {
            if let value = line.value(after: "# branch.head ") {
                branch = value == "(detached)" ? nil : value
            } else if let value = line.value(after: "# branch.upstream ") {
                upstream = value
            } else if let value = line.value(after: "# branch.ab ") {
                sawAheadBehind = true
                for part in value.split(separator: " ") {
                    if part.hasPrefix("+") { ahead = Int(part.dropFirst()) ?? 0 }
                    if part.hasPrefix("-") { behind = Int(part.dropFirst()) ?? 0 }
                }
            } else if line.hasPrefix("u ") {
                conflicts += 1
                changes += 1
            } else if line.hasPrefix("1 ") || line.hasPrefix("2 ") || line.hasPrefix("? ") {
                changes += 1
            }
        }
        // git lässt die Zeile „branch.ab“ weg, wenn der Upstream-Branch fehlt.
        upstreamGone = upstream != nil && !sawAheadBehind
    }
}

private extension Substring {
    func value(after prefix: String) -> String? {
        hasPrefix(prefix) ? String(dropFirst(prefix.count)) : nil
    }
}

public struct BranchList: Sendable, Hashable {
    public var local: [String]
    /// Branches, die es nur auf dem Remote gibt.
    public var remoteOnly: [String]

    public init(local: [String] = [], remoteOnly: [String] = []) {
        self.local = local
        self.remoteOnly = remoteOnly
    }
}

public struct RepoDetails: Sendable, Hashable {
    public var status: RepoStatus?
    public var branches: BranchList

    public init(status: RepoStatus?, branches: BranchList) {
        self.status = status
        self.branches = branches
    }
}
