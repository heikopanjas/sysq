import ArgumentParser
import SysqCore

/// Keeps the Neural Engine busy, for checking the ANE metric under load.
struct ANELoad: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "ane-load", abstract: "Generate sustained Neural Engine load with Vision image classification.")

    @Option(help: "How long to run, in seconds.")
    var seconds = 30

    func validate() throws {
        guard self.seconds > 0 else {
            throw ValidationError("--seconds must be positive.")
        }
    }

    func run() throws {
        let environment = CommandEnvironment.current
        environment.write("Running Vision classification on the Neural Engine for \(self.seconds) s...")
        let iterations = try ANELoadGenerator(classifier: environment.makeImageClassifier()).run(for: .seconds(self.seconds))
        environment.write("\(iterations) requests, \(iterations / self.seconds) per second")
    }
}
