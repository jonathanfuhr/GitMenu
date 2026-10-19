// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "GitMenu",
    platforms: [.macOS(.v14)],
    targets: [
        // Alles ohne Oberfläche: GitHub-API, git-Aufrufe, Repo-Suche. Lässt sich mit `swift test` prüfen.
        .target(name: "GitMenuCore"),
        // Die Menüleisten-App selbst (AppKit).
        .executableTarget(name: "GitMenu", dependencies: ["GitMenuCore"]),
        .testTarget(name: "GitMenuCoreTests", dependencies: ["GitMenuCore"]),
    ]
)
