import Foundation
import SysqCore

@testable import sysq

extension CommandEnvironment {
    static let fakeChip = "Test Chip"

    /// An environment with fakes, 1 ms sampling and 5 ms calibration, writing into `output` and `errors`. The calibration
    /// file defaults to a fresh path that does not exist yet, so the first `monitor` run calibrates.
    static func fake(
        output: OutputRecorder,
        errors: OutputRecorder = OutputRecorder(),
        calibrationURL: URL = .temporaryCalibrationFile(),
        ioReport: @escaping @Sendable () -> any IOReportAPI = { return FakeIOReport.underLoad() },
        loadFails: Bool = false,
        loginShell: String? = "/bin/zsh"
    ) -> CommandEnvironment {
        return CommandEnvironment(
            makeIOReportAPI: ioReport,
            makeLoadGenerator: { _ in return FakeLoadGenerator(fails: loadFails) },
            chipName: { return Self.fakeChip },
            loginShell: { return loginShell },
            calibrationURL: calibrationURL,
            calibrationDuration: .milliseconds(5),
            sampleInterval: .milliseconds(1),
            write: output.write,
            writeError: errors.write
        )
    }
}

extension URL {
    /// A calibration file path in a new temporary directory that does not exist yet.
    static func temporaryCalibrationFile() -> URL {
        return FileManager.default.temporaryDirectory.appending(path: "sysq-tests-\(UUID().uuidString)/calibration.json")
    }

    /// A calibration file path whose parent is a regular file, so saving always fails.
    static func unwritableCalibrationFile() throws -> URL {
        let blocker = FileManager.default.temporaryDirectory.appending(path: "sysq-tests-\(UUID().uuidString)")
        try Data().write(to: blocker)
        return blocker.appending(path: "calibration.json")
    }
}

extension ProcessorCalibration {
    /// A calibration with the given peaks, dated now.
    static func peaks(_ total: Double, clusters: [String: Double] = [:]) -> ProcessorCalibration {
        return ProcessorCalibration(peakPowerWatts: total, clusterPeakPowerWatts: clusters, updatedAt: Date())
    }
}
