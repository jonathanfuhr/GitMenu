import AppKit
import GitMenuCore
import SwiftUI

/// Fenster mit den Codezeilen eines Repos – eins je Ordner. Gezählt wird bei jedem Öffnen neu,
/// im Repo wird dabei nichts gespeichert.
@MainActor
final class CodeCounterWindows: NSObject, NSWindowDelegate {
    static let shared = CodeCounterWindows()

    private var open: [URL: (window: NSWindow, model: CodeCountModel)] = [:]

    func show(_ folder: URL, name: String) {
        let key = folder.standardizedFileURL
        if let existing = open[key] {
            existing.model.count()
            present(existing.window)
            return
        }

        let model = CodeCountModel(folder: key, name: name)
        let controller = NSHostingController(rootView: CodeCountView(model: model))
        controller.sizingOptions = []
        let window = CodeCounterWindow(contentViewController: controller)
        window.title = "Codezeilen – \(name)"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.setContentSize(NSSize(width: 860, height: 620))
        window.contentMinSize = NSSize(width: 640, height: 420)
        window.isReleasedWhenClosed = false
        window.delegate = self
        if let last = open.values.map(\.window).last {
            window.setFrameTopLeftPoint(last.cascadeTopLeft(from: NSPoint(x: last.frame.minX, y: last.frame.maxY)))
        } else {
            window.center()
        }
        open[key] = (window, model)
        present(window)
        model.count()
    }

    private func present(_ window: NSWindow) {
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        open = open.filter { $0.value.window !== window }
    }
}

/// Schließt mit ⌘W und Esc – eine Menüleisten-App hat kein Fenster-Menü, das das übernähme.
private final class CodeCounterWindow: NSWindow {
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command,
           event.charactersIgnoringModifiers == "w" {
            performClose(nil)
            return true
        }
        return super.performKeyEquivalent(with: event)
    }

    override func cancelOperation(_ sender: Any?) {
        performClose(nil)
    }
}

// MARK: - Modell

@MainActor
@Observable
final class CodeCountModel {
    let folder: URL
    let name: String
    private(set) var report: CodeCountReport?
    private(set) var rows = CountRows()
    private(set) var error: String?
    private(set) var isCounting = false

    init(folder: URL, name: String) {
        self.folder = folder
        self.name = name
    }

    func count() {
        guard !isCounting else { return }
        isCounting = true
        let folder = self.folder
        Task {
            do {
                let report = try await CodeCounter.count(in: folder)
                rows = await Task.detached { CountRows(report) }.value
                self.report = report
                error = nil
            } catch {
                self.error = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
            isCounting = false
        }
    }
}

/// Eine Zeile in den Tabellen: Sprache, Ordner oder Datei.
struct CountRow: Identifiable, Hashable, Sendable {
    enum Kind: Sendable { case language, folder, file }

    let id: String
    let kind: Kind
    /// Sprache, Ordner- oder Dateiname bzw. Pfad in der Dateiliste.
    let name: String
    /// Pfad relativ zum Repo (bei Sprachen leer).
    let path: String
    /// Sprache einer Datei.
    let language: String
    let files: Int
    let code: Int
    let comment: Int
    let blank: Int
    let total: Int
    /// Anteil am Code des ganzen Repos (0…1).
    let share: Double
    var children: [CountRow]?

    init(kind: Kind, name: String, path: String, language: String = "", files: Int, lines: LineCount, share: Double = 0) {
        id = "\(kind):\(kind == .language ? name : path)"
        self.kind = kind
        self.name = name
        self.path = path
        self.language = language
        self.files = files
        code = lines.code
        comment = lines.comment
        blank = lines.blank
        total = lines.total
        self.share = share
    }
}

struct CountRows: Sendable {
    var languages: [CountRow] = []
    var tree: [CountRow] = []
    var files: [CountRow] = []

    init() {}

    init(_ report: CodeCountReport) {
        let allCode = max(1, report.total.code)
        languages = report.languages.map {
            CountRow(kind: .language, name: $0.name, path: "", files: $0.files, lines: $0.lines,
                     share: Double($0.lines.code) / Double(allCode))
        }
        func convert(_ node: CountNode) -> CountRow {
            var row = CountRow(
                kind: node.children == nil ? .file : .folder, name: node.name, path: node.path,
                language: node.language ?? "", files: node.files, lines: node.lines,
                share: Double(node.lines.code) / Double(allCode))
            row.children = node.children?.map(convert)
            return row
        }
        tree = report.tree.children?.map(convert) ?? []
        files = report.files.map {
            CountRow(kind: .file, name: $0.path, path: $0.path, language: $0.language, files: 1, lines: $0.lines,
                     share: Double($0.lines.code) / Double(allCode))
        }
    }
}

// MARK: - Ansicht

struct CodeCountView: View {
    let model: CodeCountModel

    private enum Tab: String, CaseIterable, Identifiable {
        case languages = "Sprachen"
        case folders = "Ordner"
        case files = "Dateien"
        var id: Self { self }
    }

    /// Die zuletzt gewählte Ansicht gilt auch beim nächsten Öffnen.
    @AppStorage("codeCounterTab") private var tab = Tab.languages
    @State private var languageOrder = [KeyPathComparator(\CountRow.code, order: .reverse)]
    @State private var folderOrder = [KeyPathComparator(\CountRow.code, order: .reverse)]
    @State private var fileOrder = [KeyPathComparator(\CountRow.code, order: .reverse)]
    @State private var selection = Set<CountRow.ID>()
    @State private var copied = false

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            content
        }
        .frame(minWidth: 640, minHeight: 420)
    }

    // MARK: Kopf

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.name)
                        .font(.title2.weight(.semibold))
                    Text(model.folder.abbreviatedPath)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Spacer(minLength: 12)
                if model.isCounting {
                    ProgressView().controlSize(.small)
                }
                Button(action: copyMarkdown) {
                    Label(copied ? "Kopiert" : "Als Markdown kopieren", systemImage: copied ? "checkmark" : "doc.on.doc")
                }
                .disabled(model.report == nil)
                .help("Legt das Ergebnis als Markdown-Tabellen in die Zwischenablage.")
                Button(action: model.count) {
                    Label("Neu zählen", systemImage: "arrow.clockwise")
                }
                .keyboardShortcut("r")
                .disabled(model.isCounting)
            }

            if let report = model.report {
                summary(report)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 14)
    }

    private func summary(_ report: CodeCountReport) -> some View {
        let total = report.total
        return HStack(spacing: 10) {
            StatTile(value: total.code, label: "Code", emphasized: true)
            StatTile(value: total.comment, label: "Kommentare")
            StatTile(value: total.blank, label: "Leerzeilen")
            StatTile(value: total.total, label: "Zeilen gesamt")
            StatTile(value: report.files.count, label: report.files.count == 1 ? "Datei" : "Dateien")
        }
    }

    // MARK: Inhalt

    @ViewBuilder
    private var content: some View {
        if let error = model.error, model.report == nil {
            ContentUnavailableView {
                Label("Zählen hat nicht geklappt", systemImage: "exclamationmark.triangle")
            } description: {
                Text(error)
            } actions: {
                Button("Noch einmal", action: model.count)
            }
        } else if let report = model.report {
            if report.files.isEmpty {
                ContentUnavailableView(
                    "Kein Code gefunden",
                    systemImage: "doc.text.magnifyingglass",
                    description: Text("In diesem Repo liegt keine Datei in einer bekannten Sprache."))
            } else {
                VStack(spacing: 0) {
                    Picker("Ansicht", selection: $tab) {
                        ForEach(Tab.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .fixedSize()
                    .padding(.vertical, 10)

                    table
                    Divider()
                    footer(report)
                }
            }
        } else {
            ProgressView("Zähle Codezeilen …")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private var table: some View {
        switch tab {
        case .languages:
            Table(model.rows.languages.sorted(using: languageOrder), sortOrder: $languageOrder) {
                TableColumn("Sprache", value: \.name)
                    .width(min: 120, ideal: 180)
                fileCountColumn
                lineColumns
                TableColumn("Anteil", value: \.share) { row in
                    ShareBar(share: row.share)
                }
                .width(min: 90, ideal: 120)
            }
        case .folders:
            Table(sortedTree(model.rows.tree, by: folderOrder), children: \.children,
                  selection: $selection, sortOrder: $folderOrder) {
                TableColumn("Ordner und Dateien", value: \.name) { row in
                    Label {
                        Text(row.name)
                    } icon: {
                        Image(systemName: row.kind == .folder ? "folder" : "doc.text")
                            .foregroundStyle(row.kind == .folder ? Color.accentColor : .secondary)
                    }
                    .help(row.path)
                }
                .width(min: 160, ideal: 230)
                TableColumn("Sprache", value: \.language)
                    .width(min: 60, ideal: 90)
                fileCountColumn
                lineColumns
            }
            .contextMenu(forSelectionType: CountRow.ID.self, menu: rowMenu, primaryAction: openRows)
        case .files:
            Table(model.rows.files.sorted(using: fileOrder), selection: $selection, sortOrder: $fileOrder) {
                TableColumn("Datei", value: \.name) { row in
                    Text(row.name)
                        .lineLimit(1)
                        .truncationMode(.head)
                        .help(row.path)
                }
                .width(min: 200, ideal: 330)
                TableColumn("Sprache", value: \.language)
                    .width(min: 60, ideal: 90)
                lineColumns
            }
            .contextMenu(forSelectionType: CountRow.ID.self, menu: rowMenu, primaryAction: openRows)
        }
    }

    // `if` geht im TableColumnBuilder erst ab macOS 14.4, daher zwei Bausteine.
    private var fileCountColumn: some TableColumnContent<CountRow, KeyPathComparator<CountRow>> {
        TableColumn("Dateien", value: \.files) { NumberCell(value: $0.files) }
            .width(min: 45, ideal: 55)
    }

    @TableColumnBuilder<CountRow, KeyPathComparator<CountRow>>
    private var lineColumns: some TableColumnContent<CountRow, KeyPathComparator<CountRow>> {
        TableColumn("Code", value: \.code) { NumberCell(value: $0.code, emphasized: true) }
            .width(min: 55, ideal: 70)
        TableColumn("Kommentare", value: \.comment) { NumberCell(value: $0.comment) }
            .width(min: 70, ideal: 80)
        TableColumn("Leerzeilen", value: \.blank) { NumberCell(value: $0.blank) }
            .width(min: 65, ideal: 75)
        TableColumn("Gesamt", value: \.total) { NumberCell(value: $0.total) }
            .width(min: 55, ideal: 65)
    }

    private func footer(_ report: CodeCountReport) -> some View {
        HStack(spacing: 4) {
            Text("Gezählt um \(report.date.formatted(date: .omitted, time: .shortened)) Uhr")
            Text("·")
            Text("Regeln wie VS Code Counter, ohne Ignoriertes aus .gitignore")
            Spacer()
            Text("Nichts wird im Repo gespeichert")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .lineLimit(1)
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
    }

    // MARK: Aktionen

    private func sortedTree(_ rows: [CountRow], by order: [KeyPathComparator<CountRow>]) -> [CountRow] {
        rows.sorted(using: order).map { row in
            var row = row
            row.children = row.children.map { sortedTree($0, by: order) }
            return row
        }
    }

    private func urls(for ids: Set<CountRow.ID>) -> [URL] {
        ids.compactMap { id -> URL? in
            let parts = id.split(separator: ":", maxSplits: 1)
            guard parts.count == 2, parts[0] != "language" else { return nil }
            return model.folder.appending(path: String(parts[1]), directoryHint: parts[0] == "folder" ? .isDirectory : .notDirectory)
        }
    }

    @ViewBuilder
    private func rowMenu(_ ids: Set<CountRow.ID>) -> some View {
        let targets = urls(for: ids)
        if !targets.isEmpty {
            Button("Im Finder zeigen") { NSWorkspace.shared.activateFileViewerSelecting(targets) }
            if ExternalApp.vsCode.isInstalled {
                Button("In VS Code öffnen") { targets.forEach(ExternalApp.vsCode.open) }
            }
            Divider()
            Button(targets.count == 1 ? "Pfad kopieren" : "Pfade kopieren") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(targets.map(\.path).joined(separator: "\n"), forType: .string)
            }
        }
    }

    /// Doppelklick auf eine Datei öffnet sie in VS Code, sonst im zugehörigen Programm.
    private func openRows(_ ids: Set<CountRow.ID>) {
        for url in urls(for: ids.filter { $0.hasPrefix("file:") }) {
            if ExternalApp.vsCode.isInstalled {
                ExternalApp.vsCode.open(url)
            } else {
                NSWorkspace.shared.open(url)
            }
        }
    }

    private func copyMarkdown() {
        guard let report = model.report else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(report.markdown(title: model.name), forType: .string)
        copied = true
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            copied = false
        }
    }
}

// MARK: - Bausteine

private struct StatTile: View {
    let value: Int
    let label: String
    var emphasized = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value, format: .number)
                .font(.title2.weight(emphasized ? .bold : .medium))
                .monospacedDigit()
                .foregroundStyle(emphasized ? Color.accentColor : .primary)
                .contentTransition(.numericText())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct NumberCell: View {
    let value: Int
    var emphasized = false

    var body: some View {
        Text(value, format: .number)
            .monospacedDigit()
            .fontWeight(emphasized ? .semibold : .regular)
            .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

private struct ShareBar: View {
    let share: Double

    var body: some View {
        HStack(spacing: 6) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(.quaternary)
                    Capsule().fill(Color.accentColor)
                        .frame(width: max(2, proxy.size.width * share))
                }
            }
            .frame(height: 5)
            Text(share, format: .percent.precision(.fractionLength(share < 0.1 && share > 0 ? 1 : 0)))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 44, alignment: .trailing)
        }
    }
}
