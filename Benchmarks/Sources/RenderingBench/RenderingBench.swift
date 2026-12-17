import Foundation

/// Measures Nebula's byte rendering against its `String` rendering and a naive
/// String-interpolation baseline, on three scenarios that produce identical HTML.
///
/// Run it from the repository root:
///
/// ```sh
/// swift run -c release --package-path Benchmarks
/// ```
@main
struct RenderingBench {
    /// Measured rounds per path. The reported figure is the median round.
    static let rounds = 5
    /// Target wall time of one measured round, in nanoseconds.
    static let roundTargetNS = 0.4e9

    static func main() {
        let clock = ContinuousClock()
        var checksum = 0
        var table: [String] = []

        for scenario in makeScenarios() {
            // Functional self-check: all three paths must produce the same HTML.
            var buffer: [UInt8] = []
            scenario.renderBytes(&buffer)
            let stringValue = scenario.renderString()
            let naiveValue = scenario.renderNaive()
            precondition(
                buffer.elementsEqual(stringValue.utf8),
                "\(scenario.name): render(into:) and render() differ"
            )
            precondition(
                stringValue == naiveValue,
                "\(scenario.name): the naive baseline differs from Nebula's output"
            )
            let byteCount = buffer.count
            print("Checked \(scenario.name): byte, String and naive outputs are identical (\(byteCount) bytes).")

            let paths: [(label: String, work: (Int) -> Int)] = [
                (
                    "render(into:) bytes",
                    { iterations in
                        var total = 0
                        for _ in 0..<iterations {
                            buffer.removeAll(keepingCapacity: true)
                            scenario.renderBytes(&buffer)
                            total &+= buffer.count
                        }
                        return total
                    }
                ),
                (
                    "render() String",
                    { iterations in
                        var total = 0
                        for _ in 0..<iterations {
                            total &+= scenario.renderString().utf8.count
                        }
                        return total
                    }
                ),
                (
                    "naive String interpolation",
                    { iterations in
                        var total = 0
                        for _ in 0..<iterations {
                            total &+= scenario.renderNaive().utf8.count
                        }
                        return total
                    }
                ),
            ]

            for (label, work) in paths {
                // Pick an iteration count so one round takes roughly 0.2–1 s.
                let sampleCount = 8
                let sampleStart = clock.now
                checksum &+= work(sampleCount)
                let perOpNS = nanoseconds(sampleStart.duration(to: clock.now)) / Double(sampleCount)
                let iterations = max(1, min(Int(roundTargetNS / perOpNS), 5_000_000))

                // Warm up, then measure.
                checksum &+= work(iterations)
                var roundNS: [Double] = []
                for _ in 0..<rounds {
                    let start = clock.now
                    checksum &+= work(iterations)
                    roundNS.append(nanoseconds(start.duration(to: clock.now)) / Double(iterations))
                }
                let medianNS = roundNS.sorted()[rounds / 2]
                let mbPerSecond = Double(byteCount) / medianNS * 1000
                table.append(
                    "| \(scenario.name) | \(label) | \(String(format: "%.0f", medianNS)) "
                        + "| \(String(format: "%.1f", mbPerSecond)) |"
                )
            }
        }

        print()
        print("| Scenario | Path | ns/op (median of \(rounds)) | MB/s |")
        print("| --- | --- | ---: | ---: |")
        for row in table { print(row) }
        // Keeps every measured render observable, so none can be optimized away.
        precondition(checksum > 0)
        print("\n<!-- checksum: \(checksum) -->")
    }
}

/// A duration as nanoseconds, keeping sub-second precision.
func nanoseconds(_ duration: Duration) -> Double {
    Double(duration.components.seconds) * 1e9 + Double(duration.components.attoseconds) / 1e9
}
