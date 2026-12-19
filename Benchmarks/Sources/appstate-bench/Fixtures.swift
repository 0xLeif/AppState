import Foundation
import AppState

// MARK: - Fixtures

/// A representative Codable record used across the persistence scenarios.
struct Item: Codable, Sendable {
    var id: Int
    var name: String
    var score: Double
    var tags: [String]
}

/// A struct with mixed field shapes, used for Slice scenarios.
struct Profile: Codable, Sendable {
    var username: String
    var score: Double
    var items: [Item]
}

func makeItems(_ count: Int) -> [Item] {
    (0..<count).map { index in
        Item(
            id: index,
            name: "item-\(index)-padding-padding",
            score: Double(index) * 0.5,
            tags: ["tag-a", "tag-b", "tag-c"]
        )
    }
}

/// Scratch directory for FileState scenarios; wiped before and after the run.
let benchScratchDirectory = FileManager.default.temporaryDirectory
    .appendingPathComponent("appstate-bench-\(ProcessInfo.processInfo.processIdentifier)", isDirectory: true)

// MARK: - Application fixtures

/// Every state uses the "Bench" feature so cleanup can find and remove everything.
extension Application {
    // In-memory State, sized for scaling curves.
    var benchItems10: State<[Item]> { state(initial: [], feature: "Bench", id: "items-10") }
    var benchItems1k: State<[Item]> { state(initial: [], feature: "Bench", id: "items-1k") }
    var benchItems100k: State<[Item]> { state(initial: [], feature: "Bench", id: "items-100k") }

    // Struct state for Slice scenarios.
    var benchProfile: State<Profile> {
        state(
            initial: Profile(username: "bench", score: 42, items: makeItems(1_000)),
            feature: "Bench",
            id: "profile"
        )
    }

    // UserDefaults-backed.
    var benchStored10: StoredState<[Item]> { storedState(initial: [], feature: "Bench", id: "stored-10") }
    var benchStored1k: StoredState<[Item]> { storedState(initial: [], feature: "Bench", id: "stored-1k") }
    var benchStored100k: StoredState<[Item]> { storedState(initial: [], feature: "Bench", id: "stored-100k") }

    /// Cold-read probe: never written through AppState, pre-seeded directly in UserDefaults.
    var benchStoredCold: StoredState<[Item]> { storedState(initial: [], feature: "Bench", id: "stored-cold") }

    // File-backed (scratch directory, base64 default on like the product default).
    @MainActor var benchFile10: FileState<[Item]> {
        fileState(initial: [], path: benchScratchDirectory.path, filename: "bench-10")
    }
    @MainActor var benchFile1k: FileState<[Item]> {
        fileState(initial: [], path: benchScratchDirectory.path, filename: "bench-1k")
    }
    @MainActor var benchFile100k: FileState<[Item]> {
        fileState(initial: [], path: benchScratchDirectory.path, filename: "bench-100k")
    }

    // Dependency (cached) for access-cost measurement.
    var benchDependency: Dependency<[Item]> {
        dependency({ makeItems(1_000) }, feature: "Bench", id: "dependency-cached")
    }

    // Dependency with a fresh id per evaluation: every access pays creation cost.
    var benchDependencyFresh: Dependency<[Item]> {
        dependency(
            { makeItems(1_000) },
            feature: "Bench",
            id: "dependency-fresh-\(UUID().uuidString)"
        )
    }

    // Keychain-backed (only exercised with --keychain).
    var benchToken: SecureState { secureState(initial: nil, feature: "Bench", id: "token") }
}