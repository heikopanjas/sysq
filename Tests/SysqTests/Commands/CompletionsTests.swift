import ArgumentParser
import Testing

@testable import sysq

struct CompletionsTests {
    private static func run(_ arguments: [String], loginShell: String?) throws -> [String] {
        let output = OutputRecorder()
        let command = try Completions.parse(arguments)
        try CommandEnvironment.$current.withValue(.fake(output: output, loginShell: loginShell)) {
            try command.run()
        }

        return output.lines
    }

    @Test(arguments: CompletionShell.allCases)
    func printsScriptForNamedShell(shell: CompletionShell) throws {
        let lines = try Self.run([shell.rawValue], loginShell: nil)

        #expect(lines == [Sysq.completionScript(for: shell)])
    }

    @Test func defaultsToLoginShell() throws {
        #expect(try Self.run([], loginShell: "/opt/homebrew/bin/bash") == [Sysq.completionScript(for: .bash)])
    }

    @Test(arguments: ["/bin/tcsh", nil])
    func unknownLoginShellFails(loginShell: String?) {
        #expect(throws: ValidationError.self) {
            try Self.run([], loginShell: loginShell)
        }
    }

    @Test func rejectsUnsupportedShellName() {
        #expect(throws: (any Error).self) {
            try Completions.parse(["tcsh"])
        }
    }
}
