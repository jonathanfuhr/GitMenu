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
    /// Startet ein Programm und wartet auf sein Ende, ohne dabei einen Thread zu blockieren.
    ///
    /// Früher wartete jeder Aufruf blockierend auf einem GCD-Thread. Bei vielen Repos liefen so mehr
    /// git-Prozesse gleichzeitig, als GCD Threads hergibt (64) – dann hing die ganze App.
    /// Jetzt melden sich Ausgabe und Prozessende über Handler.
    ///
    /// - Parameter timeout: Läuft das Programm länger, wird es beendet und der Aufruf schlägt fehl.
    public static func run(
        _ executable: URL,
        _ arguments: [String],
        in directory: URL? = nil,
        environment: [String: String] = [:],
        input: Data? = nil,
        timeout: Duration? = nil
    ) async throws -> CommandResult {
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

        let run = RunningProcess(process: process, stdout: stdout.fileHandleForReading, stderr: stderr.fileHandleForReading)

        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                run.start(continuation: continuation)
                do {
                    try process.run()
                } catch {
                    run.fail(error)
                    return
                }
                if let stdin, let input {
                    // Auf eigenem Thread, falls das Programm die Eingabe nur langsam abnimmt.
                    DispatchQueue.global().async {
                        try? stdin.fileHandleForWriting.write(contentsOf: input)
                        try? stdin.fileHandleForWriting.close()
                    }
                }
                if let timeout {
                    let seconds = Double(timeout.components.seconds) + Double(timeout.components.attoseconds) / 1e18
                    DispatchQueue.global().asyncAfter(deadline: .now() + seconds) { run.timeOut(after: seconds) }
                }
            }
        } onCancel: {
            run.cancel()
        }
    }
}

/// Sammelt die Ausgaben eines laufenden Prozesses und meldet das Ergebnis genau einmal.
private final class RunningProcess: @unchecked Sendable {
    /// So lange nach Prozessende noch auf das Ende der Ausgaben warten. Startet git einen
    /// Hintergrundprozess (etwa fsmonitor), kann der die Pipes erben und nie schließen.
    private static let drainGrace = 2.0

    private let lock = NSLock()
    private let process: Process
    private let stdoutHandle: FileHandle
    private let stderrHandle: FileHandle
    private var stdoutData = Data()
    private var stderrData = Data()
    private var stdoutClosed = false
    private var stderrClosed = false
    private var exitStatus: Int32?
    private var timedOutAfter: Double?
    private var continuation: CheckedContinuation<CommandResult, any Error>?
    private var finished = false

    init(process: Process, stdout: FileHandle, stderr: FileHandle) {
        self.process = process
        self.stdoutHandle = stdout
        self.stderrHandle = stderr
    }

    func start(continuation: CheckedContinuation<CommandResult, any Error>) {
        lock.withLock { self.continuation = continuation }

        stdoutHandle.readabilityHandler = { [self] handle in
            let chunk = handle.availableData
            lock.withLock {
                if chunk.isEmpty { stdoutClosed = true } else { stdoutData.append(chunk) }
            }
            if chunk.isEmpty { handle.readabilityHandler = nil; finishIfDone() }
        }
        stderrHandle.readabilityHandler = { [self] handle in
            let chunk = handle.availableData
            lock.withLock {
                if chunk.isEmpty { stderrClosed = true } else { stderrData.append(chunk) }
            }
            if chunk.isEmpty { handle.readabilityHandler = nil; finishIfDone() }
        }
        process.terminationHandler = { [self] process in
            lock.withLock { exitStatus = process.terminationStatus }
            finishIfDone()
            DispatchQueue.global().asyncAfter(deadline: .now() + Self.drainGrace) { [self] in
                finish()
            }
        }
    }

    func fail(_ error: any Error) {
        let pending: CheckedContinuation<CommandResult, any Error>? = lock.withLock {
            guard !finished else { return nil }
            finished = true
            defer { continuation = nil }
            return continuation
        }
        stdoutHandle.readabilityHandler = nil
        stderrHandle.readabilityHandler = nil
        pending?.resume(throwing: error)
    }

    func timeOut(after seconds: Double) {
        let shouldStop = lock.withLock { () -> Bool in
            guard !finished, exitStatus == nil else { return false }
            timedOutAfter = seconds
            return true
        }
        if shouldStop { stop() }
    }

    func cancel() {
        let shouldStop = lock.withLock { !finished && exitStatus == nil }
        if shouldStop { stop() }
    }

    /// Beendet den Prozess, notfalls hart.
    private func stop() {
        guard process.isRunning else { return }
        process.terminate()
        let pid = process.processIdentifier
        DispatchQueue.global().asyncAfter(deadline: .now() + 3) { [process] in
            if process.isRunning { kill(pid, SIGKILL) }
        }
    }

    private func finishIfDone() {
        let done = lock.withLock { exitStatus != nil && stdoutClosed && stderrClosed }
        if done { finish() }
    }

    private func finish() {
        let outcome: (CheckedContinuation<CommandResult, any Error>, CommandResult)? = lock.withLock {
            guard !finished, let exitStatus, let continuation else { return nil }
            finished = true
            self.continuation = nil
            var errorText = String(decoding: stderrData, as: UTF8.self)
            var status = exitStatus
            if let timedOutAfter {
                status = -1
                errorText += "\nAbgebrochen: keine Antwort nach \(Int(timedOutAfter)) Sekunden."
            }
            return (continuation, CommandResult(
                status: status,
                stdout: String(decoding: stdoutData, as: UTF8.self),
                stderr: errorText))
        }
        guard let (continuation, result) = outcome else { return }
        stdoutHandle.readabilityHandler = nil
        stderrHandle.readabilityHandler = nil
        continuation.resume(returning: result)
    }
}
