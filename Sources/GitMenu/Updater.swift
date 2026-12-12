import AppKit
import GitMenuCore
import Security

/// Holt neue Versionen aus den GitHub-Releases und tauscht die laufende App aus.
@MainActor
final class Updater {
    enum State: Equatable {
        case idle
        case checking
        case installing
    }

    /// Nur Apps mit dieser Signatur werden installiert: Bundle-ID und Developer ID von Jonathan Hoelz.
    private static let requirement =
        #"identifier "de.fuhrzwei.GitMenu" and anchor apple generic and certificate leaf[subject.OU] = "ZE4XWHHK24""#

    /// Wie oft im Hintergrund nachgesehen wird.
    static let checkInterval: TimeInterval = 24 * 60 * 60

    private(set) var state = State.idle
    private(set) var available: AppRelease?
    private(set) var lastCheck = Date.distantPast
    /// Wird nach jeder Änderung von `state` oder `available` aufgerufen.
    var onChange: () -> Void = {}

    var currentVersion: AppVersion? {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String).flatMap(AppVersion.init)
    }

    /// Nur eine echte App unter einem beschreibbaren Pfad kann sich selbst ersetzen (nicht `swift run`).
    var canInstall: Bool {
        let bundle = Bundle.main.bundleURL
        return bundle.pathExtension == "app"
            && FileManager.default.isWritableFile(atPath: bundle.deletingLastPathComponent().path)
    }

    /// Sieht nach, ob es ein neueres Release gibt. `interactive`: Ergebnis auch melden, wenn es nichts Neues gibt.
    func check(interactive: Bool) async {
        guard state == .idle, let current = currentVersion else { return }
        state = .checking
        onChange()
        defer {
            state = .idle
            lastCheck = Date()
            onChange()
        }

        do {
            let release = try await UpdateChecker().latestRelease()
            if let release, release.version > current {
                available = release
                if interactive { offer(release, current: current) }
            } else {
                available = nil
                if interactive {
                    Dialogs.alert("GitMenu ist aktuell.", info: "Version \(current) ist die neueste.")
                }
            }
        } catch {
            if interactive {
                Dialogs.alert("Die Suche nach Updates hat nicht geklappt.", info: error.localizedDescription)
            }
        }
    }

    func checkIfDue() async {
        if Date().timeIntervalSince(lastCheck) >= Self.checkInterval { await check(interactive: false) }
    }

    /// Fragt nach und installiert das Update.
    func offer(_ release: AppRelease, current: AppVersion) {
        let alert = NSAlert()
        alert.messageText = "GitMenu \(release.version) ist da."
        let notes = release.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        alert.informativeText = "Installiert ist \(current)."
            + (notes.isEmpty ? "" : "\n\n" + String(notes.prefix(1200)))
        alert.addButton(withTitle: canInstall ? "Installieren und neu starten" : "Release-Seite öffnen")
        alert.addButton(withTitle: "Später")
        NSApp.activate()
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        if canInstall {
            Task { await install(release) }
        } else {
            NSWorkspace.shared.open(release.pageURL)
        }
    }

    func install(_ release: AppRelease) async {
        guard state == .idle else { return }
        state = .installing
        onChange()
        do {
            try await downloadAndReplace(release)
            relaunch()
        } catch {
            state = .idle
            onChange()
            let alert = NSAlert()
            alert.messageText = "Das Update auf \(release.version) hat nicht geklappt."
            alert.informativeText = error.localizedDescription
            alert.addButton(withTitle: "Release-Seite öffnen")
            alert.addButton(withTitle: "OK")
            NSApp.activate()
            if alert.runModal() == .alertFirstButtonReturn { NSWorkspace.shared.open(release.pageURL) }
        }
    }

    // MARK: - Austausch

    func downloadAndReplace(_ release: AppRelease) async throws {
        let fileManager = FileManager.default
        // Arbeitsordner auf demselben Volume wie die App, damit der Austausch in einem Schritt geht.
        let work = try fileManager.url(
            for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: Bundle.main.bundleURL, create: true)
        defer { try? fileManager.removeItem(at: work) }

        let (download, response) = try await GitHubClient.downloadSession.download(from: release.downloadURL)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw UpdateError("Der Download ist fehlgeschlagen.")
        }
        let zip = work.appending(path: "GitMenu.zip")
        try fileManager.moveItem(at: download, to: zip)

        let unpacked = work.appending(path: "unpacked", directoryHint: .isDirectory)
        let unzip = try await Shell.run(
            URL(fileURLWithPath: "/usr/bin/ditto"), ["-x", "-k", zip.path, unpacked.path], timeout: .seconds(120))
        guard unzip.succeeded else { throw UpdateError("Die ZIP ließ sich nicht entpacken.\n\(unzip.output)") }

        let newApp = unpacked.appending(path: "GitMenu.app", directoryHint: .isDirectory)
        guard fileManager.fileExists(atPath: newApp.path) else {
            throw UpdateError("In der ZIP liegt keine GitMenu.app.")
        }
        try Self.verifySignature(of: newApp)

        let newVersion = Bundle(url: newApp)?.infoDictionary?["CFBundleShortVersionString"] as? String
        guard newVersion.flatMap(AppVersion.init) == release.version else {
            throw UpdateError("Die App in der ZIP hat Version \(newVersion ?? "?"), erwartet war \(release.version).")
        }

        // Tauscht die Bundles in einem Schritt; die alte Version landet im Arbeitsordner und wird gelöscht.
        _ = try fileManager.replaceItemAt(Bundle.main.bundleURL, withItemAt: newApp, backupItemName: nil, options: [])
    }

    /// Prüft, dass die heruntergeladene App unverändert und mit der Developer ID signiert ist.
    static func verifySignature(of app: URL) throws {
        var code: SecStaticCode?
        var requirement: SecRequirement?
        guard SecStaticCodeCreateWithPath(app as CFURL, [], &code) == errSecSuccess, let code,
              SecRequirementCreateWithString(Self.requirement as CFString, [], &requirement) == errSecSuccess
        else { throw UpdateError("Die Signatur der neuen Version ließ sich nicht lesen.") }

        let flags = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSStrictValidate | kSecCSCheckNestedCode)
        let status = SecStaticCodeCheckValidity(code, flags, requirement)
        guard status == errSecSuccess else {
            throw UpdateError("Die neue Version ist nicht mit der Developer ID von GitMenu signiert (Fehler \(status)). Sie wird nicht installiert.")
        }
    }

    /// Startet die (neue) App am selben Ort, sobald diese beendet ist.
    private func relaunch() {
        let path = Bundle.main.bundleURL.path
        let pid = ProcessInfo.processInfo.processIdentifier
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", #"while kill -0 "$1" 2>/dev/null; do sleep 0.2; done; open "$2""#, "sh", "\(pid)", path]
        try? process.run()
        NSApp.terminate(nil)
    }
}

struct UpdateError: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}
