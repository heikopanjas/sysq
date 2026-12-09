import SysqCore
import Testing

@testable import sysq

struct LoadTests {
    private static func run(_ arguments: [String], in environment: CommandEnvironment) async throws {
        let command = try Load.parse(arguments)
        try await CommandEnvironment.$current.withValue(environment) {
            try await command.run()
        }
    }

    @Test func loadsEveryProcessorByDefault() async throws {
        let output = OutputRecorder()

        try await Self.run(["--seconds", "1"], in: .fake(output: output))

        #expect(
            output.lines == [
                "Loading CPU, GPU, ANE for 1 s...",
                "CPU: 1 work units, 1 per second",
                "GPU: 1 work units, 1 per second",
                "ANE: 1 work units, 1 per second"
            ])
    }

    @Test func loadsOnlySelectedProcessors() async throws {
        let output = OutputRecorder()

        try await Self.run(["--seconds", "1", "--gpu"], in: .fake(output: output))

        #expect(output.lines == ["Loading GPU for 1 s...", "GPU: 1 work units, 1 per second"])
    }

    @Test func loadFailureIsReported() async {
        await #expect(throws: FakeLoadGenerator.Failure()) {
            try await Self.run(["--seconds", "1", "--ane"], in: .fake(output: OutputRecorder(), loadFails: true))
        }
    }
}
