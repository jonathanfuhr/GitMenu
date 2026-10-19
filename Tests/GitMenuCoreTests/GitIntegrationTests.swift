import Foundation
import Testing
@testable import GitMenuCore

/// Spielt Push, Fetch, Pull, Branch-Wechsel und Clone gegen ein lokales Bare-Repo durch.
@Suite("git gegen ein lokales Remote", .serialized)
struct GitIntegrationTests {
    let git = Git()

    @Test("Push, Fetch, Pull, Branch-Wechsel")
    func roundTrip() async throws {
        let root = try makeTemporaryFolder()
        defer { try? FileManager.default.removeItem(at: root) }

        let remote = root.appending(path: "remote.git")
        let a = root.appending(path: "a")
        let b = root.appending(path: "b")
        try await expectSuccess(git.run(["init", "--bare", "--initial-branch=main", remote.path]))
        try await expectSuccess(git.run(["init", "--initial-branch=main", a.path]))
        try await expectSuccess(git.run(["remote", "add", "origin", remote.path], in: a))
        try await commit("eins.txt", in: a)

        // Neuer Branch ohne Upstream: push legt ihn an und trägt den Upstream ein.
        #expect(await git.status(at: a)?.hasUpstream == false)
        try await expectSuccess(git.push(at: a, remote: "origin"))
        #expect(await git.status(at: a)?.hasUpstream == true)

        // Zweiter Klon sieht nach Fetch den neuen Commit und holt ihn per Pull.
        try await expectSuccess(git.clone(remote.path, to: b))
        try await commit("zwei.txt", in: a)
        #expect(await git.status(at: a)?.ahead == 1)
        try await expectSuccess(git.push(at: a, remote: "origin"))
        try await expectSuccess(git.fetch(at: b, remote: "origin"))
        #expect(await git.status(at: b)?.behind == 1)
        try await expectSuccess(git.pull(at: b))
        #expect(await git.status(at: b)?.behind == 0)

        // Ein Branch, den es nur auf dem Remote gibt, lässt sich direkt auschecken.
        try await expectSuccess(git.run(["switch", "-c", "feature"], in: a))
        try await commit("drei.txt", in: a)
        try await expectSuccess(git.push(at: a, remote: "origin"))
        try await expectSuccess(git.fetch(at: b, remote: "origin"))
        let branches = await git.branches(at: b, remote: "origin")
        #expect(branches.local == ["main"])
        #expect(branches.remoteOnly == ["feature"])
        try await expectSuccess(git.switchBranch("feature", at: b))
        let status = try #require(await git.status(at: b))
        #expect(status.branch == "feature")
        #expect(status.hasUpstream)
    }

    @Test("Scanner findet Arbeitskopien, aber keine Bare-Repos")
    func scanner() async throws {
        let root = try makeTemporaryFolder()
        defer { try? FileManager.default.removeItem(at: root) }

        try await expectSuccess(git.run(["init", "--bare", root.appending(path: "nackt.git").path]))
        let repo = root.appending(path: "projekte/kunde/app")
        try await expectSuccess(git.run(["init", repo.path]))
        try await expectSuccess(git.run(["remote", "add", "origin", "git@github.com:jonathanfuhr/app.git"], in: repo))
        let tooDeep = root.appending(path: "a/b/c/d")
        try await expectSuccess(git.run(["init", tooDeep.path]))

        let found = await RepoScanner.scan(roots: [root], extraPaths: [], git: git)
        #expect(found.map(\.path.lastPathComponent) == ["app"])
        #expect(found.first?.remote?.key == "jonathanfuhr/app")
        #expect(found.first?.remoteName == "origin")
    }

    @Test("Liefert git für github.com das Token der App")
    func credentialHelper() async throws {
        let withToken = Git(token: "geheim-123")
        let result = try await withToken.run(
            ["credential", "fill"], input: Data("protocol=https\nhost=github.com\n\n".utf8))
        // Bewusst nur Wahrheitswerte prüfen: schlägt der Test fehl, soll keine echte Zugangsdaten-Ausgabe im Log landen.
        let usesAppToken = result.stdout.contains("username=x-access-token") && result.stdout.contains("password=geheim-123")
        #expect(result.succeeded)
        #expect(usesAppToken)
    }

    // MARK: - Hilfen

    private func makeTemporaryFolder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: "GitMenuTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.resolvingSymlinksInPath()
    }

    private func commit(_ file: String, in folder: URL) async throws {
        try "\(file)\n".write(to: folder.appending(path: file), atomically: true, encoding: .utf8)
        try await expectSuccess(git.run(["add", file], in: folder))
        try await expectSuccess(git.run(
            ["-c", "user.name=Test", "-c", "user.email=test@example.com", "-c", "commit.gpgsign=false",
             "commit", "-m", "Neu: \(file)"],
            in: folder))
    }

    private func expectSuccess(_ result: CommandResult, sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(result.succeeded, "\(result.output)", sourceLocation: sourceLocation)
    }
}
