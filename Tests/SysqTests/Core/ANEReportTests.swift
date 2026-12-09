import SysqCore
import Testing

struct ANEReportTests {
    @Test func aggregatesReadingsPerMetric() {
        let readings = [
            ANEReading(utilizationPercent: 0, powerWatts: 0),
            ANEReading(utilizationPercent: 60, powerWatts: 2),
            ANEReading(utilizationPercent: 20, powerWatts: nil),
            ANEReading(utilizationPercent: 0, powerWatts: 0)
        ]

        let report = ANEReport(readings: readings)

        #expect(report.utilizationPercent == MetricValue(peak: 60, average: 20))
        #expect(report.powerWatts == nil)
    }
}
