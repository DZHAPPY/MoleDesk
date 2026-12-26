import Foundation
import AppKit

enum MoleRunner {
    private struct Candidate {
        let path: String
        let origin: EngineOrigin
    }

    private static var bundledPath: String? {
        Bundle.main.resourceURL?.appendingPathComponent("Engine/bin/mole").path
    }

    private static func candidates() -> [Candidate] {
        var result: [Candidate] = []
        if let override = ProcessInfo.processInfo.environment["MOLEDESK_MOLE_PATH"], !override.isEmpty {
            result.append(Candidate(path: override, origin: .override))
        }
        let home = NSHomeDirectory()
        result.append(contentsOf: [
            Candidate(path: "/opt/homebrew/bin/mole", origin: .localInstall),
            Candidate(path: "/usr/local/bin/mole", origin: .localInstall),
            Candidate(path: "/opt/mole/bin/mole", origin: .localInstall),
            Candidate(path: "\(home)/.local/bin/mole", origin: .localInstall)
        ])
        if let bundledPath {
            result.append(Candidate(path: bundledPath, origin: .bundled))
        }
        return result
    }

    static func discover() async -> EngineInfo? {
        var seen = Set<String>()
        for candidate in candidates() {
            let expanded = (candidate.path as NSString).expandingTildeInPath
            guard FileManager.default.isExecutableFile(atPath: expanded) else { continue }
            let resolved = URL(fileURLWithPath: expanded).resolvingSymlinksInPath().standardizedFileURL.path
            guard seen.insert(resolved).inserted else { continue }
            let result = await run(
                executable: expanded,
                arguments: ["--version"],
                timeout: 6,
                environment: ["MO_NO_OPLOG": "1"]
            )
            guard result.succeeded else { continue }
            let version = MDText.firstMatch("Mole version\\s+([^\\s]+)", in: result.combinedOutput) ?? "未知版本"
            return EngineInfo(executablePath: expanded, version: version, origin: candidate.origin)
        }
        return nil
    }

    /// Environment shared by normal commands and by the PTY-backed uninstall
    /// session. Homebrew paths are present even when MoleDesk is launched from
    /// Finder, where the user's shell PATH is not inherited.
    static func environment(executable: String, additions: [String: String] = [:]) -> [String: String] {
        var environment = ProcessInfo.processInfo.environment
        if environment["HOME"] == nil { environment["HOME"] = NSHomeDirectory() }
        let engineDirectory = URL(fileURLWithPath: executable).deletingLastPathComponent().path
        let inheritedPath = environment["PATH"] ?? ""
        let pathParts = [
            engineDirectory,
            "/opt/homebrew/bin",
            "/usr/local/bin",
            "/usr/bin",
            "/bin",
            "/usr/sbin",
            "/sbin",
            inheritedPath
        ].filter { !$0.isEmpty }
        environment["PATH"] = pathParts.joined(separator: ":")
        // Plain text is easier to present and parse in the GUI. Mole still
        // performs every safety check and uses the same engine code paths.
        environment["NO_COLOR"] = "1"
        environment["TERM"] = "dumb"
        for (key, value) in additions { environment[key] = value }
        return environment
    }

    static func run(
        engine: EngineInfo,
        arguments: [String],
        timeout: TimeInterval? = nil,
        environment additions: [String: String] = [:],
        workingDirectory: String? = nil
    ) async -> CommandResult {
        await run(
            executable: engine.executablePath,
            arguments: arguments,
            timeout: timeout,
            environment: additions,
            workingDirectory: workingDirectory
        )
    }

    static func run(
        executable: String,
        arguments: [String],
        timeout: TimeInterval? = nil,
        environment additions: [String: String] = [:],
        workingDirectory: String? = nil
    ) async -> CommandResult {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let started = Date()
                let process = Process()
                process.executableURL = URL(fileURLWithPath: executable)
                process.arguments = arguments
                process.currentDirectoryURL = URL(fileURLWithPath: workingDirectory ?? NSHomeDirectory())

                process.environment = environment(executable: executable, additions: additions)

                let outputPipe = Pipe()
                let errorPipe = Pipe()
                process.standardOutput = outputPipe
                process.standardError = errorPipe
                process.standardInput = FileHandle.nullDevice

                do {
                    try process.run()
                } catch {
                    let result = CommandResult(
                        arguments: arguments,
                        standardOutput: "",
                        standardError: error.localizedDescription,
                        exitCode: -1,
                        startedAt: started,
                        duration: Date().timeIntervalSince(started),
                        timedOut: false
                    )
                    continuation.resume(returning: result)
                    return
                }

                let lock = NSLock()
                var timedOut = false
                var exited = false
                let timeoutItem: DispatchWorkItem?
                if let timeout {
                    let item = DispatchWorkItem {
                        lock.lock()
                        if !exited { timedOut = true }
                        lock.unlock()
                        if process.isRunning {
                            process.terminate()
                        }
                    }
                    timeoutItem = item
                    DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + timeout, execute: item)
                } else {
                    timeoutItem = nil
                }

                let readGroup = DispatchGroup()
                var outputData = Data()
                var errorData = Data()
                readGroup.enter()
                DispatchQueue.global(qos: .utility).async {
                    outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
                    readGroup.leave()
                }
                readGroup.enter()
                DispatchQueue.global(qos: .utility).async {
                    errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
                    readGroup.leave()
                }

                process.waitUntilExit()
                readGroup.wait()
                timeoutItem?.cancel()
                lock.lock()
                exited = true
                let didTimeOut = timedOut
                lock.unlock()

                let result = CommandResult(
                    arguments: arguments,
                    standardOutput: String(decoding: outputData, as: UTF8.self),
                    standardError: String(decoding: errorData, as: UTF8.self),
                    exitCode: process.terminationStatus,
                    startedAt: started,
                    duration: Date().timeIntervalSince(started),
                    timedOut: didTimeOut
                )
                continuation.resume(returning: result)
            }
        }
    }
}

enum TerminalLaunchError: LocalizedError {
    case terminalUnavailable
    case launcherCreationFailed(String)

    var errorDescription: String? {
        switch self {
        case .terminalUnavailable:
            return "没有找到系统自带的“终端”应用。"
        case .launcherCreationFailed(let message):
            return "无法准备终端任务：\(message)"
        }
    }
}

enum TerminalLauncher {
    static func scriptText(engine: EngineInfo, arguments: [String], title: String) -> String {
        let engineDirectory = URL(fileURLWithPath: engine.executablePath).deletingLastPathComponent().path
        let path = [engineDirectory, "/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin", "/usr/sbin", "/sbin"]
            .joined(separator: ":")
        let invocation = ([engine.executablePath] + arguments).map(MDText.shellQuote).joined(separator: " ")
        return [
            "#!/bin/bash",
            "export PATH=\(MDText.shellQuote(path))",
            "cd \"$HOME\" || exit 1",
            "clear",
            "printf '\\033]0;%s\\007' \(MDText.shellQuote(title))",
            "printf '%s\\n' \(MDText.shellQuote("MoleDesk 正在调用本机 Mole 引擎。请按 Mole 的提示完成操作。"))",
            "printf '\\n'",
            "exec \(invocation)",
            ""
        ].joined(separator: "\n")
    }

    private static var launchersDirectory: URL {
        get throws {
            let base = try FileManager.default.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
            let directory = base.appendingPathComponent("MoleDesk/Launchers", isDirectory: true)
            try FileManager.default.createDirectory(
                at: directory,
                withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700]
            )
            return directory
        }
    }

    static func writeLauncher(engine: EngineInfo, arguments: [String], title: String) throws -> URL {
        let directory = try launchersDirectory
        cleanupOldLaunchers(in: directory)
        let file = directory.appendingPathComponent("mole-\(UUID().uuidString).command")
        let script = scriptText(engine: engine, arguments: arguments, title: title)
        do {
            try script.write(to: file, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
            return file
        } catch {
            throw TerminalLaunchError.launcherCreationFailed(error.localizedDescription)
        }
    }

    private static func cleanupOldLaunchers(in directory: URL) {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return }
        let cutoff = Date().addingTimeInterval(-7 * 24 * 60 * 60)
        for file in files where file.pathExtension == "command" {
            if let date = try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate,
               date < cutoff {
                try? FileManager.default.removeItem(at: file)
            }
        }
    }

    @MainActor
    static func open(engine: EngineInfo, arguments: [String], title: String) async throws {
        guard let terminalURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Terminal") else {
            throw TerminalLaunchError.terminalUnavailable
        }
        let launcher = try writeLauncher(engine: engine, arguments: arguments, title: title)
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            NSWorkspace.shared.open(
                [launcher],
                withApplicationAt: terminalURL,
                configuration: configuration
            ) { _, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: ())
                }
            }
        }
    }
}
