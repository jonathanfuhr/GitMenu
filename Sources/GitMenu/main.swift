import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var controller: AppController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let controller = AppController(interactive: true)
        controller.start()
        self.controller = controller
    }
}

if CommandLine.arguments.contains("--dump") {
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
