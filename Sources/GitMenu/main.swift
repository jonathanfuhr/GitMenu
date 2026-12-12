import AppKit
import GitMenuCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var controller: AppController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let controller = AppController(interactive: true)
        controller.start()
        self.controller = controller

        // Zum Ausprobieren: `GitMenu --show-count <Ordner>` öffnet gleich das Fenster mit den Codezeilen.
        let arguments = CommandLine.arguments
        if let flag = arguments.firstIndex(of: "--show-count"), flag + 1 < arguments.count {
            let folder = URL(fileURLWithPath: arguments[flag + 1]).standardizedFileURL
            controller.showCodeCount(folder, name: folder.lastPathComponent)
        }
    }
}

if let flag = CommandLine.arguments.firstIndex(of: "--count") {
    // Zählt die Codezeilen eines Ordners und gibt das Ergebnis als Markdown aus.
    let arguments = CommandLine.arguments
    let folder = URL(fileURLWithPath: flag + 1 < arguments.count ? arguments[flag + 1] : ".").standardizedFileURL
    Task {
        do {
            print(try await CodeCounter.count(in: folder).markdown(), terminator: "")
            exit(0)
        } catch {
            FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8))
            exit(1)
        }
    }
    RunLoop.main.run()
} else if CommandLine.arguments.contains("--update") {
    // Zum Ausprobieren des Updaters ohne Dialoge: installiert das neueste Release über dieses App-Bundle.
    _ = NSApplication.shared
    Task { @MainActor in
        let updater = Updater()
        do {
            guard let current = updater.currentVersion, updater.canInstall else {
                throw UpdateError("Läuft nicht aus einem beschreibbaren GitMenu.app-Bundle.")
            }
            guard let release = try await UpdateChecker().latestRelease(), release.version > current else {
                print("Aktuell: \(current)")
                exit(0)
            }
            try await updater.downloadAndReplace(release)
            print("Aktualisiert: \(current) → \(release.version)")
            exit(0)
        } catch {
            FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8))
            exit(1)
        }
    }
    RunLoop.main.run()
} else if CommandLine.arguments.contains("--dump") {
    // Testlauf ohne Menüleiste: lädt alles und gibt das Menü als Text aus.
    // Mit --gh wird die Anmeldung der GitHub-CLI genutzt, ohne sie zu speichern.
    _ = NSApplication.shared
    let controller = AppController(interactive: false)
    Task { @MainActor in
        await controller.restoreLogin()
        if CommandLine.arguments.contains("--gh") {
            controller.token = await GitHubCLI.token()
        }
        await controller.reloadAll()
        print(controller.menuDump())
        exit(0)
    }
    RunLoop.main.run()
} else {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
