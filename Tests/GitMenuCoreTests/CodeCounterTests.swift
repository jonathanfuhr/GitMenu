import Foundation
import Testing
@testable import GitMenuCore

@Suite("Codezeilen")
struct CodeCounterTests {
    private func counter(_ filename: String) throws -> LineCounter {
        try #require(LanguageTable.standard.counter(forFileNamed: filename))
    }

    @Test("Ordnet Dateien wie VS Code Counter zu")
    func languages() throws {
        #expect(try counter("main.swift").language == "Swift")
        #expect(try counter("Header.h").language == "C++")
        #expect(try counter("Dockerfile").language == "Docker")
        #expect(try counter("README.MD").language == "Markdown")
        #expect(try counter("build.sh").language == "Shell Script")
        #expect(LanguageTable.standard.counter(forFileNamed: "Bild.png") == nil)
        #expect(LanguageTable.pathExtension(of: ".zshrc") == "")
        #expect(LanguageTable.pathExtension(of: "a.tar.gz") == ".gz")
    }

    @Test("Code, Kommentare und Leerzeilen in Swift")
    func swift() throws {
        let text = """
        // Kopf
        import Foundation

        /* Block
           über zwei Zeilen */
        let url = "https://example.com" // Kommentar hinter Code zählt als Code
        let x = 1 /* mitten */
        /* nur */ let y = 2

        """
        // Die leere Zeile nach dem letzten Umbruch zählt mit, wie bei VS Code Counter.
        #expect(try counter("a.swift").count(text) == LineCount(code: 4, comment: 3, blank: 2))
    }

    @Test("Leere Zeilen im Blockkommentar zählen als Kommentar")
    func blankInsideBlock() throws {
        let text = "/*\n\n*/\nint a;"
        #expect(try counter("a.c").count(text) == LineCount(code: 1, comment: 3, blank: 0))
    }

    @Test("Kommentarzeichen in Strings werden übergangen")
    func strings() throws {
        let text = "s = \"/* kein Kommentar\"\nt = 1\n"
        #expect(try counter("a.js").count(text) == LineCount(code: 2, comment: 0, blank: 1))
    }

    @Test("Mehrzeilige Strings zählen als Code")
    func blockStrings() throws {
        let text = "const s = `\n\n// drin\n`;\n"
        #expect(try counter("a.ts").count(text) == LineCount(code: 4, comment: 0, blank: 1))
    }

    @Test("Zeilenenden \\r\\n, \\r und Leerraum am Rand")
    func lineEndings() throws {
        let text = "\u{FEFF}# Titel\r\n   \r\n\u{00A0}Text\rmehr"
        #expect(try counter("a.md").count(text) == LineCount(code: 3, comment: 0, blank: 1))
    }

    @Test("Ordner mit Summen und „(Files)“ wie VS Code Counter")
    func directories() {
        let report = CodeCountReport(folder: URL(fileURLWithPath: "/x/repo"), date: Date(), files: [
            FileCount(path: "README.md", language: "Markdown", lines: LineCount(code: 1)),
            FileCount(path: "Sources/App/main.swift", language: "Swift", lines: LineCount(code: 10, comment: 2)),
            FileCount(path: "Sources/App/View.swift", language: "Swift", lines: LineCount(code: 5, blank: 1)),
            FileCount(path: "Sources/Kit/Kit.swift", language: "Swift", lines: LineCount(code: 3)),
        ])
        #expect(report.total == LineCount(code: 19, comment: 2, blank: 1))
        #expect(report.languages.map(\.name) == ["Swift", "Markdown"])
        #expect(report.directories.map(\.name) == [".", ". (Files)", "Sources", "Sources/App", "Sources/Kit"])
        #expect(report.directories.first { $0.name == "Sources" }?.lines.code == 18)

        let tree = report.tree
        #expect(tree.children?.map(\.name) == ["README.md", "Sources"])
        let app = tree.children?.last?.children?.first
        #expect(app?.path == "Sources/App")
        #expect(app?.files == 2)
        #expect(app?.children?.map(\.name) == ["View.swift", "main.swift"])
    }

    @Test("Zählt, was git kennt, ohne Ignoriertes und ohne node_modules")
    func countsRepository() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "CodeCounter-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        func write(_ path: String, _ text: String) throws {
            let file = folder.appending(path: path)
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try text.write(to: file, atomically: true, encoding: .utf8)
        }
        _ = try await Git().run(["init", "-q"], in: folder)
        try write(".gitignore", "build/\n")
        try write("Sources/main.swift", "// Start\nprint(1)\n")
        try write("build/generated.swift", "let x = 1\n")
        try write("node_modules/pkg/index.js", "module.exports = 1\n")
        try write(".vscode/settings.json", "{}\n")
        try write("Logo.png", "kein Code")

        let report = try await CodeCounter.count(in: folder)
        #expect(report.files.map(\.path) == ["Sources/main.swift"])
        #expect(report.total == LineCount(code: 1, comment: 1, blank: 1))
        // Gezählt wird nur im Speicher: im Repo entsteht nichts Neues.
        let entries = try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
        #expect(entries == [".git", ".gitignore", ".vscode", "Logo.png", "Sources", "build", "node_modules"])
    }

    @Test("Markdown-Tabellen für die Zwischenablage")
    func markdown() {
        let report = CodeCountReport(folder: URL(fileURLWithPath: "/x/repo"), date: Date(), files: [
            FileCount(path: "a|b.swift", language: "Swift", lines: LineCount(code: 1234, comment: 1, blank: 0)),
        ])
        let text = report.markdown(title: "Repo")
        #expect(text.hasPrefix("# Codezeilen: Repo\n"))
        #expect(text.contains("| Swift | 1 | 1.234 | 1 | 0 | 1.235 |"))
        #expect(text.contains("| a\\|b.swift | Swift |"))
    }
}
