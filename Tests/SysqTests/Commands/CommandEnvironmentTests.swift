import Foundation
import SysqCore
import Testing

@testable import sysq

struct CommandEnvironmentTests {
    @Test func liveEnvironmentUsesRealDependencies() {
        let live = CommandEnvironment.live

        #expect(live.makeIOReportAPI() is LiveIOReport)
        #expect(live.makeLoadGenerator(.cpu) is CPULoadGenerator)
        #expect(live.chipName() == SystemInfo.chipName())
        #expect(live.loginShell() == ProcessInfo.processInfo.environment["SHELL"])
        #expect(live.calibrationURL.path.hasSuffix("Application Support/sysq/calibration.json"))
        #expect(live.calibrationDuration == .seconds(10))
        #expect(live.sampleInterval == .milliseconds(250))
    }

    @Test func liveWritersGoToStandardStreams() {
        CommandEnvironment.live.write("sysq: CommandEnvironmentTests live write check")
        CommandEnvironment.live.writeError("sysq: CommandEnvironmentTests live error write check")
    }
}
