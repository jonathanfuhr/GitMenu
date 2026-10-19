import Foundation

/// Ergebnis eines beendeten Prozesses.
public struct CommandResult: Sendable {
    public let status: Int32
    public let stdout: String
    public let stderr: String

    public init(status: Int32, stdout: String, stderr: String) {
        self.status = status
        self.stdout = stdout
        self.stderr = stderr
    }

    public init(failure error: any Error) {
        self.init(status: -1, stdout: "", stderr: error.localizedDescription)
    }

    public var succeeded: Bool { status == 0 }

    /// stderr und stdout zusammen, etwa für Fehlermeldungen.
    public var output: String {
        [stderr, stdout]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n")
    }
}

public enum Shell {
    /// Startet ein Programm und wartet auf sein Ende, ohne den aufrufenden Thread zu blockieren.
    public static func run(
        _ executable: URL,
        _ arguments: [String],
        in directory: URL? = nil,
        environment: [String: String] = [:],
        input: Data? = nil
    ) async throws -> CommandResult {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                continuation.resume(with: Result {
                    try runBlocking(executable, arguments, in: directory, environment: environment, input: input)
                })
            }
        }
    }

    private static func runBlocking(
        _ executable: URL,
        _ arguments: [String],
        in directory: URL?,
        environment: [String: String],
        input: Data?
    ) throws -> CommandResult {
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.currentDirectoryURL = directory
        process.environment = ProcessInfo.processInfo.environment.merging(environment) { _, new in new }

        let stdout = Pipe()
        let stderr = Pipe()
        let stdin = input.map { _ in Pipe() }
        process.standardOutput = stdout
        process.standardError = stderr
        process.standardInput = stdin ?? FileHandle.nullDevice
        try process.run()

        if let stdin, let input {
            stdin.fileHandleForWriting.write(input)
            try? stdin.fileHandleForWriting.close()
        }

        // Beide Ausgaben gleichzeitig leeren – ein voller Puffer würde den Prozess sonst anhalten.
        let errorHandle = stderr.fileHandleForReading
        let errorData = DataBox()
        let group = DispatchGroup()
        DispatchQueue.global().async(group: group) {
            errorData.value = (try? errorHandle.readToEnd()) ?? Data()
        }
        let outputData = (try? stdout.fileHandleForReading.readToEnd()) ?? Data()
        group.wait()
        process.waitUntilExit()

        return CommandResult(
            status: process.terminationStatus,
            stdout: String(decoding: outputData, as: UTF8.self),
            stderr: String(decoding: errorData.value, as: UTF8.self)
        )
    }
}

private final class DataBox: @unchecked Sendable {
    var value = Data()
}
