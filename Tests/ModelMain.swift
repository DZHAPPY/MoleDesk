import Foundation

@main
struct ModelTests {
    @MainActor
    static func main() async {
        var failures = 0
        func check(_ condition: @autoclosure () -> Bool, _ message: String) {
            if condition() {
                print("  ok  \(message)")
            } else {
                failures += 1
                fputs("FAIL  \(message)\n", stderr)
            }
        }

        let fake = CommandLine.arguments[1]
        let fixtures = CommandLine.arguments[2]
        setenv("MOLEDESK_MOLE_PATH", fake, 1)
        setenv("MOLEDESK_FAKE_FIXTURES", fixtures, 1)

        print("AppModel with an isolated fake engine")
        let model = AppModel()
        await model.start()
        check(model.bootstrapDone, "bootstrap completes")
        check(model.bootstrapError == nil, "bootstrap has no error")
        check(model.engine?.version == "9.9.9-test", "override engine is chosen")
        check(model.engine?.origin == .override, "override origin is recorded")
        check(model.status?.healthScore == 95, "real status pipeline decodes fixture")
        check(model.history?.sessionItems.count == 2, "real history pipeline decodes fixture")

        await model.preview(.clean)
        check(model.cleanState.preview != nil, "clean preview is stored")
        check(model.cleanState.preview?.arguments == ["clean", "--dry-run"], "clean preview uses dry-run")
        check(model.cleanState.preview.map { MDText.normalizedOutput($0).contains("Potential space") } == true, "clean preview text is retained")

        await model.run(.clean)
        check(!model.cleanState.isRunning, "run flag is cleared")
        check(model.cleanState.preview == nil, "preview is cleared after the real run")
        check(model.cleanState.execution?.succeeded == true, "execution succeeded")
        check(model.cleanState.execution?.arguments == ["clean"], "clean execution does not pass dry-run")
        check(model.cleanState.execution?.standardOutput.contains("Cleanup complete") == true, "execution output shown")

        // A second click cannot execute without a fresh preview.
        await model.run(.clean)
        check(model.cleanState.execution?.standardOutput.contains("Cleanup complete") == true, "execution without a fresh preview is ignored")

        await model.preview(.optimize)
        check(model.optimizeState.preview?.arguments == ["optimize", "--dry-run"], "optimize preview uses dry-run")
        check(model.optimizeState.execution == nil, "preview does not run optimize")

        await model.loadInstalledApps(force: true)
        check(model.uninstallState.apps.count == 2, "installed app list decoded via fake engine")
        if model.uninstallState.apps.count == 2 {
            let first = model.uninstallState.apps[0]
            let second = model.uninstallState.apps[1]
            model.selectAppForUninstall(first)
            async let delayedPreview: Void = model.previewUninstall()
            try? await Task.sleep(nanoseconds: 60_000_000)
            model.selectAppForUninstall(second)
            await delayedPreview
            check(model.uninstallState.selectedID == second.id, "new app selection is retained")
            check(model.uninstallState.preview == nil, "late preview for the previous app is discarded")
            check(!model.uninstallState.isPreviewing, "previewing flag is cleared after the late result")

            model.selectAppForUninstall(second)
            await model.previewUninstall()
            check(model.uninstallState.preview != nil, "selected app gets its own preview")
            check(model.uninstallState.preview.map { MDText.normalizedOutput($0).contains(second.displayName) } == true, "preview belongs to the selected app")
        }

        await model.scanAnalyze(path: fixtures)
        // The fixture directory is a real folder, so the fake engine's empty
        // analyze response is expected to fail decoding rather than crash.
        check(!model.analyzeState.isLoading, "analyze loading flag reset after invalid test output")
        check(model.analyzeState.error != nil, "analyze decode failure is surfaced")

        if failures > 0 {
            fputs("\n\(failures) model test(s) failed\n", stderr)
            exit(1)
        }
        print("\nAll model integration tests passed.")
        exit(0)
    }
}
