/// Computes ANE utilization from PMP residency and ANE power from the Energy Model.
///
/// Channel layout found on M3 Max, macOS 15 (see `Docs/What High ANE Load Looks Like.md`): the PMP state channels
/// live in group `PMP0`, their first state (`VMIN`) is the idle floor, and `ANE-FAST-AF-BW` leaves the floor under load.
/// Channels are matched by prefix because names differ per chip.
public struct ANESampler: MetricSampler {
    private static let residencyGroups: Set<String> = ["PMP", "PMP0", "PMP1"]
    private static let energyGroup = "Energy Model"
    private static let channelPrefix = "ANE"
    private static let afBandwidthSuffix = "-AF-BW"
    private static let joulesPerUnit: [String: Double] = ["J": 1, "mJ": 1e-3, "uJ": 1e-6, "µJ": 1e-6, "nJ": 1e-9]

    public let strategy: ANEUtilizationStrategy

    public var groups: [String] {
        return Self.residencyGroups.sorted() + [Self.energyGroup]
    }

    public init(strategy: ANEUtilizationStrategy = .maximum) {
        self.strategy = strategy
    }

    public func reading(from delta: [ChannelSample], over interval: Duration) -> ANEReading {
        return ANEReading(utilizationPercent: self.utilizationPercent(from: delta), powerWatts: Self.powerWatts(from: delta, over: interval))
    }

    private func utilizationPercent(from delta: [ChannelSample]) -> Double? {
        let values = Self.unique(delta.filter(self.isResidencyChannel)).compactMap(Self.busyPercent(of:))
        if values.isEmpty == true {
            return nil
        }

        switch self.strategy {
            case .maximum:
                return values.max()
            case .afBandwidth:
                return values.max()
            case .average:
                return values.reduce(0, +) / Double(values.count)
        }
    }

    private func isResidencyChannel(_ channel: ChannelSample) -> Bool {
        guard Self.residencyGroups.contains(channel.group) == true else {
            return false
        }

        guard channel.name.hasPrefix(Self.channelPrefix) == true else {
            return false
        }

        if self.strategy == .afBandwidth {
            return channel.name.hasSuffix(Self.afBandwidthSuffix)
        }

        return true
    }

    /// Share of the interval spent above the first (floor) state; `nil` for channels that recorded no residency.
    private static func busyPercent(of channel: ChannelSample) -> Double? {
        guard case .states(let states) = channel.value else {
            return nil
        }

        guard let floor = states.first else {
            return nil
        }

        let total = states.reduce(Int64(0)) { $0 + $1.residency }
        guard total > 0 else {
            return nil
        }

        return (1 - Double(floor.residency) / Double(total)) * 100
    }

    private static func powerWatts(from delta: [ChannelSample], over interval: Duration) -> Double? {
        let seconds = Double(interval.components.seconds) + Double(interval.components.attoseconds) * 1e-18
        guard seconds > 0 else {
            return nil
        }

        let joules = Self.unique(delta.filter { $0.group == Self.energyGroup && $0.name.hasPrefix(Self.channelPrefix) }).compactMap(Self.joules(in:))
        if joules.isEmpty == true {
            return nil
        }

        return joules.reduce(0, +) / seconds
    }

    private static func joules(in channel: ChannelSample) -> Double? {
        guard case .simple(let energy) = channel.value else {
            return nil
        }

        guard let scale = Self.joulesPerUnit[channel.unit] else {
            return nil
        }

        return Double(energy) * scale
    }

    /// Drops repeated channels (same group, subgroup and name) so a channel subscribed twice counts once.
    private static func unique(_ channels: [ChannelSample]) -> [ChannelSample] {
        var seen = Set<String>()
        return channels.filter { seen.insert("\($0.group)\u{1F}\($0.subgroup)\u{1F}\($0.name)").inserted }
    }
}
