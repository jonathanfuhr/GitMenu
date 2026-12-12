import AppKit
import GitMenuCore
import ServiceManagement

/// Hält den Zustand der App und führt die Aktionen aus dem Menü aus.
@MainActor
final class AppController: NSObject, NSMenuDelegate {
    /// `false` beim Testlauf mit `--dump`: keine Menüleiste, keine Dialoge, keine Mitteilungen.
    let interactive: Bool
    let settings = Settings()
    let menu = NSMenu()
    let updater = Updater()

    var token: String?
    var login: String?
    var githubRepos: [GitHubRepo] = []
    var localRepos: [LocalRepo] = []
    /// Status und Branches je lokalem Repo, Schlüssel ist `RepoEntry.id`.
    var details: [String: RepoDetails] = [:]
    /// Jüngste Claude-Code-Session je lokalem Repo, Schlüssel ist `RepoEntry.id`.
    var claudeSessions: [String: ClaudeSession] = [:]
    /// Laufende Aktionen („Pull“, „Clone“ …), Schlüssel ist `RepoEntry.id` bzw. `GitHubRepo.key`.
    var running: [String: String] = [:]
    var lastError: String?
    var isLoading = false
    /// Titelzeilen der lokalen Repos im aufgebauten Menü, damit sie sich bei offenem Menü aktualisieren lassen.
    var liveTitles: [String: (item: NSMenuItem, name: String)] = [:]

    private var statusItem: NSStatusItem?
    private var menuIsOpen = false
    private var lastDetailsRefresh = Date.distantPast
    private var refreshLoop: Task<Void, Never>?

    var git: Git { Git(token: token) }
    var catalog: RepoCatalog { RepoCatalog(github: githubRepos, local: localRepos, ownLogin: login) }

    init(interactive: Bool) {
        self.interactive = interactive
        super.init()
        menu.autoenablesItems = false
        menu.delegate = self
        updater.onChange = { [weak self] in self?.updateOpenMenu() }
    }

    func start() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.menu = menu
        statusItem = item
        updateStatusIcon()
        Notifier.shared.requestAuthorization()

        refreshLoop = Task { [weak self] in
            await self?.restoreLogin()
            await self?.reloadAll()
            await self?.updater.checkIfDue()
            var minutes = 0
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                minutes += 1
                // Status jede Minute, Repo-Liste und Ordner alle zehn Minuten.
                if minutes % 10 == 0 {
                    await self?.reloadAll()
                } else {
                    await self?.refreshDetails()
                }
                await self?.updater.checkIfDue()
            }
        }
    }

    // MARK: - Laden

    func restoreLogin() async {
        switch settings.authSource {
        case .githubCLI: token = await GitHubCLI.token()
        case .token: token = Keychain.load()
        case nil: token = nil
        }
        if settings.authSource != nil, token == nil {
            lastError = "Die GitHub-Anmeldung fehlt. Bitte neu verbinden."
        }
    }

    func reloadAll() async {
        guard !isLoading else { return }
        isLoading = true
        updateStatusIcon()

        // gh kann sein Token inzwischen erneuert haben.
        if settings.authSource == .githubCLI, let fresh = await GitHubCLI.token() {
            token = fresh
        }

        let roots = settings.scanRoots
        let extraPaths = settings.extraRepoPaths
        let git = self.git
        async let scanned = RepoScanner.scan(roots: roots, extraPaths: extraPaths, git: git)

        if let token {
            let client = GitHubClient(token: token)
            do {
                async let user = client.currentUser()
                async let repos = client.repositories()
                let (currentUser, allRepos) = try await (user, repos)
                login = currentUser.login
                githubRepos = allRepos
                lastError = nil
            } catch {
                lastError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }

        localRepos = await scanned
        isLoading = false
        await refreshDetails()
        if menuIsOpen { rebuildMenu() }
    }

    func refreshDetails() async {
        let git = self.git
        let repos = localRepos
        let collected = await repos.concurrentMap(limit: RepoScanner.maxConcurrentGitCalls) { repo in
            (repo.path.path, await git.details(of: repo))
        }
        details = Dictionary(collected, uniquingKeysWith: { _, new in new })
        if ExternalApp.claude.isInstalled {
            let paths = repos.map(\.path)
            claudeSessions = await Task.detached { ClaudeSessions.latest(for: paths) }.value
        }
        lastDetailsRefresh = Date()
        updateOpenMenu()
    }

    func rescanLocal() async {
        localRepos = await RepoScanner.scan(roots: settings.scanRoots, extraPaths: settings.extraRepoPaths, git: git)
        await refreshDetails()
    }

    func updateStatusIcon() {
        guard let button = statusItem?.button else { return }
        let busy = isLoading || !running.isEmpty || updater.state == .installing
        let image = NSImage(
            systemSymbolName: busy ? "arrow.triangle.2.circlepath" : "arrow.triangle.branch",
            accessibilityDescription: "GitMenu")
        image?.isTemplate = true
        button.image = image
        button.toolTip = busy ? "GitMenu arbeitet …" : "GitMenu"
    }

    /// Frischt Symbol und Repo-Zeilen auf, ohne das offene Menü neu aufzubauen.
    func updateOpenMenu() {
        updateStatusIcon()
        guard menuIsOpen else { return }
        for (key, live) in liveTitles {
            live.item.attributedTitle = repoTitle(live.name, marks: localMarks(for: key))
        }
    }

    // MARK: - NSMenuDelegate

    func menuNeedsUpdate(_ menu: NSMenu) {
        if menu === self.menu { rebuildMenu() }
    }

    func menuWillOpen(_ menu: NSMenu) {
        guard menu === self.menu else { return }
        menuIsOpen = true
        if !isLoading, Date().timeIntervalSince(lastDetailsRefresh) > 5 {
            Task { await refreshDetails() }
        }
    }

    func menuDidClose(_ menu: NSMenu) {
        if menu === self.menu { menuIsOpen = false }
    }

    // MARK: - Repo-Aktionen

    func perform(_ action: RepoAction, on entry: RepoEntry, name: String) {
        let key = entry.id
        guard running[key] == nil else { return }
        running[key] = action.label
        updateOpenMenu()

        let git = self.git
        Task {
            let result: CommandResult
            do {
                result = try await action.run(with: git, at: entry.local.path)
            } catch {
                result = CommandResult(failure: error)
            }
            let fresh = await git.details(of: entry.local)
            details[key] = fresh
            running[key] = nil
            updateOpenMenu()

            if result.succeeded {
                notify("\(action.label): \(name)", action.successMessage(result, status: fresh.status))
            } else {
                showGitError("\(action.label) für „\(name)“ hat nicht geklappt.", result: result, directory: entry.local.path)
            }
        }
    }

    func fetchAll() {
        let targets = catalog.local.filter { $0.local.remoteName != nil && running[$0.id] == nil }
        guard !targets.isEmpty else { return }
        for target in targets {
            running[target.id] = "Fetch"
        }
        updateOpenMenu()

        let git = self.git
        Task {
            var failures: [String] = []
            // In Vierergruppen, damit nicht Dutzende Verbindungen gleichzeitig aufgehen.
            for start in stride(from: 0, to: targets.count, by: 4) {
                let batch = targets[start..<min(start + 4, targets.count)]
                await withTaskGroup(of: (RepoEntry, CommandResult).self) { group in
                    for entry in batch {
                        group.addTask {
                            do {
                                return (entry, try await git.fetch(at: entry.local.path, remote: entry.local.remoteName ?? "origin"))
                            } catch {
                                return (entry, CommandResult(failure: error))
                            }
                        }
                    }
                    for await (entry, result) in group {
                        running[entry.id] = nil
                        if !result.succeeded {
                            failures.append("\(entry.displayName(ownLogin: login)): \(GitMessages.tail(of: result.output, lines: 2))")
                        }
                    }
                }
                updateOpenMenu()
            }
            await refreshDetails()

            let withNews = targets.filter { (details[$0.id]?.status?.behind ?? 0) > 0 }.count
            notify(
                "Fetch abgeschlossen",
                withNews > 0
                    ? "\(targets.count) Repos abgeglichen, \(withNews) mit neuen Commits auf GitHub."
                    : "\(targets.count) Repos abgeglichen, nichts Neues.")
            if !failures.isEmpty {
                alert("Fetch hat bei \(failures.count) Repo(s) nicht geklappt.", info: failures.joined(separator: "\n\n"))
            }
        }
    }

    func clone(_ repo: GitHubRepo) {
        guard interactive, running[repo.key] == nil,
              let parent = Dialogs.chooseFolder(
                  message: "Wohin soll „\(repo.name)“? Darin wird der Ordner „\(repo.name)“ angelegt.",
                  prompt: "Hier clonen",
                  startingAt: settings.scanRoots.first)
        else { return }

        let target = parent.appending(path: repo.name, directoryHint: .isDirectory)
        guard !FileManager.default.fileExists(atPath: target.path) else {
            alert(
                "„\(target.abbreviatedPath)“ gibt es schon.",
                info: "Wähle einen anderen Ordner. Liegt dort schon ein Klon, nimm „Vorhandenen Ordner zuweisen …“.")
            return
        }

        running[repo.key] = "Clone"
        updateOpenMenu()
        let git = self.git
        Task {
            let result: CommandResult
            do {
                result = try await git.clone(repo.cloneURL, to: target)
            } catch {
                result = CommandResult(failure: error)
            }
            running[repo.key] = nil
            updateOpenMenu()
            guard result.succeeded else {
                showGitError("Clone von „\(repo.name)“ hat nicht geklappt.", result: result, directory: nil)
                return
            }
            remember(target)
            await rescanLocal()
            notify("Geclont: \(repo.name)", target.abbreviatedPath)
        }
    }

    func assignFolder(to repo: GitHubRepo) {
        guard interactive,
              let folder = Dialogs.chooseFolder(
                  message: "Wähle den Ordner, in dem „\(repo.name)“ schon liegt.",
                  prompt: "Zuweisen",
                  startingAt: settings.scanRoots.first)
        else { return }

        let git = self.git
        Task {
            guard let local = await RepoScanner.inspect(folder, git: git), local.remote?.key == repo.key else {
                alert(
                    "Dieser Ordner ist kein Klon von „\(repo.fullName)“.",
                    info: "Gesucht ist ein Git-Repo, dessen Remote auf github.com/\(repo.fullName) zeigt.")
                return
            }
            remember(folder)
            await rescanLocal()
        }
    }

    /// Merkt sich Repos außerhalb der Suchordner, damit sie beim nächsten Scan wieder auftauchen.
    private func remember(_ folder: URL) {
        let parts = folder.standardizedFileURL.pathComponents
        let covered = settings.scanRoots.contains { root in
            let rootParts = root.standardizedFileURL.pathComponents
            return parts.starts(with: rootParts) && parts.count - rootParts.count <= RepoScanner.defaultMaxDepth
        }
        if !covered { settings.addExtraRepoPath(folder) }
    }

    // MARK: - Anmeldung

    func connect() {
        guard interactive else { return }
        Task {
            if let cliToken = await GitHubCLI.token(),
               let user = try? await GitHubClient(token: cliToken).currentUser() {
                switch Dialogs.askToUseGitHubCLI(login: user.login) {
                case .useCLI:
                    signIn(token: cliToken, source: .githubCLI)
                    return
                case .enterToken:
                    break
                case .cancel:
                    return
                }
            }

            guard let entered = Dialogs.askForToken() else { return }
            do {
                _ = try await GitHubClient(token: entered).currentUser()
                try Keychain.save(entered)
                signIn(token: entered, source: .token)
            } catch {
                alert("Mit diesem Token klappt die Anmeldung nicht.", info: error.localizedDescription)
            }
        }
    }

    private func signIn(token: String, source: AuthSource) {
        self.token = token
        settings.authSource = source
        lastError = nil
        Task { await reloadAll() }
    }

    func logout() {
        if settings.authSource == .token { Keychain.delete() }
        settings.authSource = nil
        token = nil
        login = nil
        githubRepos = []
        lastError = nil
    }

    // MARK: - Einstellungen

    func addScanRoot() {
        guard interactive,
              let folder = Dialogs.chooseFolder(
                  message: "In welchem Ordner soll GitMenu nach Repos suchen?",
                  prompt: "Hinzufügen",
                  startingAt: nil)
        else { return }
        if !settings.scanRoots.contains(where: { $0.standardizedFileURL == folder.standardizedFileURL }) {
            settings.scanRoots.append(folder.standardizedFileURL)
        }
        Task { await rescanLocal() }
    }

    func removeScanRoot(_ root: URL) {
        settings.scanRoots.removeAll { $0 == root }
        Task { await rescanLocal() }
    }

    var launchesAtLogin: Bool {
        interactive && SMAppService.mainApp.status == .enabled
    }

    func toggleLaunchAtLogin() {
        do {
            if launchesAtLogin {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            alert("Der Autostart ließ sich nicht ändern.", info: error.localizedDescription)
        }
    }

    // MARK: - Rückmeldungen

    func openInTerminal(_ folder: URL) {
        ExternalApp.terminal.open(folder)
    }

    /// Setzt die letzte Session des Repos in Claude Code fort oder startet eine neue darin.
    func openInClaude(_ folder: URL, continuing session: ClaudeSession?) {
        guard let link = session.flatMap(ClaudeSessions.continueURL(for:)) ?? ClaudeSessions.newSessionURL(folder: folder)
        else { return }
        NSWorkspace.shared.open(link)
    }

    /// Zählt die Codezeilen des Repos und zeigt sie in einem eigenen Fenster.
    func showCodeCount(_ folder: URL, name: String) {
        guard interactive else { return }
        CodeCounterWindows.shared.show(folder, name: name)
    }

    func notify(_ title: String, _ body: String) {
        if interactive {
            Notifier.shared.post(title: title, body: body)
        } else {
            print("\(title) – \(body)")
        }
    }

    func alert(_ message: String, info: String) {
        if interactive {
            Dialogs.alert(message, info: info)
        } else {
            print("\(message)\n\(info)")
        }
    }

    func showGitError(_ title: String, result: CommandResult, directory: URL?) {
        let output = result.output
        guard interactive else {
            print("\(title)\n\(output)")
            return
        }
        let wantsTerminal = Dialogs.gitError(
            title,
            hint: GitMessages.hint(for: output),
            output: GitMessages.tail(of: output),
            offerTerminal: directory != nil)
        if wantsTerminal, let directory { openInTerminal(directory) }
    }
}

extension URL {
    var abbreviatedPath: String { (path as NSString).abbreviatingWithTildeInPath }
}
