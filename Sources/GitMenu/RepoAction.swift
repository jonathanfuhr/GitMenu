import Foundation
import GitMenuCore

/// Was sich aus dem Menü heraus an einem lokalen Repo auslösen lässt.
enum RepoAction: Sendable {
    case pull
    case push(remote: String)
    case fetch(remote: String)
    case switchBranch(String)

    var label: String {
        switch self {
        case .pull: "Pull"
        case .push: "Push"
        case .fetch: "Fetch"
        case .switchBranch: "Branch-Wechsel"
        }
    }

    func run(with git: Git, at path: URL) async throws -> CommandResult {
        switch self {
        case .pull: return try await git.pull(at: path)
        case let .push(remote): return try await git.push(at: path, remote: remote)
        case let .fetch(remote): return try await git.fetch(at: path, remote: remote)
        case let .switchBranch(branch): return try await git.switchBranch(branch, at: path)
        }
    }

    func successMessage(_ result: CommandResult, status: RepoStatus?) -> String {
        let output = result.output
        switch self {
        case .pull:
            return output.contains("Already up to date") ? "War schon auf dem neuesten Stand." : "Neue Commits übernommen."
        case .push:
            return output.contains("Everything up-to-date") ? "Es gab nichts zu übertragen." : "Auf GitHub übertragen."
        case .fetch:
            let behind = status?.behind ?? 0
            return behind > 0 ? "\(Labels.commits(behind, new: true)) auf GitHub." : "Nichts Neues auf GitHub."
        case let .switchBranch(branch):
            return "Jetzt auf „\(branch)“."
        }
    }
}

enum GitMessages {
    /// Übersetzt häufige git-Fehler in einen Hinweis, was jetzt zu tun ist.
    static func hint(for output: String) -> String? {
        let text = output.lowercased()
        let hints: [(needles: [String], hint: String)] = [
            (["conflict"],
             "Es gibt Merge-Konflikte. Löse sie im Editor oder Terminal und committe danach."),
            (["would be overwritten", "commit your changes or stash them"],
             "Lokale Änderungen stehen im Weg. Committe oder stashe sie zuerst."),
            (["divergent branches", "need to specify how to reconcile"],
             "Hier und auf GitHub gibt es jeweils neue Commits. Führe sie im Terminal zusammen, z. B. mit „git pull --rebase“."),
            (["[rejected]", "fetch first", "non-fast-forward"],
             "Auf GitHub gibt es neuere Commits. Erst Pull, dann Push."),
            (["authentication failed", "could not read username", "permission denied", "returned error: 403"],
             "GitHub verweigert den Zugriff. Prüfe die Anmeldung unter „Angemeldet als …“."),
            (["could not resolve host", "unable to access", "timed out", "operation too slow"],
             "GitHub ist gerade nicht erreichbar. Prüfe die Internetverbindung."),
        ]
        return hints.first { entry in entry.needles.contains { text.contains($0) } }?.hint
    }

    /// Die letzten Zeilen der git-Ausgabe – dort steht meist der eigentliche Fehler.
    static func tail(of output: String, lines: Int = 12) -> String {
        output.split(separator: "\n", omittingEmptySubsequences: false).suffix(lines).joined(separator: "\n")
    }
}
