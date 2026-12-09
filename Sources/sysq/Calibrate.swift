import ArgumentParser
import Foundation
import SysqCore

/// Measures the selected processors' peak power and stores it, replacing earlier entries.
struct Calibrate: AsyncParsableCommand {
    static let configuration = CommandConfiguration(abstract: "Measure and store this chip's peak CPU, GPU and ANE power (10 s of full load each).", helpNames: [])

    @OptionGroup var help: SubcommandHelp

    @OptionGroup var selection: ProcessorSelection

    func validate() throws {
        try self.help.check(self)
    }

    func run() async throws {
        let environment = CommandEnvironment.current
        let chip = environment.chipName()
        var failed = false
        for processor in self.selection.processors {
            environment.write("Calibrating \(processor.label) peak power for \(chip): loading the \(processor.label) for \(environment.calibrationDuration)...")
            do {
                let calibration = try await environment.calibrator(for: processor).measure(at: Date())
                try environment.calibrationStore.save(calibration, of: processor, on: chip)
                environment.write("\(processor.label) peak power: \(calibration.summary)")
            }
            catch {
                // A failure leaves the stored entry unchanged, so a good earlier peak is kept.
                environment.writeError("\(processor.label) calibration failed: \(error)")
                failed = true
            }
        }

        if failed == true {
            throw ExitCode.failure
        }
    }
}
