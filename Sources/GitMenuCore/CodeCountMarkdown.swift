import Foundation

extension CodeCountReport {
    /// Das Ergebnis als Markdown, aufgebaut wie `results.md` und `details.md` von VS Code Counter.
    public func markdown(title: String? = nil) -> String {
        let total = self.total
        var lines = [
            "# Codezeilen: \(title ?? folder.lastPathComponent)",
            "",
            "\(folder.path) · gezählt am \(date.formatted(.dateTime.locale(Self.locale).day().month().year().hour().minute()))",
            "",
            "Gesamt: \(Self.number(files.count)) Dateien, \(Self.number(total.code)) Code, "
                + "\(Self.number(total.comment)) Kommentare, \(Self.number(total.blank)) Leerzeilen, "
                + "zusammen \(Self.number(total.total)) Zeilen",
            "",
            "## Sprachen",
            "| Sprache | Dateien | Code | Kommentare | Leerzeilen | Gesamt |",
            "| :--- | ---: | ---: | ---: | ---: | ---: |",
        ]
        lines += languages.map { Self.row([$0.name, Self.number($0.files)] + Self.numbers($0.lines)) }
        lines += [
            "",
            "## Ordner",
            "| Pfad | Dateien | Code | Kommentare | Leerzeilen | Gesamt |",
            "| :--- | ---: | ---: | ---: | ---: | ---: |",
        ]
        lines += directories.map { Self.row([$0.name, Self.number($0.files)] + Self.numbers($0.lines)) }
        lines += [
            "",
            "## Dateien",
            "| Datei | Sprache | Code | Kommentare | Leerzeilen | Gesamt |",
            "| :--- | :--- | ---: | ---: | ---: | ---: |",
        ]
        lines += files.map { Self.row([$0.path, $0.language] + Self.numbers($0.lines)) }
        return lines.joined(separator: "\n") + "\n"
    }

    static let locale = Locale(identifier: "de_DE")

    static func number(_ value: Int) -> String {
        value.formatted(.number.locale(locale))
    }

    private static func numbers(_ lines: LineCount) -> [String] {
        [lines.code, lines.comment, lines.blank, lines.total].map(number)
    }

    private static func row(_ cells: [String]) -> String {
        "| " + cells.map { $0.replacingOccurrences(of: "|", with: "\\|") }.joined(separator: " | ") + " |"
    }
}
