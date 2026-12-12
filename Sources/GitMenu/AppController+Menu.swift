import AppKit
import GitMenuCore

extension AppController {
    /// Baut das Menü aus dem zwischengespeicherten Stand – läuft direkt vor jedem Öffnen.
    func rebuildMenu() {
        menu.removeAllItems()
        liveTitles.removeAll()
        let catalog = self.catalog

        if token == nil {
            menu.addItem(ClosureMenuItem("Mit GitHub verbinden …", symbol: "person.crop.circle.badge.plus") { self.connect() })
        } else if isLoading && githubRepos.isEmpty {
            menu.addItem(.info("Lade Repos von GitHub …"))
        }
        if let update = updater.available, let current = updater.currentVersion, interactive {
            let item = ClosureMenuItem("Update auf \(update.version) installieren …", symbol: "arrow.down.app") {
                self.updater.offer(update, current: current)
            }
            item.isEnabled = updater.state == .idle
            menu.addItem(item)
            menu.addItem(.separator())
        }
        if let lastError {
            menu.addItem(.info(lastError, symbol: "exclamationmark.triangle"))
        }

        if !catalog.local.isEmpty {
            menu.addSeparatorIfNeeded()
            menu.addItem(.sectionHeader(title: "Auf diesem Mac"))
            for (entry, name) in uniqueNames(for: catalog.local) {
                menu.addItem(localRepoItem(entry, name: name))
            }
        }

        if !catalog.remoteOnly.isEmpty {
            menu.addSeparatorIfNeeded()
            menu.addItem(.sectionHeader(title: "Nur auf GitHub"))
            if catalog.remoteOnly.count > 30 {
                // Bei vielen Repos nach Owner gruppieren, eigene zuerst.
                let byOwner = Dictionary(grouping: catalog.remoteOnly) { $0.owner.login }
                let owners = byOwner.keys.sorted { a, b in
                    let aOwn = a == login, bOwn = b == login
                    return aOwn != bOwn ? aOwn : a.localizedStandardCompare(b) == .orderedAscending
                }
                for owner in owners {
                    let item = NSMenuItem(title: owner, action: nil, keyEquivalent: "")
                    item.image = .symbol(owner == login ? "person" : "person.2")
                    let submenu = NSMenu.plain()
                    for repo in byOwner[owner] ?? [] {
                        submenu.addItem(remoteRepoItem(repo, name: repo.name))
                    }
                    item.submenu = submenu
                    menu.addItem(item)
                }
            } else {
                for repo in catalog.remoteOnly {
                    menu.addItem(remoteRepoItem(repo, name: repo.displayName(ownLogin: login)))
                }
            }
        }

        menu.addSeparatorIfNeeded()
        if catalog.local.contains(where: { $0.local.remoteName != nil }) {
            menu.addItem(ClosureMenuItem("Alle fetchen", symbol: "arrow.down.circle.dotted") { self.fetchAll() })
        }
        let reload = ClosureMenuItem("Aktualisieren", symbol: "arrow.clockwise", key: "r") {
            Task { await self.reloadAll() }
        }
        reload.isEnabled = !isLoading
        menu.addItem(reload)

        menu.addItem(.separator())
        if token != nil {
            menu.addItem(accountItem())
        }
        menu.addItem(scanRootsItem())
        if interactive {
            let autostart = ClosureMenuItem("Beim Anmelden starten") { self.toggleLaunchAtLogin() }
            autostart.state = launchesAtLogin ? .on : .off
            menu.addItem(autostart)
        }
        if interactive {
            let title = switch updater.state {
            case .checking: "Suche nach Updates …"
            case .installing: "Update wird installiert …"
            case .idle: "Nach Updates suchen …"
            }
            let check = ClosureMenuItem(title, symbol: "arrow.triangle.2.circlepath.circle") {
                Task { await self.updater.check(interactive: true) }
            }
            check.isEnabled = updater.state == .idle
            if let version = updater.currentVersion { check.toolTip = "Installiert: GitMenu \(version)" }
            menu.addItem(check)
        }
        menu.addItem(.separator())
        let quitTitle = updater.currentVersion.map { "GitMenu \($0) beenden" } ?? "GitMenu beenden"
        menu.addItem(ClosureMenuItem(quitTitle, key: "q") { NSApp.terminate(nil) })
    }

    // MARK: - Repos

    private func localRepoItem(_ entry: RepoEntry, name: String) -> NSMenuItem {
        let detail = details[entry.id]
        let status = detail?.status
        let remote = entry.local.remoteName
        let idle = running[entry.id] == nil

        let item = NSMenuItem()
        item.attributedTitle = repoTitle(name, marks: localMarks(for: entry.id))
        item.toolTip = entry.local.path.abbreviatedPath
        liveTitles[entry.id] = (item, name)

        let submenu = NSMenu.plain()
        if let url = entry.webURL {
            submenu.addItem(ClosureMenuItem("Im Browser öffnen", symbol: "safari") { NSWorkspace.shared.open(url) })
        }
        submenu.addItem(ClosureMenuItem(entry.local.path.abbreviatedPath, symbol: "folder") {
            NSWorkspace.shared.open(entry.local.path)
        })
        submenu.addItem(branchItem(entry, name: name, detail: detail, enabled: idle))
        submenu.addItem(.separator())

        let pull = ClosureMenuItem(Labels.pull(status), symbol: "arrow.down.circle") {
            self.perform(.pull, on: entry, name: name)
        }
        pull.isEnabled = idle && remote != nil && (status?.hasUpstream ?? true)
        submenu.addItem(pull)

        let push = ClosureMenuItem(Labels.push(status), symbol: "arrow.up.circle") {
            guard let remote else { return }
            self.perform(.push(remote: remote), on: entry, name: name)
        }
        push.isEnabled = idle && remote != nil && (status.map { $0.branch != nil } ?? true)
        submenu.addItem(push)

        let fetch = ClosureMenuItem("Fetch", symbol: "arrow.triangle.2.circlepath") {
            guard let remote else { return }
            self.perform(.fetch(remote: remote), on: entry, name: name)
        }
        fetch.isEnabled = idle && remote != nil
        submenu.addItem(fetch)

        submenu.addItem(.separator())
        for openItem in openInItems(entry) {
            submenu.addItem(openItem)
        }

        submenu.addItem(.separator())
        let lines = ClosureMenuItem("Codezeilen zählen", symbol: "chart.bar.doc.horizontal") {
            self.showCodeCount(entry.local.path, name: name)
        }
        lines.toolTip = "Zählt Code-, Kommentar- und Leerzeilen wie VS Code Counter und zeigt sie in einem Fenster."
        submenu.addItem(lines)

        item.submenu = submenu
        return item
    }

    /// „Im Terminal / In VS Code / In Claude öffnen“ – jeweils nur, wenn die App installiert ist.
    private func openInItems(_ entry: RepoEntry) -> [NSMenuItem] {
        let folder = entry.local.path
        var items: [NSMenuItem] = []

        if ExternalApp.terminal.isInstalled {
            let terminal = ClosureMenuItem("Im Terminal öffnen") { self.openInTerminal(folder) }
            terminal.image = ExternalApp.terminal.icon
            items.append(terminal)
        }
        if ExternalApp.vsCode.isInstalled {
            let vsCode = ClosureMenuItem("In VS Code öffnen") { ExternalApp.vsCode.open(folder) }
            vsCode.image = ExternalApp.vsCode.icon
            items.append(vsCode)
        }
        if ExternalApp.claude.isInstalled {
            let session = claudeSessions[entry.id]
            let claude = ClosureMenuItem("In Claude öffnen") { self.openInClaude(folder, continuing: session) }
            claude.image = ExternalApp.claude.icon
            if #available(macOS 14.4, *) {
                claude.subtitle = session.map { "Weiter: \(Labels.shortened($0.title ?? "letzte Session"))" } ?? "Neue Session"
            }
            claude.toolTip = session == nil
                ? "Startet eine neue Claude-Code-Session in diesem Ordner."
                : "Setzt die letzte Claude-Code-Session fort. Mit ⌥ startet eine neue."
            items.append(claude)

            if session != nil {
                // Bei gedrückter Wahltaste ersetzt dieser Eintrag den vorigen.
                let fresh = ClosureMenuItem("Neue Session in Claude") { self.openInClaude(folder, continuing: nil) }
                fresh.image = ExternalApp.claude.icon
                fresh.isAlternate = true
                fresh.keyEquivalentModifierMask = .option
                claude.keyEquivalentModifierMask = []
                items.append(fresh)
            }
        }
        return items
    }

    private func branchItem(_ entry: RepoEntry, name: String, detail: RepoDetails?, enabled: Bool) -> NSMenuItem {
        guard let detail, let status = detail.status else {
            return .info("Branch: …", symbol: "arrow.triangle.branch")
        }
        let current = status.branch
        let item = NSMenuItem(title: "Branch: \(current ?? "keiner (detached HEAD)")", action: nil, keyEquivalent: "")
        item.image = .symbol("arrow.triangle.branch")

        let submenu = NSMenu.plain()
        for branch in detail.branches.local {
            let branchItem = ClosureMenuItem(branch) {
                if branch != current { self.perform(.switchBranch(branch), on: entry, name: name) }
            }
            branchItem.state = branch == current ? .on : .off
            branchItem.isEnabled = enabled
            submenu.addItem(branchItem)
        }
        if !detail.branches.remoteOnly.isEmpty {
            submenu.addItem(.separator())
            submenu.addItem(.sectionHeader(title: "Nur auf GitHub"))
            for branch in detail.branches.remoteOnly {
                let branchItem = ClosureMenuItem(branch) { self.perform(.switchBranch(branch), on: entry, name: name) }
                branchItem.isEnabled = enabled
                submenu.addItem(branchItem)
            }
        }
        if submenu.items.isEmpty {
            submenu.addItem(.info("Noch keine Branches"))
        }
        item.submenu = submenu
        return item
    }

    private func remoteRepoItem(_ repo: GitHubRepo, name: String) -> NSMenuItem {
        var marks: [String] = []
        if let action = running[repo.key] { marks.append("\(action) läuft …") }
        if repo.archived { marks.append("archiviert") }

        let item = NSMenuItem()
        item.attributedTitle = repoTitle(name, marks: marks)

        let submenu = NSMenu.plain()
        submenu.addItem(ClosureMenuItem("Im Browser öffnen", symbol: "safari") { NSWorkspace.shared.open(repo.htmlURL) })
        let clone = ClosureMenuItem("Clonen …", symbol: "square.and.arrow.down") { self.clone(repo) }
        clone.isEnabled = running[repo.key] == nil
        submenu.addItem(clone)
        submenu.addItem(ClosureMenuItem("Vorhandenen Ordner zuweisen …", symbol: "folder.badge.plus") {
            self.assignFolder(to: repo)
        })
        item.submenu = submenu
        return item
    }

    /// Hängt bei gleich benannten Klonen den Ordnernamen an.
    private func uniqueNames(for entries: [RepoEntry]) -> [(RepoEntry, String)] {
        let names = entries.map { $0.displayName(ownLogin: login) }
        let counts = Dictionary(names.map { ($0, 1) }, uniquingKeysWith: +)
        return zip(entries, names).map { entry, name in
            (entry, counts[name, default: 0] > 1 ? "\(name) (\(entry.local.path.lastPathComponent))" : name)
        }
    }

    /// Kurzstatus hinter dem Repo-Namen: ● geänderte Dateien, ↑ zu pushen, ↓ zu pullen.
    func localMarks(for key: String) -> [String] {
        if let action = running[key] { return ["\(action) läuft …"] }
        guard let status = details[key]?.status else { return [] }
        var marks: [String] = []
        if status.conflicts > 0 {
            marks.append("⚠︎ Konflikt")
        } else if status.changes > 0 {
            marks.append("● \(status.changes)")
        }
        if status.ahead > 0 { marks.append("↑\(status.ahead)") }
        if status.behind > 0 { marks.append("↓\(status.behind)") }
        return marks
    }

    func repoTitle(_ name: String, marks: [String]) -> NSAttributedString {
        let font = NSFont.menuFont(ofSize: 0)
        let title = NSMutableAttributedString(string: name, attributes: [.font: font])
        if !marks.isEmpty {
            title.append(NSAttributedString(
                string: "   " + marks.joined(separator: "  "),
                attributes: [.font: font, .foregroundColor: NSColor.secondaryLabelColor]))
        }
        return title
    }

    // MARK: - Konto und Einstellungen

    private func accountItem() -> NSMenuItem {
        let item = NSMenuItem(title: login.map { "Angemeldet als \($0)" } ?? "Mit GitHub verbunden", action: nil, keyEquivalent: "")
        item.image = .symbol("person.crop.circle")
        let submenu = NSMenu.plain()
        if let login, let url = URL(string: "https://github.com/\(login)") {
            submenu.addItem(ClosureMenuItem("Profil im Browser öffnen", symbol: "safari") { NSWorkspace.shared.open(url) })
        }
        submenu.addItem(.info(settings.authSource == .githubCLI ? "Anmeldung der GitHub-CLI (gh)" : "Anmeldung mit eigenem Token"))
        submenu.addItem(.separator())
        submenu.addItem(ClosureMenuItem("Abmelden", symbol: "rectangle.portrait.and.arrow.right") { self.logout() })
        item.submenu = submenu
        return item
    }

    private func scanRootsItem() -> NSMenuItem {
        let item = NSMenuItem(title: "Suchordner", action: nil, keyEquivalent: "")
        item.image = .symbol("magnifyingglass")
        let submenu = NSMenu.plain()
        for root in settings.scanRoots {
            let rootItem = NSMenuItem(title: root.abbreviatedPath, action: nil, keyEquivalent: "")
            rootItem.image = .symbol("folder")
            let actions = NSMenu.plain()
            actions.addItem(ClosureMenuItem("Im Finder öffnen", symbol: "folder") { NSWorkspace.shared.open(root) })
            actions.addItem(ClosureMenuItem("Entfernen", symbol: "minus.circle") { self.removeScanRoot(root) })
            rootItem.submenu = actions
            submenu.addItem(rootItem)
        }
        if !settings.scanRoots.isEmpty { submenu.addItem(.separator()) }
        submenu.addItem(ClosureMenuItem("Ordner hinzufügen …", symbol: "plus") { self.addScanRoot() })
        submenu.addItem(.info("Sucht \(RepoScanner.defaultMaxDepth) Ebenen tief"))
        item.submenu = submenu
        return item
    }

    // MARK: - Testlauf

    /// Textfassung des Menüs für `GitMenu --dump`.
    func menuDump() -> String {
        rebuildMenu()
        var lines: [String] = []
        func walk(_ menu: NSMenu, depth: Int) {
            for item in menu.items {
                let indent = String(repeating: "    ", count: depth)
                if item.isSeparatorItem {
                    lines.append(indent + "────")
                    continue
                }
                var text = item.attributedTitle?.string ?? item.title
                if item.isSectionHeader { text = "[\(text)]" }
                if item.isAlternate { text = "⌥ " + text }
                if #available(macOS 14.4, *), let subtitle = item.subtitle { text += "  ‹\(subtitle)›" }
                if item.state == .on { text = "✓ " + text }
                if !item.isEnabled, !item.isSectionHeader, item.submenu == nil { text += "   (inaktiv)" }
                lines.append(indent + text)
                if let submenu = item.submenu { walk(submenu, depth: depth + 1) }
            }
        }
        walk(menu, depth: 0)
        return lines.joined(separator: "\n")
    }
}

/// Beschriftungen, die vom Repo-Status abhängen.
enum Labels {
    static func pull(_ status: RepoStatus?) -> String {
        guard let status else { return "Pull" }
        if status.branch == nil { return "Pull – kein Branch ausgecheckt" }
        if status.upstreamGone { return "Pull – Branch auf GitHub gelöscht" }
        if status.upstream == nil { return "Pull – Branch noch nicht auf GitHub" }
        return status.behind > 0 ? "Pull (\(commits(status.behind, new: true)))" : "Pull"
    }

    static func push(_ status: RepoStatus?) -> String {
        guard let status else { return "Push" }
        if status.branch == nil { return "Push – kein Branch ausgecheckt" }
        if status.upstreamGone { return "Push (Branch auf GitHub neu anlegen)" }
        if status.upstream == nil { return "Push (Branch auf GitHub anlegen)" }
        return status.ahead > 0 ? "Push (\(commits(status.ahead)))" : "Push"
    }

    static func shortened(_ text: String, to length: Int = 40) -> String {
        text.count > length ? String(text.prefix(length - 1)) + "…" : text
    }

    static func commits(_ count: Int, new: Bool = false) -> String {
        if new { return count == 1 ? "1 neuer Commit" : "\(count) neue Commits" }
        return count == 1 ? "1 Commit" : "\(count) Commits"
    }
}
