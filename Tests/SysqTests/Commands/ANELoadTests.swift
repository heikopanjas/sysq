import CoreML
import SysqCore
import Testing

@testable import sysq

struct ANELoadTests {
    @Test func reportsRequestsPerSecond() throws {
        let output = OutputRecorder()
        let command = try ANELoad.parse(["--seconds", "1"])

        try CommandEnvironment.$current.withValue(.fake(output: output)) {
            try command.run()
        }

        #expect(output.lines.count == 2)
        #expect(output.lines.last?.hasSuffix("per second") == true)
    }

    @Test func failsWithoutNeuralEngine() throws {
        let output = OutputRecorder()
        let command = try ANELoad.parse(["--seconds", "1"])

        #expect(throws: ANELoadError.noNeuralEngine) {
            try CommandEnvironment.$current.withValue(.fake(output: output, classifier: { return FakeImageClassifier(devices: [:]) })) {
                try command.run()
            }
        }
    }
}
