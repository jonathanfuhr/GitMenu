import Foundation
import GitMenuCore
import Security

enum AuthSource: String {
    /// Token der GitHub-CLI, bei jedem Laden frisch über `gh auth token` geholt.
    case githubCLI = "gh"
    /// Eigenes Personal Access Token im Schlüsselbund.
    case token
}

/// Leiht sich die Anmeldung der GitHub-CLI, wenn sie installiert ist.
enum GitHubCLI {
    static var executable: URL? {
        ["/opt/homebrew/bin/gh", "/usr/local/bin/gh"]
            .map { URL(fileURLWithPath: $0) }
            .first { FileManager.default.isExecutableFile(atPath: $0.path) }
    }

    static func token() async -> String? {
        guard let gh = executable,
              let result = try? await Shell.run(gh, ["auth", "token", "--hostname", "github.com"], timeout: .seconds(15)),
              result.succeeded
        else { return nil }
        let token = result.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        return token.isEmpty ? nil : token
    }
}

enum Keychain {
    private static let service = "de.fuhrzwei.GitMenu"
    private static let account = "github-token"

    static func save(_ token: String) throws {
        delete()
        let item: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: Data(token.utf8),
        ]
        let status = SecItemAdd(item as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
        }
    }

    static func load() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data
        else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
    }
}
