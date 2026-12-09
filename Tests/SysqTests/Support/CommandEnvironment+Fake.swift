import SysqCore

@testable import sysq

extension CommandEnvironment {
    /// An environment with fakes and a 1 ms sample interval, writing into `output`.
    static func fake(
        output: OutputRecorder,
        ioReport: @escaping @Sendable () -> any IOReportAPI = { return FakeIOReport.aneUnderLoad() },
        classifier: @escaping @Sendable () -> any ImageClassifier = { return FakeImageClassifier.withAllDevices() }
    ) -> CommandEnvironment {
        return CommandEnvironment(makeIOReportAPI: ioReport, makeImageClassifier: classifier, sampleInterval: .milliseconds(1), write: output.write)
    }
}
