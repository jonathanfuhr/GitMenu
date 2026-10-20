import Foundation
import Testing
@testable import GitMenuCore

@Suite("Claude-Sessions")
struct ClaudeSessionsTests {
    @Test("Findet die jüngste nicht archivierte Session je Repo")
    func latestPerRepo() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "ClaudeSessions-\(UUID().uuidString)")
        let org = folder.appending(path: "konto/organisation")
        try FileManager.default.createDirectory(at: org, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        func write(_ id: String, cwd: String, origin: String? = nil, at time: Int, archived: Bool = false) throws {
            let origin = origin.map { #""originCwd": "\#($0)","# } ?? ""
            let json = #"{"sessionId": "\#(id)", "cwd": "\#(cwd)", \#(origin) "title": "Titel \#(id)", "lastActivityAt": \#(time), "isArchived": \#(archived)}"#
            try json.write(to: org.appending(path: "\(id).json"), atomically: true, encoding: .utf8)
        }
        try write("local_alt", cwd: "/Users/x/Claude/app", at: 100)
        try write("local_neu", cwd: "/Users/x/Claude/app/.claude/worktrees/zweig", origin: "/Users/x/Claude/app", at: 300)
        try write("local_archiv", cwd: "/Users/x/Claude/app", at: 900, archived: true)
        try write("local_eltern", cwd: "/Users/x/Claude", at: 500)
        try write("local_aehnlich", cwd: "/Users/x/Claude/app-zwei", at: 800)

        let found = ClaudeSessions.latest(
            for: [URL(fileURLWithPath: "/Users/x/Claude/app"), URL(fileURLWithPath: "/Users/x/Claude/leer")], in: folder)

        #expect(found["/Users/x/Claude/app"]?.sessionId == "local_neu")
        #expect(found["/Users/x/Claude/leer"] == nil)
    }

    @Test("Baut die Links der Claude-App")
    func links() throws {
        let newURL = try #require(ClaudeSessions.newSessionURL(folder: URL(fileURLWithPath: "/Users/x/Mein Repo+1")))
        #expect(newURL.absoluteString == "claude://code/new?folder=/Users/x/Mein%20Repo%2B1")

        let session = ClaudeSession(
            sessionId: "local_123", cwd: nil, originCwd: nil, title: nil, lastActivityAt: nil, isArchived: nil)
        #expect(ClaudeSessions.continueURL(for: session)?.absoluteString == "claude://code/continue?session=local_123")
    }

    @Test("Fehlender Ordner heißt: keine Sessions")
    func missingFolder() {
        let found = ClaudeSessions.latest(
            for: [URL(fileURLWithPath: "/tmp/x")], in: URL(fileURLWithPath: "/gibt/es/nicht"))
        #expect(found.isEmpty)
    }
}
