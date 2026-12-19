import Foundation
import AppState

// AppState runtime benchmark harness.
//
// Usage:
//   swift run -c release appstate-bench [--no-keychain]
//
// Prints a human-readable table plus machine-readable `RESULT`-style csv lines
// that .auto/measure.sh can parse into METRIC values.

let arguments = Set(CommandLine.arguments.dropFirst())
let includeKeychain = !arguments.contains("--no-keychain") && !arguments.contains("--quick")
/// Quick mode: only the 1k size, no Keychain — used by .auto/measure.sh for the
/// runtime hot-path composite metric.
let quickMode = arguments.contains("--quick")

print("AppState runtime benchmark")
print("date: \(Date())")
print("keychain: \(includeKeychain ? "enabled" : "skipped")")

try? FileManager.default.createDirectory(
    at: benchScratchDirectory,
    withIntermediateDirectories: true
)

// Keep the Application quiet: logging off is the default, but be explicit.
Application.logging(isEnabled: false)

benchMemoryStates()
benchSlice()
benchStoredState()
benchFileState()
benchDependency()
benchDependencySlice()
if includeKeychain {
    benchKeychain()
}

cleanupBenchmarks(includeKeychain: includeKeychain)

Harness.summary()