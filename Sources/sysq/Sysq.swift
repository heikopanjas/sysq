import ArgumentParser
import SysqCore

@main
struct Sysq: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Monitor CPU, GPU and ANE load on this Mac.",
        subcommands: [Monitor.self, Calibrate.self, Load.self, Dump.self, Completions.self],
        defaultSubcommand: Monitor.self
    )

    // A flag of its own rather than `CommandConfiguration.version`, which ArgumentParser lists on every subcommand's help page.
    @Flag(help: "Show the version.")
    var version = false

    func validate() throws {
        if self.version == true {
            throw CleanExit.message(sysqVersion)
        }
    }
}
