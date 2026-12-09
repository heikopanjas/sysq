import Foundation
import SysqCore
import Testing

struct ReportTests {
    private static let timestamp = Date(timeIntervalSince1970: 1_796_800_000)

    private let report = Report(
        timestamp: Self.timestamp,
        processors: [
            .cpu: ProcessorReport(
                utilizationPercent: MetricValue(peak: 23, average: 20),
                powerWatts: MetricValue(peak: 4.2, average: 4),
                powerPercentOfPeak: MetricValue(peak: 9, average: 8),
                clusters: [
                    "P": .init(utilizationPercent: nil, powerWatts: nil, powerPercentOfPeak: nil, clusters: [:]),
                    "E": .init(utilizationPercent: nil, powerWatts: nil, powerPercentOfPeak: nil, clusters: [:])
                ]
            ),
            .ane: ProcessorReport(utilizationPercent: MetricValue(peak: 72.5, average: 41.25), powerWatts: nil, powerPercentOfPeak: nil, clusters: [:])
        ]
    )

    private func json() throws -> String {
        return String(decoding: try Report.makeEncoder().encode(self.report), as: UTF8.self)
    }

    @Test func jsonRoundTrip() throws {
        let data = try Report.makeEncoder().encode(self.report)

        #expect(try Report.makeDecoder().decode(Report.self, from: data) == self.report)
    }

    @Test func unavailableValueIsEncodedAsNull() throws {
        #expect(try self.json().contains("\"powerWatts\":null"))
    }

    @Test func unselectedProcessorIsOmitted() throws {
        #expect(try self.json().contains("\"gpu\"") == false)
        #expect(self.report.processors.map(\.processor) == [.cpu, .ane])
    }

    @Test func jsonCarriesSchemaVersion() throws {
        #expect(try self.json().contains("\"schemaVersion\":\(Report.currentSchemaVersion)"))
    }

    @Test func jsonIsSingleLine() throws {
        #expect(try self.json().contains("\n") == false)
    }

    @Test func textLineShowsEachSelectedProcessor() {
        let line = self.report.textLine()

        #expect(line.contains("  CPU "))
        #expect(line.contains(" (9 % of peak) [E n/a n/a, P n/a n/a]"))
        #expect(line.hasSuffix(" W") == false)
        #expect(line.contains("ANE ") == true)
        #expect(line.contains("GPU") == false)
        #expect(line.hasSuffix("% n/a"))
    }
}
