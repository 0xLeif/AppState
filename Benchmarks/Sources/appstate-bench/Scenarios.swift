import Foundation
import AppState

// MARK: - Scenario helpers

/// Iteration caps: heavy persistence ops (100k records) run far fewer iterations.
func iters(for count: Int, heavy: Bool = false) -> Int {
    if heavy {
        switch count {
        case ..<1_000: return 500
        case ..<100_000: return 50
        default: return 10
        }
    }
    switch count {
    case ..<1_000: return 20_000
    case ..<100_000: return 2_000
    default: return 200
    }
}

func sizeLabel(_ count: Int) -> String {
    switch count {
    case 10: return "10"
    case 1_000: return "1k"
    default: return "100k"
    }
}

let benchmarkSizes = [10, 1_000, 100_000]

/// Sizes actually measured this run (quick mode narrows to 1k).
var activeSizes: [Int] { quickMode ? [1_000] : benchmarkSizes }

func active<T>(_ all: [(String, T)]) -> [(String, T)] {
    quickMode ? all.filter { $0.0 == "1k" } : all
}

// MARK: - In-memory State + control

@MainActor
func benchMemoryStates() {
    print("\n=== In-memory State<[Item]> (vs raw dictionary control) ===")

    let statePaths: [(String, KeyPath<Application, Application.State<[Item]>>)] = [
        ("10", \.benchItems10),
        ("1k", \.benchItems1k),
        ("100k", \.benchItems100k)
    ]

    for (label, path) in active(statePaths) {
        let count = Int(label == "10" ? 10 : (label == "1k" ? 1_000 : 100_000))
        let payload = makeItems(count)

        // Seed once so measurements cover steady-state access, not first seeding.
        var seeded = Application.state(path)
        seeded.value = payload

        Harness.run("state", label, "read (bound)", maxIters: iters(for: count)) {
            let _ = seeded.value
        }
        Harness.run("state", label, "read (accessor)", maxIters: iters(for: count)) {
            let _ = Application.state(path).value
        }
        Harness.run("state", label, "write (same payload)", maxIters: iters(for: count)) {
            var s = Application.state(path)
            s.value = payload
        }
        Harness.run("state", label, "mutate 1 element", maxIters: iters(for: count, heavy: true)) {
            var s = Application.state(path)
            var v = s.value
            v[0].score += 1
            s.value = v
        }
    }

    for count in activeSizes {
        let label = sizeLabel(count)
        let dict = Dictionary(uniqueKeysWithValues: (0..<count).map { ("k\($0)", $0) })
        var index = 0
        Harness.run("control-dict", label, "read", maxIters: iters(for: count)) {
            let _ = dict["k\(index % count)"]
            index += 1
        }
        var mutable = dict
        Harness.run("control-dict", label, "write key", maxIters: iters(for: count)) {
            mutable["k\(index % count)"] = index
            index += 1
        }
    }
}

// MARK: - Slice

@MainActor
func benchSlice() {
    print("\n=== Slice over State<Profile> (1k items) ===")

    let itemsKeyPath: WritableKeyPath<Profile, [Item]> = \.items
    var seeded = Application.state(\.benchProfile)
    seeded.value = Profile(username: "bench", score: 42, items: makeItems(1_000))

    Harness.run("slice", "1k", "read field", maxIters: 5_000) {
        let slice = Application.slice(\.benchProfile, itemsKeyPath)
        let _ = slice.value.count
    }
    Harness.run("slice", "1k", "write field", maxIters: 2_000) {
        var slice = Application.slice(\.benchProfile, itemsKeyPath)
        slice.value = makeItems(1_000)
    }
    Harness.run("state-direct", "1k", "read field", maxIters: 5_000) {
        let _ = Application.state(\.benchProfile).value.items.count
    }
}

// MARK: - StoredState (UserDefaults)

@MainActor
func benchStoredState() {
    print("\n=== StoredState<[Item]> via UserDefaults ===")

    let storedPaths: [(String, KeyPath<Application, Application.StoredState<[Item]>>)] = [
        ("10", \.benchStored10),
        ("1k", \.benchStored1k),
        ("100k", \.benchStored100k)
    ]

    for (label, path) in active(storedPaths) {
        let count = Int(label == "10" ? 10 : (label == "1k" ? 1_000 : 100_000))
        let payload = makeItems(count)

        var st = Application.storedState(path)
        Harness.run("stored", label, "write", maxIters: iters(for: count, heavy: true)) {
            st.value = payload
        }
        // After the first write the value is cache-resident; reads stay cheap.
        Harness.run("stored", label, "read (cached)", maxIters: iters(for: count)) {
            let _ = st.value
        }
    }

    // Cold read: data pre-seeded directly in UserDefaults, never written through
    // AppState, so every read is a UserDefaults get + JSON decode.
    for count in activeSizes {
        let label = sizeLabel(count)
        let payload = makeItems(count)
        let data = try! JSONEncoder().encode(payload)
        UserDefaults.standard.set(data, forKey: "Bench/stored-cold")

        let cold = Application.storedState(\.benchStoredCold)
        Harness.run("stored", label, "cold read (decode)", maxIters: iters(for: count, heavy: true)) {
            let _ = cold.value
        }
    }

    // Control: raw JSONEncoder + UserDefaults, no AppState layers.
    for count in activeSizes {
        let label = sizeLabel(count)
        let payload = makeItems(count)
        Harness.run("control-ud", label, "encode+set", maxIters: iters(for: count, heavy: true)) {
            let data = try! JSONEncoder().encode(payload)
            UserDefaults.standard.set(data, forKey: "Bench/control-ud")
        }
        let data = try! JSONEncoder().encode(payload)
        UserDefaults.standard.set(data, forKey: "Bench/control-ud")
        Harness.run("control-ud", label, "get+decode", maxIters: iters(for: count, heavy: true)) {
            let object = UserDefaults.standard.object(forKey: "Bench/control-ud")
            let _ = try? JSONDecoder().decode([Item].self, from: (object as? Data) ?? Data())
        }
    }
}

// MARK: - FileState

@MainActor
func benchFileState() {
    print("\n=== FileState<[Item]> (base64 default, scratch dir) ===")

    let filePaths: [(String, KeyPath<Application, Application.FileState<[Item]>>)] = [
        ("10", \.benchFile10),
        ("1k", \.benchFile1k),
        ("100k", \.benchFile100k)
    ]

    for (label, path) in active(filePaths) {
        let count = Int(label == "10" ? 10 : (label == "1k" ? 1_000 : 100_000))
        let payload = makeItems(count)

        var fs = Application.fileState(path)
        Harness.run("file", label, "write", maxIters: iters(for: count, heavy: true)) {
            fs.value = payload
        }
        // First read seeds the cache; later reads are memory-only.
        Harness.run("file", label, "read (cached)", maxIters: iters(for: count)) {
            let _ = fs.value
        }
    }

    // Control: raw FileManager write/read of the same JSON payload.
    for count in activeSizes {
        let label = sizeLabel(count)
        let payload = makeItems(count)
        let data = try! JSONEncoder().encode(payload)
        let url = benchScratchDirectory.appendingPathComponent("control-\(label).json")
        Harness.run("control-fm", label, "write", maxIters: iters(for: count, heavy: true)) {
            try? data.write(to: url)
        }
        Harness.run("control-fm", label, "read", maxIters: iters(for: count, heavy: true)) {
            let _ = try? Data(contentsOf: url)
        }
    }
}

// MARK: - Dependency

@MainActor
func benchDependency() {
    print("\n=== Dependency<[Item]> ===")

    Harness.run("dependency", "1k", "cached access", maxIters: 20_000) {
        let _ = Application.dependency(\.benchDependency)
    }

    // Each access to the keypath evaluates a fresh UUID id, so every iteration
    // pays first-creation cost (factory call + cache set) instead of a cache hit.
    Harness.run("dependency", "1k", "first creation", warmup: 0, maxIters: 5) {
        let _ = Application.dependency(\.benchDependencyFresh)
    }
}

// MARK: - DependencySlice

@MainActor
func benchDependencySlice() {
    print("\n=== DependencySlice<[Item], [Item]> ===")

    // nonmutating set: read-modify-writeback through the dependency cache.
    let slice: DependencySlice<[Item], [Item]> = .init(\.benchDependency, \.self)
    Harness.run("dep-slice", "1k", "read", maxIters: 20_000) {
        let _ = slice.wrappedValue
    }
    Harness.run("dep-slice", "1k", "write", maxIters: iters(for: 1_000, heavy: true)) {
        slice.wrappedValue = makeItems(1_000)
    }
}

// MARK: - SecureState (Keychain)

@MainActor
func benchKeychain() {
    print("\n=== SecureState via Keychain (few iterations; Keychain is ms-scale) ===")

    var secure = Application.secureState(\.benchToken)
    Harness.run("keychain", "-", "set", warmup: 1, minTotal: 0.05, maxIters: 20) {
        secure.value = "bench-secret-value"
    }
    Harness.run("keychain", "-", "get", warmup: 1, minTotal: 0.05, maxIters: 20) {
        let _ = secure.value
    }
}

// MARK: - Cleanup

@MainActor
func cleanupBenchmarks(includeKeychain: Bool) {
    // Remove every UserDefaults key the bench created (scope keys are "Bench/...").
    for key in UserDefaults.standard.dictionaryRepresentation().keys where key.hasPrefix("Bench/") {
        UserDefaults.standard.removeObject(forKey: key)
    }
    UserDefaults.standard.synchronize()

    if includeKeychain {
        Application.reset(secureState: \.benchToken)
    }

    try? FileManager.default.removeItem(at: benchScratchDirectory)
}