import ArgumentParser
import Foundation
import SysqCore
import Testing

@testable import sysq

struct CalibrateTests {
    private static func run(_ arguments: [String], in environment: CommandEnvironment) async throws {
        let command = try Calibrate.parse(arguments)
        try await CommandEnvironment.$current.withValue(environment) {
            try await command.run()
        }
    }

    @Test func calibratesEveryProcessorByDefault() async throws {
        let output = OutputRecorder()
        let url = URL.temporaryCalibrationFile()

        try await Self.run([], in: .fake(output: output, calibrationURL: url))

        let store = CalibrationStore(url: url)
        for processor in Processor.allCases {
            #expect(store.calibration(of: processor, on: CommandEnvironment.fakeChip)?.peakPowerWatts != nil)
        }
        #expect(output.lines.filter { $0.contains(" peak power: ") }.count == 3)
    }

    @Test func replacesUnavailableEntry() async throws {
        let url = URL.temporaryCalibrationFile()
        let store = CalibrationStore(url: url)
        try store.save(.unavailable(at: Date()), of: .ane, on: CommandEnvironment.fakeChip)

        try await Self.run(["--ane"], in: .fake(output: OutputRecorder(), calibrationURL: url))

        #expect(store.calibration(of: .ane, on: CommandEnvironment.fakeChip)?.peakPowerWatts != nil)
    }

    @Test func failureKeepsStoredPeakAndExitsWithError() async throws {
        let errors = OutputRecorder()
        let url = URL.temporaryCalibrationFile()
        let store = CalibrationStore(url: url)
        try store.save(.peaks(2), of: .ane, on: CommandEnvironment.fakeChip)

        await #expect(throws: ExitCode.failure) {
            try await Self.run(["--ane"], in: .fake(output: OutputRecorder(), errors: errors, calibrationURL: url, ioReport: { return FakeIOReport.withoutEnergy() }))
        }

        #expect(errors.lines == ["ANE calibration failed: powerUnavailable"])
        #expect(store.calibration(of: .ane, on: CommandEnvironment.fakeChip)?.peakPowerWatts == 2)
    }
}
