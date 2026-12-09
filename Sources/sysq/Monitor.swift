import ArgumentParser
import Foundation
import SysqCore

/// Samples the counters four times per line and prints the peak and average of each metric.
struct Monitor: AsyncParsableCommand {
    static let configuration = CommandConfiguration(abstract: "Show ANE load once per second.")

    private static let samplesPerReport = 4

    @Flag(help: "Print one JSON object per line instead of text.")
    var json = false

    @Option(help: "Stop after this many lines. Default: run until interrupted.")
    var count: Int?

    @Option(help: "How to combine the ANE residency channels into one utilization value.")
    var strategy = ANEUtilizationStrategy.maximum

    func validate() throws {
        if let count = self.count {
            guard count > 0 else {
                throw ValidationError("--count must be positive.")
            }
        }
    }

    func run() async throws {
        let environment = CommandEnvironment.current
        let sampler = ANESampler(strategy: self.strategy)
        let subscription = try IOReportSubscription(groups: sampler.groups, api: environment.makeIOReportAPI())
        let encoder = Report.makeEncoder()
        let clock = ContinuousClock()

        var previous = try subscription.sample()
        var previousTime = clock.now
        var deadline = previousTime
        var readings: [ANEReading] = []
        var reportsWritten = 0

        while reportsWritten != self.count {
            // Sleeping until a fixed deadline, rather than for a fixed duration, keeps the sampling grid from drifting.
            deadline = deadline.advanced(by: environment.sampleInterval)
            try await clock.sleep(until: deadline)

            let current = try subscription.sample()
            let now = clock.now
            readings.append(sampler.reading(from: try subscription.delta(from: previous, to: current), over: now - previousTime))
            previous = current
            previousTime = now

            if readings.count == Self.samplesPerReport {
                environment.write(try self.line(for: Report(timestamp: Date(), ane: ANEReport(readings: readings)), encoder: encoder))
                readings.removeAll(keepingCapacity: true)
                reportsWritten += 1
            }
        }
    }

    private func line(for report: Report, encoder: JSONEncoder) throws -> String {
        if self.json == true {
            return String(decoding: try encoder.encode(report), as: UTF8.self)
        }

        return report.textLine()
    }
}
