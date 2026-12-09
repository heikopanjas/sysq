import ArgumentParser
import Foundation
import SysqCore

/// Prints every IOReport channel's change over one interval, to find the channels a metric should use.
struct Dump: AsyncParsableCommand {
    static let configuration = CommandConfiguration(abstract: "Print IOReport channels and their change over one interval.")

    @Option(name: .customLong("group"), help: "IOReport group to include; repeat for several. Default: all groups.")
    var groups: [String] = []

    @Option(help: "Milliseconds between the two samples.")
    var interval = 1000

    @Flag(help: "Print the channels as JSON, the format used for test fixtures.")
    var json = false

    func validate() throws {
        guard self.interval > 0 else {
            throw ValidationError("--interval must be positive.")
        }
    }

    func run() async throws {
        let environment = CommandEnvironment.current
        let subscription = try IOReportSubscription(groups: (self.groups.isEmpty == true) ? nil : self.groups, api: environment.makeIOReportAPI())
        let first = try subscription.sample()
        try await Task.sleep(for: .milliseconds(self.interval))
        let channels = try subscription.delta(from: first, to: try subscription.sample())

        if self.json == true {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            environment.write(String(decoding: try encoder.encode(channels), as: UTF8.self))
        }
        else {
            for channel in channels {
                environment.write(Self.line(for: channel))
            }
        }
    }

    private static func line(for channel: ChannelSample) -> String {
        let label = "\(channel.group) | \(channel.subgroup) | \(channel.name) | \(channel.unit)"
        switch channel.value {
            case .simple(let value):
                return "\(label) | \(value)"
            case .states(let states):
                return "\(label) | " + states.map { "\($0.name)=\($0.residency)" }.joined(separator: " ")
            case .unsupported(let format):
                return "\(label) | format \(format) not decoded"
        }
    }
}
