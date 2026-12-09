import ArgumentParser
import SysqCore

/// Keeps the selected processors busy at the same time, for checking `monitor` under load.
struct Load: AsyncParsableCommand {
    static let configuration = CommandConfiguration(abstract: "Generate sustained CPU, GPU and ANE load, the same load calibration uses.", helpNames: [])

    @OptionGroup var help: SubcommandHelp

    @OptionGroup var selection: ProcessorSelection

    @Option(help: "How long to run, in seconds.")
    var seconds = 30

    func validate() throws {
        try self.help.check(self)
        guard self.seconds > 0 else {
            throw ValidationError("--seconds must be positive.")
        }
    }

    func run() async throws {
        let environment = CommandEnvironment.current
        let processors = self.selection.processors
        let duration = Duration.seconds(self.seconds)
        environment.write("Loading \(processors.map(\.label).joined(separator: ", ")) for \(self.seconds) s...")

        // Each load runs in its own task, so they all run at once; the generators are created inside the tasks.
        let completed = try await withThrowingTaskGroup(of: (index: Int, processor: Processor, units: Int).self) { group in
            for (index, processor) in processors.enumerated() {
                group.addTask {
                    return (index, processor, try environment.makeLoadGenerator(processor).run(for: duration))
                }
            }

            return try await group.reduce(into: []) { $0.append($1) }
        }

        for result in completed.sorted(by: { $0.index < $1.index }) {
            environment.write("\(result.processor.label): \(result.units) work units, \(result.units / self.seconds) per second")
        }
    }
}
