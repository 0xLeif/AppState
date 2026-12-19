import Foundation

// MARK: - Timing harness

struct BenchResult: Sendable {
    let scenario: String
    let size: String
    let op: String
    let medianNs: Double
    let meanNs: Double
    let minNs: Double
    let iters: Int

    var medianMs: Double { medianNs / 1_000_000 }
    var opsPerSec: Double { medianNs > 0 ? 1e9 / medianNs : 0 }
}

@MainActor
enum Harness {
    private(set) static var results: [BenchResult] = []

    /// Runs `body` with warmup, then times up to `maxIters` individual iterations,
    /// stopping early once at least 20 samples and `minTotal` seconds have elapsed.
    @discardableResult
    static func run(
        _ scenario: String,
        _ size: String = "-",
        _ op: String,
        warmup: Int = 3,
        minTotal: TimeInterval = 0.2,
        maxIters: Int = 100_000,
        _ body: () -> Void
    ) -> BenchResult {
        for _ in 0..<warmup {
            body()
        }

        var samples: [Double] = []
        samples.reserveCapacity(64)

        let started = DispatchTime.now()
        var iteration = 0
        while iteration < maxIters {
            let begin = DispatchTime.now().uptimeNanoseconds
            body()
            let elapsed = Double(DispatchTime.now().uptimeNanoseconds &- begin)
            samples.append(elapsed)
            iteration += 1

            if iteration >= 20 {
                let total = Double(DispatchTime.now().uptimeNanoseconds &- started.uptimeNanoseconds)
                if total / 1e9 >= minTotal { break }
            }
        }

        samples.sort()
        let median = samples[samples.count / 2]
        let mean = samples.reduce(0, +) / Double(samples.count)
        let minimum = samples.first ?? 0

        let result = BenchResult(
            scenario: scenario,
            size: size,
            op: op,
            medianNs: median,
            meanNs: mean,
            minNs: minimum,
            iters: samples.count
        )
        results.append(result)

        func pad(_ text: String, _ width: Int) -> String {
            text.count >= width ? text : text + String(repeating: " ", count: width - text.count)
        }
        print(
            "  \(pad(scenario, 14)) \(pad(size, 5)) \(pad(op, 24))"
                + " median \(String(format: "%10.2f", result.medianMs * 1000)) µs"
                + "   mean \(String(format: "%10.2f", result.meanNs / 1000)) µs"
                + "   min \(String(format: "%9.2f", result.minNs / 1000)) µs"
                + "   (\(result.iters) iters)"
        )
        return result
    }

    static func summary() {
        print("")
        print("=== Machine-readable results (csv) ===")
        print("scenario,size,op,median_ns,mean_ns,min_ns,iters")
        for result in results {
            print(
                "\(result.scenario),\(result.size),\(result.op),\(Int(result.medianNs)),"
                    + "\(Int(result.meanNs)),\(Int(result.minNs)),\(result.iters)"
            )
        }
    }
}