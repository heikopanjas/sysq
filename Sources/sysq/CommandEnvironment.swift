import Foundation
import SysqCore

/// Everything the subcommands talk to outside the process. Tests swap in fakes with `$current.withValue`.
struct CommandEnvironment: Sendable {
    /// IOReport, Vision, 250 ms sampling and standard output.
    static let live = CommandEnvironment(
        makeIOReportAPI: { return LiveIOReport() },
        makeImageClassifier: { return VisionImageClassifier() },
        sampleInterval: .milliseconds(250),
        write: { line in FileHandle.standardOutput.write(Data((line + "\n").utf8)) }
    )

    @TaskLocal static var current = CommandEnvironment.live

    let makeIOReportAPI: @Sendable () -> any IOReportAPI
    let makeImageClassifier: @Sendable () -> any ImageClassifier

    /// Time between two IOReport samples in `monitor`; four samples make one output line.
    let sampleInterval: Duration

    /// Writes one line. The live version writes through `FileHandle`, so each line goes out immediately, also into a pipe.
    let write: @Sendable (String) -> Void
}
