import Foundation

/// Zeilen einer Datei oder Gruppe, aufgeteilt wie bei VS Code Counter.
public struct LineCount: Sendable, Hashable {
    public var code: Int
    public var comment: Int
    public var blank: Int

    public init(code: Int = 0, comment: Int = 0, blank: Int = 0) {
        self.code = code
        self.comment = comment
        self.blank = blank
    }

    public var total: Int { code + comment + blank }

    public static func += (lhs: inout LineCount, rhs: LineCount) {
        lhs.code += rhs.code
        lhs.comment += rhs.comment
        lhs.blank += rhs.blank
    }
}

/// Kommentar- und String-Regeln einer Sprache. Die Tabelle steht in `CodeLanguages.swift`.
public struct CodeLanguage: Sendable {
    public let name: String
    let extensions: [String]
    let filenames: [String]
    let lineComments: [String]
    let blockComments: [(String, String)]
    let blockStrings: [(String, String)]
    let lineStrings: [(String, String)]
    let blockStringAsComment: Bool

    init(
        name: String,
        extensions: [String],
        filenames: [String],
        lineComments: [String],
        blockComments: [(String, String)],
        blockStrings: [(String, String)],
        lineStrings: [(String, String)],
        blockStringAsComment: Bool = false
    ) {
        self.name = name
        self.extensions = extensions
        self.filenames = filenames
        self.lineComments = lineComments
        self.blockComments = blockComments
        self.blockStrings = blockStrings
        self.lineStrings = lineStrings
        self.blockStringAsComment = blockStringAsComment
    }
}

// MARK: - Zeilen zählen

/// Teilt den Text einer Datei in Code-, Kommentar- und Leerzeilen – nach denselben Regeln wie
/// VS Code Counter (`LineCounter.ts`), damit die Zahlen übereinstimmen:
///
/// - Jede Zeile wird an den Rändern von Leerraum befreit. Auch die leere „Zeile“ nach dem
///   letzten Zeilenumbruch zählt mit (`includeIncompleteLine`).
/// - Zeilenkommentare zählen nur, wenn die Zeile mit ihnen beginnt.
/// - Ein Blockkommentar am Zeilenanfang macht die Zeile zum Kommentar, sonst zum Code.
///   Zeilen innerhalb eines Blockkommentars sind Kommentar, auch leere.
/// - Mehrzeilige Strings (`blockStrings`) zählen als Code; Kommentarzeichen in Strings werden übergangen.
public struct LineCounter: Sendable {
    public let language: String
    private let lineComments: [[UInt8]]
    private let blockComments: [Delimiter]
    private let blockStrings: [Delimiter]
    private let lineStrings: [StringDelimiter]
    private let blockStringAsComment: Bool

    private struct Delimiter: Sendable {
        let open: [UInt8]
        let close: [UInt8]
    }

    private struct StringDelimiter: Sendable {
        let open: [UInt8]
        let close: [UInt8]
        /// Zeichen, an denen der String-Inhalt endet: die des Schlusszeichens und der Backslash.
        let stops: [UInt8]
    }

    private enum LineType {
        case code, comment, blank
    }

    public init(_ language: CodeLanguage) {
        self.language = language.name
        let bytes = { (text: String) in Array(text.utf8) }
        let pairs = { (list: [(String, String)]) in
            list.filter { !$0.0.isEmpty }.map { Delimiter(open: bytes($0.0), close: bytes($0.1)) }
        }
        lineComments = language.lineComments.filter { !$0.isEmpty }.map(bytes)
        blockComments = pairs(language.blockComments)
        blockStrings = pairs(language.blockStrings)
        let blockStarts = (language.blockStrings + language.blockComments).map(\.0)
        lineStrings = language.lineStrings
            .filter { string in !string.0.isEmpty && !string.1.isEmpty && !blockStarts.contains { string.0.hasPrefix($0) } }
            .map { StringDelimiter(open: bytes($0.0), close: bytes($0.1), stops: Array(Set(bytes($0.1) + [UInt8(ascii: "\\")]))) }
        blockStringAsComment = language.blockStringAsComment
    }

    public func count(_ data: Data) -> LineCount {
        count([UInt8](data))
    }

    public func count(_ text: String) -> LineCount {
        count(Array(text.utf8))
    }

    private func count(_ bytes: [UInt8]) -> LineCount {
        var result = LineCount()
        var blockCommentEnd: [UInt8]?
        var blockStringEnd: [UInt8]?
        var type = LineType.blank

        forEachLine(in: bytes) { start, end in
            var i = start
            if blockCommentEnd != nil {
                type = .comment
            } else if blockStringEnd == nil {
                type = .blank
            }

            while i < end {
                if let close = blockCommentEnd {
                    guard let found = Self.find(close, in: bytes, from: i, to: end) else { break }
                    blockCommentEnd = nil
                    i = found + close.count
                } else if let close = blockStringEnd {
                    guard let found = Self.find(close, in: bytes, from: i, to: end) else { break }
                    blockStringEnd = nil
                    i = found + close.count
                } else if lineComments.contains(where: { Self.has($0, in: bytes, at: start, to: end) }) {
                    // Wie VS Code Counter: geprüft wird der Zeilenanfang, nicht die aktuelle Stelle.
                    type = .comment
                    break
                } else {
                    guard let match = nextToken(in: bytes, from: i, to: end) else {
                        type = .code
                        break
                    }
                    switch match {
                    case let .blockString(at, delimiter):
                        type = blockStringAsComment && at == start ? .comment : .code
                        blockStringEnd = delimiter.close
                        i = at + delimiter.open.count
                    case let .blockComment(at, delimiter):
                        type = at == start ? .comment : .code
                        blockCommentEnd = delimiter.close
                        i = at + delimiter.open.count
                    case .lineString:
                        type = .code
                        i = end
                    }
                }
            }

            switch type {
            case .code: result.code += 1
            case .comment: result.comment += 1
            case .blank: result.blank += 1
            }
        }
        return result
    }

    private enum Token {
        case blockString(at: Int, Delimiter)
        case blockComment(at: Int, Delimiter)
        case lineString
    }

    /// Erste Stelle ab `from`, an der ein mehrzeiliger String, ein Blockkommentar oder ein
    /// vollständiger einzeiliger String beginnt – in dieser Rangfolge, wie im regulären Ausdruck von VS Code Counter.
    private func nextToken(in bytes: [UInt8], from: Int, to end: Int) -> Token? {
        var position = from
        while position < end {
            for delimiter in blockStrings where Self.has(delimiter.open, in: bytes, at: position, to: end) {
                return .blockString(at: position, delimiter)
            }
            for delimiter in blockComments where Self.has(delimiter.open, in: bytes, at: position, to: end) {
                return .blockComment(at: position, delimiter)
            }
            for delimiter in lineStrings where Self.isString(delimiter, in: bytes, at: position, to: end) {
                return .lineString
            }
            position += 1
        }
        return nil
    }

    /// Entspricht `open(?:\\.|[^close\\])*close` an genau dieser Stelle.
    private static func isString(_ delimiter: StringDelimiter, in bytes: [UInt8], at position: Int, to end: Int) -> Bool {
        guard has(delimiter.open, in: bytes, at: position, to: end) else { return false }
        var i = position + delimiter.open.count
        while i < end {
            let byte = bytes[i]
            if byte == UInt8(ascii: "\\") {
                guard i + 1 < end else { return false }
                i += 2
            } else if delimiter.stops.contains(byte) {
                break
            } else {
                i += 1
            }
        }
        return has(delimiter.close, in: bytes, at: i, to: end)
    }

    private static func has(_ token: [UInt8], in bytes: [UInt8], at position: Int, to end: Int) -> Bool {
        guard position + token.count <= end else { return false }
        for (offset, byte) in token.enumerated() where bytes[position + offset] != byte {
            return false
        }
        return true
    }

    private static func find(_ token: [UInt8], in bytes: [UInt8], from: Int, to end: Int) -> Int? {
        guard !token.isEmpty else { return from }
        var position = from
        while position + token.count <= end {
            if has(token, in: bytes, at: position, to: end) { return position }
            position += 1
        }
        return nil
    }

    /// Ruft `body` für jede Zeile mit den Grenzen ohne Leerraum am Rand auf.
    /// Getrennt wird an `\r\n`, `\r` und `\n`; die Zeile nach dem letzten Umbruch zählt mit.
    private func forEachLine(in bytes: [UInt8], _ body: (Int, Int) -> Void) {
        var lineStart = 0
        var i = 0
        while i < bytes.count {
            let byte = bytes[i]
            if byte == 0x0A || byte == 0x0D {
                body(Whitespace.trimmedStart(bytes, lineStart, i), Whitespace.trimmedEnd(bytes, lineStart, i))
                i += (byte == 0x0D && i + 1 < bytes.count && bytes[i + 1] == 0x0A) ? 2 : 1
                lineStart = i
            } else {
                i += 1
            }
        }
        body(Whitespace.trimmedStart(bytes, lineStart, bytes.count), Whitespace.trimmedEnd(bytes, lineStart, bytes.count))
    }
}

/// Leerraum wie bei `String.prototype.trim()` in JavaScript, auf UTF-8-Bytes.
private enum Whitespace {
    /// Mehrbyte-Leerzeichen: NBSP, Ogham, U+2000–U+200A, U+2028, U+2029, U+202F, U+205F, U+3000, BOM.
    private static let sequences: [[UInt8]] = {
        var list: [[UInt8]] = [[0xC2, 0xA0], [0xE1, 0x9A, 0x80], [0xE2, 0x80, 0xA8], [0xE2, 0x80, 0xA9],
                               [0xE2, 0x80, 0xAF], [0xE2, 0x81, 0x9F], [0xE3, 0x80, 0x80], [0xEF, 0xBB, 0xBF]]
        for last in UInt8(0x80)...0x8A { list.append([0xE2, 0x80, last]) }
        return list
    }()

    private static func isASCIISpace(_ byte: UInt8) -> Bool {
        byte == 0x20 || (0x09...0x0D).contains(byte)
    }

    static func trimmedStart(_ bytes: [UInt8], _ start: Int, _ end: Int) -> Int {
        var i = start
        outer: while i < end {
            if isASCIISpace(bytes[i]) {
                i += 1
                continue
            }
            for sequence in sequences where i + sequence.count <= end && bytes[i..<i + sequence.count].elementsEqual(sequence) {
                i += sequence.count
                continue outer
            }
            break
        }
        return i
    }

    static func trimmedEnd(_ bytes: [UInt8], _ start: Int, _ end: Int) -> Int {
        var i = end
        outer: while i > start {
            if isASCIISpace(bytes[i - 1]) {
                i -= 1
                continue
            }
            for sequence in sequences where i - sequence.count >= start && bytes[i - sequence.count..<i].elementsEqual(sequence) {
                i -= sequence.count
                continue outer
            }
            break
        }
        return max(i, start)
    }
}

// MARK: - Sprache einer Datei

/// Ordnet Dateien ihrer Sprache zu: erst nach Dateiname, dann nach der letzten Endung.
public struct LanguageTable: Sendable {
    public static let standard = LanguageTable(CodeLanguage.all)

    private let counters: [LineCounter]
    private let byFilename: [String: Int]
    private let byExtension: [String: Int]

    public init(_ languages: [CodeLanguage]) {
        counters = languages.map(LineCounter.init)
        var byFilename: [String: Int] = [:]
        var byExtension: [String: Int] = [:]
        // Spätere Sprachen überschreiben frühere, wie in VS Code Counter.
        for (index, language) in languages.enumerated() {
            for ext in language.extensions { byExtension[ext.lowercased()] = index }
            for name in language.filenames { byFilename[name.lowercased()] = index }
        }
        self.byFilename = byFilename
        self.byExtension = byExtension
    }

    public func counter(forFileNamed filename: String) -> LineCounter? {
        let name = filename.lowercased()
        if let index = byFilename[name] ?? byExtension[Self.pathExtension(of: name)] {
            return counters[index]
        }
        return nil
    }

    /// Endung wie `path.extname` in Node: „.zshrc“ hat keine, „a.b.c“ hat „.c“.
    static func pathExtension(of filename: String) -> String {
        guard let dot = filename.lastIndex(of: "."), dot != filename.startIndex, filename != ".." else { return "" }
        return String(filename[dot...])
    }
}

// MARK: - Ordner zählen

/// Eine gezählte Datei, Pfad relativ zum gezählten Ordner.
public struct FileCount: Sendable, Hashable {
    public let path: String
    public let language: String
    public let lines: LineCount
}

/// Eine Zeile der Sprach- oder Ordnertabelle.
public struct CountGroup: Sendable, Hashable {
    public let name: String
    public var files: Int
    public var lines: LineCount
}

/// Ordner oder Datei im Baum des Ergebnisses.
public struct CountNode: Sendable, Hashable {
    public let name: String
    /// Relativer Pfad, „.“ für den gezählten Ordner selbst.
    public let path: String
    /// `nil` bei Ordnern.
    public let language: String?
    public var files: Int
    public var lines: LineCount
    /// `nil` bei Dateien.
    public var children: [CountNode]?
}

public struct CodeCountReport: Sendable {
    public let folder: URL
    public let date: Date
    /// Nach Pfad sortiert.
    public let files: [FileCount]

    public var total: LineCount {
        files.reduce(into: LineCount()) { $0 += $1.lines }
    }

    /// Je Sprache, die mit dem meisten Code zuerst.
    public var languages: [CountGroup] {
        var table: [String: CountGroup] = [:]
        for file in files {
            table[file.language, default: CountGroup(name: file.language, files: 0, lines: LineCount())].add(file)
        }
        return table.values.sorted { $0.lines.code != $1.lines.code ? $0.lines.code > $1.lines.code : $0.name < $1.name }
    }

    /// Wie die Ordnertabelle von VS Code Counter: jeder Ordner mit allem darunter, „.“ für den Ordner selbst.
    /// „Ordner (Files)“ steht für die Dateien direkt darin, sofern es daneben Unterordner mit Code gibt.
    public var directories: [CountGroup] {
        var table: [String: CountGroup] = [:]
        var direct: [String: CountGroup] = [:]
        for file in files {
            var parent = Self.parent(of: file.path)
            direct[parent, default: CountGroup(name: parent + " (Files)", files: 0, lines: LineCount())].add(file)
            while true {
                table[parent, default: CountGroup(name: parent, files: 0, lines: LineCount())].add(file)
                if parent == "." { break }
                parent = Self.parent(of: parent)
            }
        }
        for (key, group) in direct where group.lines.total != table[key]?.lines.total {
            table[group.name] = group
        }
        return table.values.sorted { $0.name.utf16.lexicographicallyPrecedes($1.name.utf16) }
    }

    /// Ordnerbaum mit den Summen je Ordner; die Wurzel ist der gezählte Ordner.
    public var tree: CountNode {
        final class Builder {
            let name: String
            let path: String
            var lines = LineCount()
            var files = 0
            var folders: [String: Builder] = [:]
            var leaves: [CountNode] = []
            init(name: String, path: String) {
                self.name = name
                self.path = path
            }
            func add(_ file: FileCount) {
                files += 1
                lines += file.lines
            }
            func node() -> CountNode {
                let children = (folders.values.map { $0.node() } + leaves)
                    .sorted { $0.name.utf16.lexicographicallyPrecedes($1.name.utf16) }
                return CountNode(name: name, path: path, language: nil, files: files, lines: lines, children: children)
            }
        }
        let root = Builder(name: folder.lastPathComponent, path: ".")
        for file in files {
            let parts = file.path.split(separator: "/").map(String.init)
            var current = root
            current.add(file)
            for part in parts.dropLast() {
                let path = current.path == "." ? part : current.path + "/" + part
                let next = current.folders[part] ?? Builder(name: part, path: path)
                current.folders[part] = next
                current = next
                current.add(file)
            }
            current.leaves.append(CountNode(
                name: parts.last ?? file.path, path: file.path, language: file.language,
                files: 1, lines: file.lines, children: nil))
        }
        return root.node()
    }

    static func parent(of path: String) -> String {
        guard let slash = path.lastIndex(of: "/") else { return "." }
        return String(path[..<slash])
    }
}

private extension CountGroup {
    mutating func add(_ file: FileCount) {
        files += 1
        lines += file.lines
    }
}

public enum CodeCounterError: LocalizedError {
    case listingFailed(String)

    public var errorDescription: String? {
        switch self {
        case let .listingFailed(output):
            "Die Dateien ließen sich nicht auflisten." + (output.isEmpty ? "" : "\n\n" + output)
        }
    }
}

/// Zählt Codezeilen eines Ordners wie VS Code Counter – nur im Speicher, ohne Ergebnisdateien anzulegen.
public enum CodeCounter {
    /// Was VS Code Counter von sich aus auslässt (`VSCodeCounter.exclude`, `files.exclude` und sein Ergebnisordner).
    static let excludedFolders: Set<String> = [".vscode", "node_modules", ".git", ".svn", ".hg", "CVS", ".VSCodeCounter"]
    static let excludedFiles: Set<String> = [".gitignore", ".DS_Store", "Thumbs.db"]

    /// Zählt alle Dateien, die git kennt oder die neu und nicht ignoriert sind (also wie mit `.gitignore`).
    public static func count(in folder: URL, table: LanguageTable = .standard) async throws -> CodeCountReport {
        let listing = try await Git().run(["ls-files", "-z", "--cached", "--others", "--exclude-standard"], in: folder)
        guard listing.succeeded else { throw CodeCounterError.listingFailed(listing.output) }

        var seen = Set<String>()
        let paths = listing.stdout.split(separator: "\0").map(String.init).filter { path in
            !path.hasSuffix("/") && isIncluded(path) && seen.insert(path).inserted
        }
        let files = await count(paths, in: folder, table: table)
        return CodeCountReport(
            folder: folder,
            date: Date(),
            files: files.sorted { $0.path.utf16.lexicographicallyPrecedes($1.path.utf16) })
    }

    static func isIncluded(_ path: String) -> Bool {
        let parts = path.split(separator: "/")
        guard let name = parts.last else { return false }
        return !excludedFiles.contains(String(name)) && !parts.contains { excludedFolders.contains(String($0)) }
    }

    /// Liest die Dateien parallel; was sich nicht lesen lässt (gelöscht, Ordner, Submodul), fällt weg.
    static func count(_ paths: [String], in folder: URL, table: LanguageTable) async -> [FileCount] {
        let jobs = paths.compactMap { path -> (String, LineCounter)? in
            let name = path.split(separator: "/").last.map(String.init) ?? path
            return table.counter(forFileNamed: name).map { (path, $0) }
        }
        let workers = max(1, min(ProcessInfo.processInfo.activeProcessorCount, jobs.count))
        return await withTaskGroup(of: [FileCount].self) { group in
            for worker in 0..<workers {
                group.addTask {
                    var counted: [FileCount] = []
                    for index in stride(from: worker, to: jobs.count, by: workers) {
                        let (path, counter) = jobs[index]
                        guard let data = try? Data(contentsOf: folder.appending(path: path, directoryHint: .notDirectory))
                        else { continue }
                        counted.append(FileCount(path: path, language: counter.language, lines: counter.count(data)))
                    }
                    return counted
                }
            }
            var all: [FileCount] = []
            for await part in group {
                all += part
            }
            return all
        }
    }
}
