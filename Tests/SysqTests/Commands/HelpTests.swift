import ArgumentParser
import SysqCore
import Testing

@testable import sysq

struct HelpTests {
    private static let subcommands: [any ParsableCommand.Type] = [Monitor.self, Calibrate.self, Load.self, Dump.self, Completions.self]

    @Test func rootHelpListsVersionAndHelp() {
        let help = Sysq.helpMessage()

        #expect(help.contains("--version"))
        #expect(help.contains("-h, --help"))
    }

    @Test(arguments: Self.subcommands)
    func subcommandHelpListsOnlyItsOwnOptions(command: any ParsableCommand.Type) {
        let help = Sysq.helpMessage(for: command)

        #expect(help.contains("--version") == false)
        #expect(help.contains("--help") == false)
        #expect(help.contains("USAGE: sysq \(command._commandName)"))
    }

    @Test(arguments: ["monitor", "calibrate", "load", "dump", "completions"], ["-h", "--help"])
    func subcommandHelpFlagStillWorks(subcommand: String, flag: String) throws {
        let error = try #require(#expect(throws: (any Error).self) { try Sysq.parseAsRoot([subcommand, flag]) })

        #expect(Sysq.exitCode(for: error) == .success)
        #expect(Sysq.fullMessage(for: error).contains("USAGE: sysq \(subcommand)"))
    }

    @Test func versionFlagPrintsVersion() throws {
        let error = try #require(#expect(throws: (any Error).self) { try Sysq.parseAsRoot(["--version"]) })

        #expect(Sysq.exitCode(for: error) == .success)
        #expect(Sysq.fullMessage(for: error) == sysqVersion)
    }
}
