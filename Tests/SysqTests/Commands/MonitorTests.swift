import Foundation
import SysqCore
import Testing

@testable import sysq

struct MonitorTests {
    private static func run(_ arguments: [String], in environment: CommandEnvironment) async throws {
        let command = try Monitor.parse(arguments)
        try await CommandEnvironment.$current.withValue(environment) {
            try await command.run()
        }
    }

    private static func store(_ url: URL, _ calibrations: [Processor: ProcessorCalibration]) throws -> CalibrationStore {
        let store = CalibrationStore(url: url)
        for (processor, calibration) in calibrations {
            try store.save(calibration, of: processor, on: CommandEnvironment.fakeChip)
        }

        return store
    }

    @Test func printsAllProcessorsByDefault() async throws {
        let output = OutputRecorder()

        try await Self.run(["--count", "2"], in: .fake(output: output))

        #expect(output.lines.count == 2)
        let line = try #require(output.lines.first)
        #expect(line.contains("  CPU 65"))
        #expect(line.contains("  GPU 25"))
        #expect(line.contains("  ANE 60"))
    }

    @Test func printsOnlySelectedProcessorsAsJSON() async throws {
        let output = OutputRecorder()

        try await Self.run(["--count", "1", "--json", "--ane", "--strategy", "average"], in: .fake(output: output))

        let line = try #require(output.lines.first)
        let report = try Report.makeDecoder().decode(Report.self, from: Data(line.utf8))
        #expect(report.cpu == nil)
        #expect(report.gpu == nil)
        #expect(report.ane?.utilizationPercent == MetricValue(peak: 60, average: 60))
    }

    @Test func firstRunCalibratesSelectedProcessorsOnly() async throws {
        let output = OutputRecorder()
        let errors = OutputRecorder()
        let url = URL.temporaryCalibrationFile()

        try await Self.run(["--count", "1", "--gpu"], in: .fake(output: output, errors: errors, calibrationURL: url))

        let store = CalibrationStore(url: url)
        #expect(errors.lines == ["Calibrating GPU peak power for \(CommandEnvironment.fakeChip): loading the GPU for 0.005 seconds..."])
        #expect(store.calibration(of: .gpu, on: CommandEnvironment.fakeChip)?.peakPowerWatts != nil)
        #expect(store.calibration(of: .cpu, on: CommandEnvironment.fakeChip) == nil)
        #expect(output.lines.first?.contains("% of peak") == true)
    }

    @Test func storedCalibrationIsReused() async throws {
        let errors = OutputRecorder()
        let url = URL.temporaryCalibrationFile()
        let store = try Self.store(url, [.cpu: .peaks(1e12, clusters: ["E": 1e12]), .gpu: .peaks(1e12), .ane: .peaks(1e12)])

        try await Self.run(["--count", "1"], in: .fake(output: OutputRecorder(), errors: errors, calibrationURL: url))

        #expect(errors.lines.isEmpty)
        #expect(store.calibration(of: .cpu, on: CommandEnvironment.fakeChip)?.peakPowerWatts == 1e12)
    }

    @Test func higherPowerRaisesStoredPeaks() async throws {
        let url = URL.temporaryCalibrationFile()
        let store = try Self.store(url, [.cpu: .peaks(1e-6, clusters: ["E": 1e-6])])

        try await Self.run(["--count", "1", "--cpu"], in: .fake(output: OutputRecorder(), calibrationURL: url))

        let calibration = try #require(store.calibration(of: .cpu, on: CommandEnvironment.fakeChip))
        #expect(try #require(calibration.peakPowerWatts) > 1e-6)
        #expect(try #require(calibration.clusterPeakPowerWatts["E"]) > 1e-6)
        #expect(calibration.clusterPeakPowerWatts["P"] == nil)
    }

    @Test func failedCalibrationIsStoredAndNotRepeated() async throws {
        let output = OutputRecorder()
        let errors = OutputRecorder()
        let url = URL.temporaryCalibrationFile()

        try await Self.run(["--count", "1", "--ane"], in: .fake(output: output, errors: errors, calibrationURL: url, loadFails: true))

        #expect(errors.lines.last?.hasSuffix("Run `sysq calibrate --ane` to try again.") == true)
        #expect(output.lines.first?.contains("% of peak") == false)
        let entry = try #require(CalibrationStore(url: url).calibration(of: .ane, on: CommandEnvironment.fakeChip))
        #expect(entry.peakPowerWatts == nil)

        let secondErrors = OutputRecorder()
        try await Self.run(["--count", "1", "--ane"], in: .fake(output: OutputRecorder(), errors: secondErrors, calibrationURL: url))

        #expect(secondErrors.lines.isEmpty)
        #expect(CalibrationStore(url: url).calibration(of: .ane, on: CommandEnvironment.fakeChip)?.peakPowerWatts == nil)
    }

    @Test func unsavableCalibrationWarns() async throws {
        let errors = OutputRecorder()

        try await Self.run(["--count", "1", "--ane"], in: .fake(output: OutputRecorder(), errors: errors, calibrationURL: try .unwritableCalibrationFile()))

        #expect(errors.lines.contains { $0.hasPrefix("Could not save the ANE calibration") })
    }
}
