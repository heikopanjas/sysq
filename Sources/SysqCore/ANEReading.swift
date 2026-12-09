/// One interval's ANE load. `nil` means the counter is unavailable on this Mac, not that the ANE is idle.
public struct ANEReading: Sendable, Equatable {
    /// Utilization from PMP floor-state residency, 0–100.
    public let utilizationPercent: Double?

    /// ANE power from the Energy Model, in watts.
    public let powerWatts: Double?

    public init(utilizationPercent: Double?, powerWatts: Double?) {
        self.utilizationPercent = utilizationPercent
        self.powerWatts = powerWatts
    }
}
