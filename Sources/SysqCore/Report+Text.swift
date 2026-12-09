import Foundation

extension Report {
    /// The plain-text line `sysq` prints for this report, for example
    /// `07:51:02  ANE  util 59.6 % (avg 41.2 %)  power 1.91 W (avg 1.50 W)`.
    public func textLine() -> String {
        let time = self.timestamp.formatted(date: .omitted, time: .standard)
        let utilization = Self.describe(self.ane.utilizationPercent, unit: "%", fractionDigits: 1)
        let power = Self.describe(self.ane.powerWatts, unit: "W", fractionDigits: 2)
        return "\(time)  ANE  util \(utilization)  power \(power)"
    }

    private static func describe(_ value: MetricValue?, unit: String, fractionDigits: Int) -> String {
        guard let value else {
            return "unavailable"
        }

        let style = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(fractionDigits))
        return "\(value.peak.formatted(style)) \(unit) (avg \(value.average.formatted(style)) \(unit))"
    }
}
