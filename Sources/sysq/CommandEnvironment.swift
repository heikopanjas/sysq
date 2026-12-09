import Foundation
import SysqCore

/// Everything the subcommands talk to outside the process. Tests swap in fakes with `$current.withValue`.
struct CommandEnvironment: Sendable {
    /// IOReport, the real load generators, this Mac's chip, the calibration file in Application Support, 250 ms sampling,
    /// stdout and stderr.
    static let live = CommandEnvironment(
        makeIOReportAPI: { return LiveIOReport() },
        makeLoadGenerator: { processor in return processor.makeLoadGenerator() },
        chipName: { return SystemInfo.chipName() },
        loginShell: { return ProcessInfo.processInfo.environment["SHELL"] },
        calibrationURL: URL.applicationSupportDirectory.appending(path: "sysq/calibration.json"),
        calibrationDuration: .seconds(10),
        sampleInterval: .milliseconds(250),
        write: { line in FileHandle.standardOutput.write(Data((line + "\n").utf8)) },
        writeError: { line in FileHandle.standardError.write(Data((line + "\n").utf8)) }
    )

    @TaskLocal static var current = CommandEnvironment.live

    let makeIOReportAPI: @Sendable () -> any IOReportAPI
    let makeLoadGenerator: @Sendable (Processor) -> any LoadGenerator
    let chipName: @Sendable () -> String

    /// The path of the user's login shell (`$SHELL`), if set.
    let loginShell: @Sendable () -> String?

    /// Where the per-chip calibration is stored.
    let calibrationURL: URL

    /// How long calibration loads each processor.
    let calibrationDuration: Duration

    /// Time between two IOReport samples in `monitor` and calibration; four samples make one `monitor` line.
    let sampleInterval: Duration

    /// Writes one line of output. The live version writes through `FileHandle`, so each line goes out immediately, also into a pipe.
    let write: @Sendable (String) -> Void

    /// Writes one line of progress or warning text to standard error, keeping standard output clean for `--json`.
    let writeError: @Sendable (String) -> Void

    var calibrationStore: CalibrationStore {
        return CalibrationStore(url: self.calibrationURL)
    }

    /// The calibrator that loads `processor` and samples its power.
    func calibrator(for processor: Processor) -> PowerCalibrator {
        let makeLoadGenerator = self.makeLoadGenerator
        return PowerCalibrator(
            makeIOReportAPI: self.makeIOReportAPI,
            sampler: processor.makeSampler(aneStrategy: .maximum),
            makeLoadGenerator: { return makeLoadGenerator(processor) },
            duration: self.calibrationDuration,
            sampleInterval: self.sampleInterval
        )
    }
}
