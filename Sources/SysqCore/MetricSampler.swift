/// Turns one interval's IOReport channel deltas into a metric reading.
///
/// Each metric (ANE now, CPU and GPU later) has one sampler, so adding a metric does not touch the CLI.
public protocol MetricSampler: Sendable {
    associatedtype Reading: Sendable

    /// The IOReport groups the sampler reads. Groups missing on a Mac are skipped when subscribing.
    var groups: [String] { get }

    /// Computes the reading for `interval`, the measured time between the two samples behind `delta`.
    func reading(from delta: [ChannelSample], over interval: Duration) -> Reading
}
