import ArgumentParser
import Testing

@testable import sysq

struct GroupCompletionTests {
    private static func completions(prefix: String, shell: CompletionShell?) -> [String] {
        return CommandEnvironment.$current.withValue(
            .fake(output: OutputRecorder(), ioReport: { return FakeIOReport.groups(named: ["Energy Model", "Event Log", "Interface en0 Peer 00:00"]) })
        ) {
            return Dump.groupCompletions(prefix: prefix, shell: shell)
        }
    }

    @Test func fishAndUnknownShellsGetPlainNames() {
        #expect(Self.completions(prefix: "E", shell: .fish) == ["Energy Model", "Event Log"])
        #expect(Self.completions(prefix: "En", shell: nil) == ["Energy Model"])
    }

    @Test func zshEscapesColons() {
        #expect(Self.completions(prefix: "Int", shell: .zsh) == [#"Interface en0 Peer 00\:00"#])
    }

    @Test func bashDoubleEscapesSpaces() {
        #expect(Self.completions(prefix: "Ene", shell: .bash) == [#"Energy\\ Model"#])
    }

    @Test func typedBackslashesAreIgnored() {
        #expect(Self.completions(prefix: #"Energy\ M"#, shell: nil) == ["Energy Model"])
    }

    @Test func shellRequestRunsTheCompletion() throws {
        let arguments = ["---completion", "dump", "--", "--group", "2", "1", "sysq", "dump", "E"]
        let error = try #require(
            #expect(throws: (any Error).self) {
                try CommandEnvironment.$current.withValue(.fake(output: OutputRecorder())) {
                    try Sysq.parseAsRoot(arguments)
                }
            })

        #expect(Sysq.fullMessage(for: error).contains("Energy Model"))
    }
}
