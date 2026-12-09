import Foundation
import SysqCore
import Testing

struct ReportTests {
    private let report = Report(
        timestamp: Date(timeIntervalSince1970: 1_796_800_000),
        ane: ANEReport(utilizationPercent: MetricValue(peak: 72.5, average: 41.25), powerWatts: nil)
    )

    @Test func jsonRoundTrip() throws {
        let data = try Report.makeEncoder().encode(self.report)

        #expect(try Report.makeDecoder().decode(Report.self, from: data) == self.report)
    }

    @Test func unavailableValueIsEncodedAsNull() throws {
        let json = String(decoding: try Report.makeEncoder().encode(self.report), as: UTF8.self)

        #expect(json.contains("\"powerWatts\":null"))
    }

    @Test func jsonCarriesSchemaVersion() throws {
        let json = String(decoding: try Report.makeEncoder().encode(self.report), as: UTF8.self)

        #expect(json.contains("\"schemaVersion\":\(Report.currentSchemaVersion)"))
    }

    @Test func jsonIsSingleLine() throws {
        let json = String(decoding: try Report.makeEncoder().encode(self.report), as: UTF8.self)

        #expect(json.contains("\n") == false)
    }

    @Test func textLineShowsUnavailable() {
        #expect(self.report.textLine().contains("power unavailable"))
    }
}
