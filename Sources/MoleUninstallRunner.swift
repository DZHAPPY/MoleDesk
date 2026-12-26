import Foundation

struct UninstallRunOutcome {
    let exitCode: Int32
    let rawOutput: String
    let timedOut: Bool
    let didConfirm: Bool
    let blockedByAdmin: Bool
    let duration: TimeInterval
    let launchError: String?
}

/// Turns a raw PTY transcript into stable plain text for the native UI.
enum MoleTerminalText {
    private static let carriageReturnSentinel = "\u{000E}"

    static func plainText(_ raw: String) -> String {
        var text = raw.replacingOccurrences(of: "\r\n", with: "\n")
        // Preserve carriage returns until ANSI sequences have been removed, so
        // redrawn spinner lines can be resolved to their final visible state.
        text = text.replacingOccurrences(of: "\r", with: carriageReturnSentinel)
        text = MDText.stripANSI(text)

        var edited: [Character] = []
        edited.reserveCapacity(text.count)
        for character in text {
            if character == "\u{0008}" {
                if !edited.isEmpty { edited.removeLast() }
            } else {
                edited.append(character)
            }
        }
        text = String(edited)

        var outputLines: [String] = []
        for originalLine in text.components(separatedBy: "\n") {
            var line = originalLine
            if line.contains(carriageReturnSentinel) {
                let fragments = line.components(separatedBy: carriageReturnSentinel)
                line = fragments.last(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty }) ?? ""
            }
            line = String(line.unicodeScalars.filter { scalar in
                scalar.value == 9 || (scalar.value >= 32 && scalar.value != 127)
            }).trimmingCharacters(in: .whitespaces)
            // Mole animates its spinner with the Braille Patterns block; some
            // frames use glyphs outside the common ten-character sequence.
            if let first = line.unicodeScalars.first, (0x2800...0x28FF).contains(first.value) { continue }
            if line.isEmpty && (outputLines.last?.isEmpty ?? true) { continue }
            outputLines.append(line)
        }
        return outputLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// Runs `mole uninstall --keep-data` in a real pseudo-terminal.
///
/// Mole 1.78.0 deliberately refuses to perform a real uninstall without a
/// terminal; its default in-app confirmation is what prevents an accidental
/// deletion. MoleDesk replaces that terminal keystroke only after the user has
/// explicitly confirmed in the native confirmation dialog. The original
/// terminal preview is still printed and no input is sent until the exact
/// “Enter confirm, ESC cancel” prompt has been observed. A password/Touch ID
/// prompt is never answered: the process is interrupted before any removal
/// when administrator authorization is unexpectedly required.
enum MoleUninstallRunner {
    static func run(
        engine: EngineInfo,
        app: InstalledApp,
        timeout: TimeInterval = 900,
        onUpdate: @escaping @MainActor (String) -> Void
    ) async -> UninstallRunOutcome {
        await withCheckedContinuation { (continuation: CheckedContinuation<UninstallRunOutcome, Never>) in
            let driver = UninstallProcessDriver(engine: engine, app: app, timeout: timeout, onUpdate: onUpdate)
            driver.start { outcome in
                continuation.resume(returning: outcome)
            }
        }
    }
}

private final class UninstallProcessDriver {
    private let engine: EngineInfo
    private let app: InstalledApp
    private let timeout: TimeInterval
    private let onUpdate: @MainActor (String) -> Void
    private let process = Process()
    private let inputPipe = Pipe()
    private let outputPipe = Pipe()
    private let errorPipe = Pipe()
    private let readGroup = DispatchGroup()
    private let stateQueue = DispatchQueue(label: "app.moledesk.uninstall-driver")
    private let startedAt = Date()

    private var rawData = Data()
    private var errorData = Data()
    private var promptDetected = false
    private var confirmationSent = false
    private var blockedByAdmin = false
    private var timedOut = false
    private var finished = false
    private var lastUpdateAt = Date.distantPast
    private var timeoutWork: DispatchWorkItem?
    private var confirmationWork: DispatchWorkItem?
    private var forceTerminateWork: DispatchWorkItem?
    private var completion: ((UninstallRunOutcome) -> Void)?

    init(engine: EngineInfo, app: InstalledApp, timeout: TimeInterval, onUpdate: @escaping @MainActor (String) -> Void) {
        self.engine = engine
        self.app = app
        self.timeout = timeout
        self.onUpdate = onUpdate
    }

    func start(completion: @escaping (UninstallRunOutcome) -> Void) {
        // Keep the driver alive for the lifetime of the process. The strong
        // self-capture is released in finalize()/finishWithLaunchError() when
        // the completion closure is cleared.
        self.completion = { [self] outcome in
            withExtendedLifetime(self) { completion(outcome) }
        }

        // `/usr/bin/script` gives Mole the interactive terminal it requires.
        // `-F` flushes each terminal write so the confirmation prompt can be
        // recognized immediately instead of waiting for process exit.
        process.executableURL = URL(fileURLWithPath: "/usr/bin/script")
        process.arguments = [
            "-q", "-F", "/dev/null",
            engine.executablePath,
            "uninstall", "--keep-data", "--", app.invocationName
        ]
        process.environment = MoleRunner.environment(executable: engine.executablePath)
        process.currentDirectoryURL = URL(fileURLWithPath: NSHomeDirectory())
        process.standardInput = inputPipe
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        process.terminationHandler = { [weak self] _ in
            self?.stateQueue.async { self?.handleTermination() }
        }

        // Start both pipe readers before launching the process. They block
        // until bytes (or EOF) arrive and cannot miss a fast process exit.
        readGroup.enter()
        beginReading(outputPipe.fileHandleForReading, isError: false)
        readGroup.enter()
        beginReading(errorPipe.fileHandleForReading, isError: true)

        do {
            try process.run()
        } catch {
            try? outputPipe.fileHandleForWriting.close()
            try? errorPipe.fileHandleForWriting.close()
            finishWithLaunchError(error.localizedDescription)
            return
        }

        let timeoutItem = DispatchWorkItem { [weak self] in
            self?.stateQueue.async { self?.handleTimeout() }
        }
        timeoutWork = timeoutItem
        stateQueue.asyncAfter(deadline: .now() + timeout, execute: timeoutItem)
    }

    private func beginReading(_ handle: FileHandle, isError: Bool) {
        // readabilityHandler delivers per-write chunks immediately. A blocking
        // read(upToCount:) on a PTY can wait for a full buffer, which would
        // make the confirmation prompt invisible until EOF.
        handle.readabilityHandler = { [weak self] handle in
            let chunk = handle.availableData
            guard let self else { return }
            if chunk.isEmpty {
                handle.readabilityHandler = nil
                try? handle.close()
                self.readGroup.leave()
                return
            }
            self.stateQueue.async {
                if isError {
                    self.errorData.append(chunk)
                } else {
                    self.rawData.append(chunk)
                    self.inspectOutput()
                }
                self.emitUpdateIfNeeded(force: false)
            }
        }
    }

    private func inspectOutput() {
        guard !finished else { return }
        let plain = MoleTerminalText.plainText(String(decoding: rawData, as: UTF8.self))
        let lower = plain.lowercased()

        if !promptDetected, lower.contains("enter confirm"), lower.contains("cancel") {
            promptDetected = true
            scheduleConfirmation()
            emitUpdateIfNeeded(force: true)
        }

        guard confirmationSent, !blockedByAdmin, !timedOut else { return }
        let adminMarkers = [
            "admin required", "touch id or password", "sudo: a password is required",
            "password for", "administrator", "admin access denied"
        ]
        if adminMarkers.contains(where: { lower.contains($0) }) {
            // ensure_sudo_session() runs before the removal phase. Interrupt
            // as soon as an administrator prompt appears, so an in-app
            // uninstall never proceeds without the required authorization.
            blockedByAdmin = true
            writeInput("\u{0003}")
            scheduleForceTerminate(after: 2.0)
            emitUpdateIfNeeded(force: true)
        }
    }

    private func scheduleConfirmation() {
        let item = DispatchWorkItem { [weak self] in
            self?.stateQueue.async { [weak self] in
                guard let self, !self.finished, !self.timedOut, !self.blockedByAdmin, !self.confirmationSent else { return }
                // Mole calls drain_pending_input() immediately after printing
                // this prompt. Waiting briefly ensures the newline is not
                // swallowed by that drain and reaches its read -n1 instead.
                self.writeInput("\n")
                self.confirmationSent = true
                self.emitUpdateIfNeeded(force: true)
            }
        }
        confirmationWork = item
        DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + 0.45, execute: item)
    }

    private func writeInput(_ string: String) {
        guard let data = string.data(using: .utf8) else { return }
        try? inputPipe.fileHandleForWriting.write(contentsOf: data)
    }

    private func handleTimeout() {
        guard !finished, !timedOut else { return }
        timedOut = true
        writeInput("\u{0003}")
        scheduleForceTerminate(after: 2.0)
        emitUpdateIfNeeded(force: true)
    }

    private func scheduleForceTerminate(after delay: TimeInterval) {
        forceTerminateWork?.cancel()
        let item = DispatchWorkItem { [weak self] in
            self?.stateQueue.async { [weak self] in
                guard let self, !self.finished, self.process.isRunning else { return }
                self.process.terminate()
            }
        }
        forceTerminateWork = item
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + delay, execute: item)
    }

    private func emitUpdateIfNeeded(force: Bool) {
        let now = Date()
        guard force || now.timeIntervalSince(lastUpdateAt) >= 0.15 else { return }
        lastUpdateAt = now
        let snapshot = String(decoding: rawData, as: UTF8.self)
        let callback = onUpdate
        Task { @MainActor in callback(snapshot) }
    }

    private func handleTermination() {
        guard !finished else { return }
        finished = true
        timeoutWork?.cancel()
        confirmationWork?.cancel()
        forceTerminateWork?.cancel()

        // Drain both pipes before finalizing so the last lines of Mole's
        // summary are included and the read loops have fully returned.
        readGroup.notify(queue: stateQueue) { [weak self] in
            self?.finalize()
        }
    }

    private func finalize() {
        try? inputPipe.fileHandleForWriting.close()
        var combined = rawData
        if !errorData.isEmpty {
            if !combined.isEmpty && combined.last != 0x0A { combined.append(0x0A) }
            combined.append(errorData)
        }
        let outcome = UninstallRunOutcome(
            exitCode: process.terminationStatus,
            rawOutput: String(decoding: combined, as: UTF8.self),
            timedOut: timedOut,
            didConfirm: confirmationSent,
            blockedByAdmin: blockedByAdmin,
            duration: Date().timeIntervalSince(startedAt),
            launchError: nil
        )
        let callback = completion
        completion = nil
        process.terminationHandler = nil
        callback?(outcome)
    }

    private func finishWithLaunchError(_ message: String) {
        guard !finished else { return }
        finished = true
        timeoutWork?.cancel()
        confirmationWork?.cancel()
        forceTerminateWork?.cancel()
        let outcome = UninstallRunOutcome(
            exitCode: -1,
            rawOutput: message,
            timedOut: false,
            didConfirm: false,
            blockedByAdmin: false,
            duration: Date().timeIntervalSince(startedAt),
            launchError: message
        )
        let callback = completion
        completion = nil
        callback?(outcome)
    }
}
