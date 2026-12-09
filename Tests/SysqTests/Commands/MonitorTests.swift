import Foundation
import SysqCore
import Testing

@testable import sysq

struct MonitorTests {
    @Test func printsTextLines() async throws {
        let output = OutputRecorder()
        let command = try Monitor.parse(["--count", "2"])

        try await CommandEnvironment.$current.withValue(.fake(output: output)) {
            try await command.run()
        }

        #expect(output.lines.count == 2)
        #expect(output.lines.allSatisfy { $0.contains("ANE  util 60") })
    }

    @Test func printsJSONLines() async throws {
        let output = OutputRecorder()
        let command = try Monitor.parse(["--count", "1", "--json", "--strategy", "average"])

        try await CommandEnvironment.$current.withValue(.fake(output: output)) {
            try await command.run()
        }

        let line = try #require(output.lines.first)
        let report = try Report.makeDecoder().decode(Report.self, from: Data(line.utf8))
        #expect(report.ane.utilizationPercent == MetricValue(peak: 60, average: 60))
        #expect(report.ane.powerWatts != nil)
    }
}
