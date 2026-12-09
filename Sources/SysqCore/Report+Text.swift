import Foundation

extension Report {
    /// The plain-text line `sysq` prints for this report: each processor's peak values over the interval, for example
    /// `08:30:01  CPU 23.1 % 4.20 W (9 % of peak) [E 40.0 % 0.52 W, P 12.3 % 3.68 W]  GPU 3.0 % 0.10 W (1 % of peak)`.
    /// Averages are in the JSON output.
    public func textLine() -> String {
        let time = self.timestamp.formatted(date: .omitted, time: .standard)
        let segments = self.processors.map { "\($0.processor.label) \(Self.describe($0.report))" }
        return ([time] + segments).joined(separator: "  ")
    }

    private static func describe(_ report: ProcessorReport) -> String {
        let utilization = Self.describe(report.utilizationPercent, unit: "%", fractionDigits: 1)
        let power = Self.describe(report.powerWatts, unit: "W", fractionDigits: 2)
        return "\(utilization) \(power)" + Self.describePercentOfPeak(report.powerPercentOfPeak) + Self.describeClusters(report.clusters)
    }

    private static func describe(_ value: MetricValue?, unit: String, fractionDigits: Int) -> String {
        guard let value else {
            return "n/a"
        }

        return "\(value.peak.formatted(.number.precision(.fractionLength(fractionDigits)))) \(unit)"
    }

    private static func describePercentOfPeak(_ value: MetricValue?) -> String {
        guard let value else {
            return ""
        }

        return " (\(value.peak.formatted(.number.precision(.fractionLength(0)))) % of peak)"
    }

    private static func describeClusters(_ clusters: [String: ProcessorReport]) -> String {
        if clusters.isEmpty == true {
            return ""
        }

        let parts = clusters.sorted { $0.key < $1.key }.map { name, cluster in
            return "\(name) \(Self.describe(cluster.utilizationPercent, unit: "%", fractionDigits: 1)) \(Self.describe(cluster.powerWatts, unit: "W", fractionDigits: 2))"
        }
        return " [\(parts.joined(separator: ", "))]"
    }
}
