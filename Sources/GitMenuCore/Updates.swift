import Foundation

/// Versionsnummer wie „0.4.1“ (ein führendes „v“ aus dem Release-Tag wird ignoriert).
public struct AppVersion: Comparable, Sendable, CustomStringConvertible {
    public let parts: [Int]

    public init?(_ text: String) {
        var text = text.trimmingCharacters(in: .whitespaces)
        if text.hasPrefix("v") || text.hasPrefix("V") { text.removeFirst() }
        let parts = text.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        guard !parts.isEmpty, parts.count <= 4, !parts.contains(nil) else { return nil }
        self.parts = parts.compactMap { $0 }
    }

    public var description: String { parts.map(String.init).joined(separator: ".") }

    public static func < (lhs: AppVersion, rhs: AppVersion) -> Bool {
        let count = max(lhs.parts.count, rhs.parts.count)
        for index in 0..<count {
            let a = index < lhs.parts.count ? lhs.parts[index] : 0
            let b = index < rhs.parts.count ? rhs.parts[index] : 0
            if a != b { return a < b }
        }
        return false
    }

    public static func == (lhs: AppVersion, rhs: AppVersion) -> Bool { !(lhs < rhs) && !(rhs < lhs) }
}

/// Ein veröffentlichtes Release mit der ZIP der App.
public struct AppRelease: Sendable {
    public let version: AppVersion
    public let notes: String
    public let pageURL: URL
    public let downloadURL: URL
}

/// Fragt die GitHub-Releases eines öffentlichen Repos nach einer neueren Version.
public struct UpdateChecker: Sendable {
    public static let repository = "jonathanfuhr/GitMenu"

    public init() {}

    /// Neuestes Release (ohne Entwürfe und Vorabversionen) mit einer passenden ZIP, sonst `nil`.
    public func latestRelease() async throws -> AppRelease? {
        var request = URLRequest(url: URL(string: "https://api.github.com/repos/\(Self.repository)/releases/latest")!)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        request.setValue("GitMenu", forHTTPHeaderField: "User-Agent")

        let data: Data, response: URLResponse
        do {
            (data, response) = try await GitHubClient.session.data(for: request)
        } catch let error as URLError {
            throw GitHubError.network(error)
        }
        guard let http = response as? HTTPURLResponse else { throw GitHubError.invalidResponse }
        if http.statusCode == 404 { return nil } // noch kein Release
        guard (200..<300).contains(http.statusCode) else {
            throw GitHubError.http(http.statusCode, HTTPURLResponse.localizedString(forStatusCode: http.statusCode))
        }
        return try Self.release(fromJSON: data)
    }

    static func release(fromJSON data: Data) throws -> AppRelease? {
        struct Asset: Decodable {
            let name: String
            let browser_download_url: URL
        }
        struct Release: Decodable {
            let tag_name: String
            let body: String?
            let html_url: URL
            let draft: Bool
            let prerelease: Bool
            let assets: [Asset]
        }
        let release = try JSONDecoder().decode(Release.self, from: data)
        guard !release.draft, !release.prerelease, let version = AppVersion(release.tag_name),
              let asset = release.assets.first(where: { $0.name.hasPrefix("GitMenu") && $0.name.hasSuffix(".zip") })
        else { return nil }
        return AppRelease(
            version: version,
            notes: release.body ?? "",
            pageURL: release.html_url,
            downloadURL: asset.browser_download_url)
    }
}
