import ArgumentParser
import Testing

@testable import sysq

struct CommandParsingTests {
    @Test func monitorIsTheDefaultSubcommand() throws {
        let command = try Sysq.parseAsRoot([])

        let monitor = try #require(command as? Monitor)
        #expect(monitor.count == nil)
        #expect(monitor.json == false)
    }

    @Test(arguments: [["--count", "0"], ["dump", "--interval", "0"], ["ane-load", "--seconds", "0"]])
    func nonPositiveValuesAreRejected(arguments: [String]) {
        #expect(throws: (any Error).self) {
            try Sysq.parseAsRoot(arguments)
        }
    }
}
