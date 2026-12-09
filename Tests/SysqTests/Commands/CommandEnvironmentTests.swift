import SysqCore
import Testing

@testable import sysq

struct CommandEnvironmentTests {
    @Test func liveEnvironmentUsesRealDependencies() {
        let live = CommandEnvironment.live

        #expect(live.makeIOReportAPI() is LiveIOReport)
        #expect(live.makeImageClassifier() is VisionImageClassifier)
        #expect(live.sampleInterval == .milliseconds(250))
    }

    @Test func liveWriteGoesToStandardOutput() {
        CommandEnvironment.live.write("sysq: CommandEnvironmentTests live write check")
    }
}
