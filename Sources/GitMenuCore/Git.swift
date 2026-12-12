import Foundation

/// Ein Remote aus der Git-Konfiguration eines Repos.
public struct GitRemoteURL: Sendable, Hashable {
    public let name: String
    public let url: String
}

/// Ruft das System-git auf. Für github.com wird das Token der App als Zugang mitgegeben,
/// damit Push, Pull und Clone ohne Rückfrage mit dem verbundenen Konto laufen.
public struct Git: Sendable {
    public static let executable = URL(fileURLWithPath: "/usr/bin/git")

    public var token: String?

    public init(token: String? = nil) {
        self.token = token
    }

    /// Höchstdauer für lokale Abfragen wie `status` – sie dürfen das Laden nie aufhalten.
    public static let queryTimeout: Duration = .seconds(30)

    public func run(
        _ arguments: [String], in directory: URL? = nil, input: Data? = nil, timeout: Duration? = nil
    ) async throws -> CommandResult {
        try await Shell.run(
            Self.executable, baseArguments + arguments,
            in: directory, environment: environment, input: input, timeout: timeout)
    }

    private var baseArguments: [String] {
        // Übertragungen abbrechen, die 30 Sekunden lang unter 1 KB/s liegen, statt ewig zu hängen.
        var arguments = ["-c", "http.lowSpeedLimit=1000", "-c", "http.lowSpeedTime=30"]
        if token != nil {
            // Der leere Eintrag verwirft für github.com die sonst eingerichteten Helfer (etwa osxkeychain);
            // der eigene Helfer liest das Token aus der Umgebung, damit es in keiner Befehlszeile steht.
            arguments += [
                "-c", "credential.https://github.com.helper=",
                "-c", #"credential.https://github.com.helper=!f() { test "$1" = get && echo username=x-access-token && echo "password=$GITMENU_TOKEN"; }; f"#,
            ]
        }
        return arguments
    }

    private var environment: [String: String] {
        let path = ProcessInfo.processInfo.environment["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin"
        var environment = [
            // Aus der Menüleiste gestartete Apps kennen Homebrew nicht – git-lfs und Hooks brauchen es aber.
            "PATH": "/opt/homebrew/bin:/usr/local/bin:" + path,
            "GIT_TERMINAL_PROMPT": "0", // nie auf eine Eingabe im Terminal warten
            "GIT_EDITOR": "true", // Merge-Nachrichten unverändert übernehmen
        ]
        if let token { environment["GITMENU_TOKEN"] = token }
        return environment
    }
}

// MARK: - Abfragen

extension Git {
    public func status(at path: URL) async -> RepoStatus? {
        // --no-optional-locks: nicht mit gleichzeitig laufenden git-Befehlen um index.lock streiten.
        guard let result = try? await run(["--no-optional-locks", "status", "--porcelain=v2", "--branch"], in: path, timeout: Self.queryTimeout),
              result.succeeded
        else { return nil }
        return RepoStatus(porcelainV2: result.stdout)
    }

    /// Lokale Branches und die, die es nur auf `remote` gibt.
    public func branches(at path: URL, remote: String?) async -> BranchList {
        guard let result = try? await run(["for-each-ref", "--format=%(refname)", "refs/heads", "refs/remotes"], in: path, timeout: Self.queryTimeout),
              result.succeeded
        else { return BranchList() }

        let localPrefix = "refs/heads/"
        let remotePrefix = remote.map { "refs/remotes/\($0)/" }
        var local: [String] = []
        var onRemote: [String] = []
        for line in result.stdout.split(separator: "\n") {
            if line.hasPrefix(localPrefix) {
                local.append(String(line.dropFirst(localPrefix.count)))
            } else if let remotePrefix, line.hasPrefix(remotePrefix) {
                let name = String(line.dropFirst(remotePrefix.count))
                if name != "HEAD" { onRemote.append(name) }
            }
        }
        let localNames = Set(local)
        return BranchList(local: local, remoteOnly: onRemote.filter { !localNames.contains($0) })
    }

    public func remotes(at path: URL) async -> [GitRemoteURL] {
        guard let result = try? await run(["config", "--get-regexp", #"^remote\..*\.url$"#], in: path, timeout: Self.queryTimeout),
              result.succeeded
        else { return [] }

        return result.stdout.split(separator: "\n").compactMap { line in
            let parts = line.split(separator: " ", maxSplits: 1)
            guard parts.count == 2, parts[0].hasPrefix("remote."), parts[0].hasSuffix(".url") else { return nil }
            return GitRemoteURL(name: String(parts[0].dropFirst(7).dropLast(4)), url: String(parts[1]))
        }
    }

    public func details(of repo: LocalRepo) async -> RepoDetails {
        async let currentStatus = status(at: repo.path)
        async let branchList = branches(at: repo.path, remote: repo.remoteName)
        return await RepoDetails(status: currentStatus, branches: branchList)
    }
}

// MARK: - Aktionen

extension Git {
    public func pull(at path: URL) async throws -> CommandResult {
        try await run(["pull"], in: path)
    }

    /// Überträgt den aktuellen Branch. Hat er noch keinen Upstream (oder ist der auf dem Remote
    /// verschwunden), wird er auf `remote` angelegt und als Upstream eingetragen.
    public func push(at path: URL, remote: String) async throws -> CommandResult {
        if let status = await status(at: path), status.branch != nil, !status.hasUpstream {
            return try await run(["push", "--set-upstream", remote, "HEAD"], in: path)
        }
        return try await run(["push"], in: path)
    }

    public func fetch(at path: URL, remote: String) async throws -> CommandResult {
        try await run(["fetch", remote], in: path)
    }

    /// Wechselt den Branch. Gibt es ihn nur auf dem Remote, legt git einen lokalen an, der ihm folgt.
    public func switchBranch(_ branch: String, at path: URL) async throws -> CommandResult {
        try await run(["switch", branch], in: path)
    }

    public func clone(_ url: String, to target: URL) async throws -> CommandResult {
        try await run(["clone", url, target.path])
    }
}
