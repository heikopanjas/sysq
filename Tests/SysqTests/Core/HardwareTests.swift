import Foundation
import SysqCore
import Testing

/// Checks against the real ANE counters. Not part of the coverage gate; run with `SYSQ_HARDWARE_TESTS=1`.
@Suite(.tags(.hardware), .enabled(if: ProcessInfo.processInfo.environment["SYSQ_HARDWARE_TESTS"] == "1"))
struct HardwareTests {
    @Test func aneSamplerGroupsHaveANEChannels() async throws {
        let subscription = try IOReportSubscription(groups: ANESampler().groups, api: LiveIOReport())
        let first = try subscription.sample()
        try await Task.sleep(for: .milliseconds(100))
        let channels = try subscription.delta(from: first, to: try subscription.sample())

        #expect(channels.contains { $0.name.hasPrefix("ANE") })
    }
}
