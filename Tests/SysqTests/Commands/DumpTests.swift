import Foundation
import SysqCore
import Testing

@testable import sysq

struct DumpTests {
    private static func fakeWithEveryFormat() -> FakeIOReport {
        return FakeIOReport(groups: [
            "A": [
                FakeIOReport.simple(group: "A", subgroup: "S", name: "energy", unit: "mJ", value: 42),
                FakeIOReport.states(group: "A", subgroup: "S", name: "floor", states: [("VMIN", 3), ("VMAX", 1)]),
                ["group": "A", "subgroup": "S", "name": "histogram", "unit": "", "format": 3]
            ]
        ])
    }

    @Test func printsOneTextLinePerChannel() async throws {
        let output = OutputRecorder()
        let command = try Dump.parse(["--group", "A", "--interval", "1"])

        try await CommandEnvironment.$current.withValue(.fake(output: output, ioReport: { return Self.fakeWithEveryFormat() })) {
            try await command.run()
        }

        #expect(
            output.lines == [
                "A | S | energy | mJ | 42",
                "A | S | floor | events | VMIN=3 VMAX=1",
                "A | S | histogram |  | format 3 not decoded"
            ])
    }

    @Test func printsAllChannelsAsJSON() async throws {
        let output = OutputRecorder()
        let command = try Dump.parse(["--json", "--interval", "1"])

        try await CommandEnvironment.$current.withValue(.fake(output: output, ioReport: { return Self.fakeWithEveryFormat() })) {
            try await command.run()
        }

        let json = try #require(output.lines.first)
        let channels = try JSONDecoder().decode([ChannelSample].self, from: Data(json.utf8))
        #expect(channels.map(\.name) == ["energy", "floor", "histogram"])
    }
}
