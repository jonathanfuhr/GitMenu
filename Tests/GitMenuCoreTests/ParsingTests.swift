import Foundation
import Testing
@testable import GitMenuCore

@Suite("Remote-Adressen")
struct GitHubRemoteTests {
    @Test("Erkennt GitHub-Adressen", arguments: [
        "https://github.com/jonathanfuhr/thd-crm",
        "https://github.com/jonathanfuhr/thd-crm.git",
        "https://github.com/jonathanfuhr/thd-crm/",
        "https://user@github.com/jonathanfuhr/thd-crm.git",
        "git@github.com:jonathanfuhr/thd-crm.git",
        "ssh://git@github.com/jonathanfuhr/thd-crm.git",
        "ssh://git@ssh.github.com:443/jonathanfuhr/thd-crm.git",
        "git@github.com-arbeit:jonathanfuhr/thd-crm.git",
    ])
    func recognizesGitHub(_ url: String) throws {
        let remote = try #require(GitHubRemote(remoteURL: url))
        #expect(remote.owner == "jonathanfuhr")
        #expect(remote.name == "thd-crm")
        #expect(remote.key == "jonathanfuhr/thd-crm")
    }

    @Test("Ignoriert andere Adressen", arguments: [
        "https://gitlab.com/a/b.git",
        "git@bitbucket.org:a/b.git",
        "/Users/x/repo.git",
        "../repo",
        "https://github.com/nur-owner",
    ])
    func ignoresOthers(_ url: String) {
        #expect(GitHubRemote(remoteURL: url) == nil)
    }
}

@Suite("git status")
struct RepoStatusTests {
    @Test("Branch, Abstand und Änderungen")
    func regular() {
        let status = RepoStatus(porcelainV2: """
            # branch.oid 0123456789abcdef
            # branch.head main
            # branch.upstream origin/main
            # branch.ab +2 -1
            1 .M N... 100644 100644 100644 abc abc datei.txt
            ? neu.txt
            """)
        #expect(status.branch == "main")
        #expect(status.upstream == "origin/main")
        #expect(status.ahead == 2)
        #expect(status.behind == 1)
        #expect(status.changes == 2)
        #expect(status.hasUpstream)
    }

    @Test("Branch ohne Upstream")
    func noUpstream() {
        let status = RepoStatus(porcelainV2: "# branch.oid abc\n# branch.head feature/neu\n")
        #expect(status.branch == "feature/neu")
        #expect(status.upstream == nil)
        #expect(!status.upstreamGone)
        #expect(!status.hasUpstream)
    }

    @Test("Upstream auf GitHub gelöscht")
    func upstreamGone() {
        let status = RepoStatus(porcelainV2: "# branch.head claude/x\n# branch.upstream origin/claude/x\n")
        #expect(status.upstreamGone)
        #expect(!status.hasUpstream)
    }

    @Test("Detached HEAD und Konflikt")
    func detachedWithConflict() {
        let status = RepoStatus(porcelainV2: "# branch.head (detached)\nu UU N... 1 1 1 1 a b c konflikt.txt\n")
        #expect(status.branch == nil)
        #expect(status.conflicts == 1)
        #expect(status.changes == 1)
    }
}

@Suite("GitHub-API")
struct GitHubAPITests {
    @Test("Findet die nächste Seite im Link-Header")
    func nextPage() {
        let header = #"<https://api.github.com/user/repos?per_page=100&page=2>; rel="next", <https://api.github.com/user/repos?per_page=100&page=3>; rel="last""#
        #expect(GitHubClient.nextPageURL(fromLinkHeader: header)?.absoluteString
            == "https://api.github.com/user/repos?per_page=100&page=2")
    }

    @Test("Letzte Seite hat kein next")
    func lastPage() {
        let header = #"<https://api.github.com/user/repos?page=1>; rel="prev", <https://api.github.com/user/repos?page=1>; rel="first""#
        #expect(GitHubClient.nextPageURL(fromLinkHeader: header) == nil)
        #expect(GitHubClient.nextPageURL(fromLinkHeader: nil) == nil)
    }

    @Test("Ordnet lokale Klone den GitHub-Repos zu")
    func catalog() throws {
        let repos = try GitHubClient.decoder.decode([GitHubRepo].self, from: Data(Self.reposJSON.utf8))
        let local = [
            LocalRepo(
                path: URL(fileURLWithPath: "/x/thd-crm"), remoteName: "origin",
                remote: GitHubRemote(remoteURL: "https://github.com/jonathanfuhr/thd-crm")),
            // Ordnername weicht ab, Groß-/Kleinschreibung der Adresse auch.
            LocalRepo(
                path: URL(fileURLWithPath: "/x/BackupJob"), remoteName: "origin",
                remote: GitHubRemote(remoteURL: "https://github.com/JonathanFuhr/THD-Projektuebersicht.git")),
            LocalRepo(path: URL(fileURLWithPath: "/x/ohne-remote"), remoteName: nil, remote: nil),
        ]

        let catalog = RepoCatalog(github: repos, local: local, ownLogin: "jonathanfuhr")

        #expect(catalog.local.map { $0.displayName(ownLogin: "jonathanfuhr") }
            == ["ohne-remote", "thd-crm", "THD-Projektuebersicht"])
        #expect(catalog.local.first { $0.local.path.lastPathComponent == "BackupJob" }?.github?.id == 2)
        #expect(catalog.remoteOnly.map { $0.displayName(ownLogin: "jonathanfuhr") } == ["firma/anderes"])
        #expect(repos[2].pushedAt == nil)
    }

    static let reposJSON = """
        [
          {"id": 1, "name": "thd-crm", "full_name": "jonathanfuhr/thd-crm",
           "html_url": "https://github.com/jonathanfuhr/thd-crm",
           "clone_url": "https://github.com/jonathanfuhr/thd-crm.git", "ssh_url": "git@github.com:jonathanfuhr/thd-crm.git",
           "owner": {"login": "jonathanfuhr"}, "private": true, "archived": false, "fork": false,
           "default_branch": "main", "pushed_at": "2026-10-01T10:00:00Z"},
          {"id": 2, "name": "THD-Projektuebersicht", "full_name": "jonathanfuhr/THD-Projektuebersicht",
           "html_url": "https://github.com/jonathanfuhr/THD-Projektuebersicht",
           "clone_url": "https://github.com/jonathanfuhr/THD-Projektuebersicht.git",
           "ssh_url": "git@github.com:jonathanfuhr/THD-Projektuebersicht.git",
           "owner": {"login": "jonathanfuhr"}, "private": true, "archived": false, "fork": false,
           "default_branch": "main", "pushed_at": "2026-10-02T10:00:00Z"},
          {"id": 3, "name": "anderes", "full_name": "firma/anderes",
           "html_url": "https://github.com/firma/anderes",
           "clone_url": "https://github.com/firma/anderes.git", "ssh_url": "git@github.com:firma/anderes.git",
           "owner": {"login": "firma"}, "private": false, "archived": true, "fork": false,
           "default_branch": "main", "pushed_at": null}
        ]
        """
}

@Suite("Updates")
struct UpdateTests {
    @Test("Vergleicht Versionen")
    func comparesVersions() throws {
        let v = { (text: String) in try #require(AppVersion(text)) }
        #expect(try v("0.4.0") > v("0.3.1"))
        #expect(try v("v0.10.0") > v("0.9.9"))
        #expect(try v("1.0") == v("1.0.0"))
        #expect(try !(v("0.3.1") > v("0.3.1")))
        #expect(AppVersion("0.4.0-beta") == nil)
        #expect(AppVersion("") == nil)
    }

    @Test("Liest Release mit ZIP")
    func readsRelease() throws {
        let json = """
        {"tag_name": "v0.4.0", "body": "Neu", "html_url": "https://github.com/jonathanfuhr/GitMenu/releases/tag/v0.4.0",
         "draft": false, "prerelease": false,
         "assets": [{"name": "Quelltext.tar.gz", "browser_download_url": "https://example.com/a"},
                    {"name": "GitMenu-0.4.0.zip", "browser_download_url": "https://example.com/GitMenu-0.4.0.zip"}]}
        """
        let release = try #require(try UpdateChecker.release(fromJSON: Data(json.utf8)))
        #expect(release.version.description == "0.4.0")
        #expect(release.downloadURL.lastPathComponent == "GitMenu-0.4.0.zip")
    }

    @Test("Ignoriert Vorabversionen und Releases ohne ZIP")
    func ignoresUnusable() throws {
        let pre = #"{"tag_name": "v0.5.0", "html_url": "https://x.y", "draft": false, "prerelease": true, "assets": [{"name": "GitMenu-0.5.0.zip", "browser_download_url": "https://x.y/z"}]}"#
        let bare = #"{"tag_name": "v0.5.0", "html_url": "https://x.y", "draft": false, "prerelease": false, "assets": []}"#
        #expect(try UpdateChecker.release(fromJSON: Data(pre.utf8)) == nil)
        #expect(try UpdateChecker.release(fromJSON: Data(bare.utf8)) == nil)
    }
}
