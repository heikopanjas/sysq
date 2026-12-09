import ArgumentParser
import SysqCore

@main
struct Sysq: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Monitor performance counters on this Mac.",
        version: sysqVersion,
        subcommands: [Monitor.self, Calibrate.self, Load.self, Dump.self],
        defaultSubcommand: Monitor.self
    )
}
