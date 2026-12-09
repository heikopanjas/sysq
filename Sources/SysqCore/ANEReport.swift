/// The ANE part of a ``Report``. A `nil` value is encoded as JSON `null` and means unavailable.
public struct ANEReport: Sendable, Codable, Equatable {
    private enum CodingKeys: String, CodingKey {
        case utilizationPercent
        case powerWatts
    }

    public let utilizationPercent: MetricValue?
    public let powerWatts: MetricValue?

    public init(utilizationPercent: MetricValue?, powerWatts: MetricValue?) {
        self.utilizationPercent = utilizationPercent
        self.powerWatts = powerWatts
    }

    /// Aggregates one report interval's readings into peak and average values.
    public init(readings: [ANEReading]) {
        self.init(utilizationPercent: MetricValue(samples: readings.map(\.utilizationPercent)), powerWatts: MetricValue(samples: readings.map(\.powerWatts)))
    }

    // Written out so unavailable values appear as null instead of being omitted, keeping the JSON shape fixed.
    public func encode(to encoder: any Encoder) throws -> Void {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.utilizationPercent, forKey: .utilizationPercent)
        try container.encode(self.powerWatts, forKey: .powerWatts)
    }
}
