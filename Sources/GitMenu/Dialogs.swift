import AppKit

/// Dialoge und Ordnerauswahl. Eine Menüleisten-App muss sich dafür erst nach vorn holen.
@MainActor
enum Dialogs {
    enum LoginChoice {
        case useCLI, enterToken, cancel
    }

    static func alert(_ message: String, info: String = "") {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = message
        alert.informativeText = info
        show(alert)
    }

    static func askToUseGitHubCLI(login: String) -> LoginChoice {
        let alert = NSAlert()
        alert.messageText = "Mit GitHub verbinden"
        alert.informativeText = "Die GitHub-CLI (gh) ist auf diesem Mac als „\(login)“ angemeldet. Soll GitMenu diese Anmeldung mitbenutzen?"
        alert.addButton(withTitle: "Als \(login) verbinden")
        addCancelButton(to: alert)
        alert.addButton(withTitle: "Anderes Token eingeben …")
        switch show(alert) {
        case .alertFirstButtonReturn: return .useCLI
        case .alertThirdButtonReturn: return .enterToken
        default: return .cancel
        }
    }

    static func askForToken() -> String? {
        let alert = NSAlert()
        alert.messageText = "GitHub-Token eingeben"
        alert.informativeText = "Lege auf GitHub ein Personal Access Token (classic) mit dem Bereich „repo“ an und füge es hier ein. GitMenu speichert es im Schlüsselbund."
        let field = NSSecureTextField(frame: NSRect(x: 0, y: 0, width: 320, height: 24))
        field.placeholderString = "ghp_…"
        alert.accessoryView = field
        alert.addButton(withTitle: "Verbinden")
        addCancelButton(to: alert)
        alert.addButton(withTitle: "Token auf GitHub erstellen …")
        alert.window.initialFirstResponder = field

        switch show(alert) {
        case .alertFirstButtonReturn:
            let token = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            return token.isEmpty ? nil : token
        case .alertThirdButtonReturn:
            NSWorkspace.shared.open(URL(string: "https://github.com/settings/tokens/new?scopes=repo&description=GitMenu")!)
            return nil
        default:
            return nil
        }
    }

    static func chooseFolder(message: String, prompt: String, startingAt directory: URL?) -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = message
        panel.prompt = prompt
        panel.directoryURL = directory
        NSApp.activate()
        return panel.runModal() == .OK ? panel.url : nil
    }

    /// Zeigt einen git-Fehler; `true`, wenn das Repo im Terminal geöffnet werden soll.
    static func gitError(_ title: String, hint: String?, output: String, offerTerminal: Bool) -> Bool {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = title
        alert.informativeText = [hint, output.isEmpty ? nil : output].compactMap { $0 }.joined(separator: "\n\n")
        alert.addButton(withTitle: "OK")
        if offerTerminal { alert.addButton(withTitle: "Im Terminal öffnen") }
        return show(alert) == .alertSecondButtonReturn
    }

    @discardableResult
    private static func show(_ alert: NSAlert) -> NSApplication.ModalResponse {
        NSApp.activate()
        return alert.runModal()
    }

    private static func addCancelButton(to alert: NSAlert) {
        alert.addButton(withTitle: "Abbrechen").keyEquivalent = "\u{1b}"
    }
}
