import ArgumentParser
import Foundation
import SysqCore

/// Samples the selected processors four times per line and prints peak values (text) or peak and average (JSON).
///
/// On the first run on a chip it calibrates each selected processor's peak power, and it raises a stored peak whenever it
/// measures more. A failed first calibration is stored too, so it does not run again; `sysq calibrate` retries.
struct Monitor: AsyncParsableCommand {
    static let configuration = CommandConfiguration(abstract: "Show CPU, GPU and ANE load once per second.", helpNames: [])

    private static let samplesPerReport = 4

    @OptionGroup var help: SubcommandHelp

    @OptionGroup var selection: ProcessorSelection

    @Flag(help: "Print one JSON object per line instead of text.")
    var json = false

    @Option(help: "Stop after this many lines. Default: run until interrupted.")
    var count: Int?

    @Option(help: "How to combine the ANE residency channels into one utilization value.")
    var strategy = ANEUtilizationStrategy.maximum

    func validate() throws {
        try self.help.check(self)
        if let count = self.count {
            guard count > 0 else {
                throw ValidationError("--count must be positive.")
            }
        }
    }

    func run() async throws {
        let environment = CommandEnvironment.current
        let chip = environment.chipName()
        let processors = self.selection.processors
        var calibrations = await Self.calibrations(of: processors, on: chip, environment: environment)

        let samplers = processors.map { $0.makeSampler(aneStrategy: self.strategy) }
        var seenGroups = Set<String>()
        let groups = samplers.flatMap(\.groups).filter { seenGroups.insert($0).inserted }
        var poller = try ChannelPoller(subscription: IOReportSubscription(groups: groups, api: environment.makeIOReportAPI()), interval: environment.sampleInterval)
        let encoder = Report.makeEncoder()
        var readings: [Processor: [ProcessorReading]] = [:]
        var samples = 0
        var reportsWritten = 0

        while reportsWritten != self.count {
            let delta = try await poller.next()
            for sampler in samplers {
                readings[sampler.processor, default: []].append(sampler.reading(from: delta.channels, over: delta.interval))
            }
            samples += 1

            if samples == Self.samplesPerReport {
                var reports: [Processor: ProcessorReport] = [:]
                for (processor, processorReadings) in readings {
                    let measured = ProcessorReport(readings: processorReadings)
                    if let raised = calibrations[processor]?.raised(by: measured, at: Date()) {
                        calibrations[processor] = raised
                        Self.save(raised, of: processor, on: chip, environment: environment)
                    }
                    reports[processor] = measured.relative(to: calibrations[processor])
                }

                environment.write(try self.line(for: Report(timestamp: Date(), processors: reports), encoder: encoder))
                readings.removeAll(keepingCapacity: true)
                samples = 0
                reportsWritten += 1
            }
        }
    }

    private func line(for report: Report, encoder: JSONEncoder) throws -> String {
        if self.json == true {
            return String(decoding: try encoder.encode(report), as: UTF8.self)
        }

        return report.textLine()
    }

    /// The stored calibration of each processor, calibrating those without an entry first.
    private static func calibrations(of processors: [Processor], on chip: String, environment: CommandEnvironment) async -> [Processor: ProcessorCalibration] {
        var calibrations: [Processor: ProcessorCalibration] = [:]
        for processor in processors {
            if let stored = environment.calibrationStore.calibration(of: processor, on: chip) {
                calibrations[processor] = stored
                continue
            }

            let calibration = await Self.calibrate(processor, on: chip, environment: environment)
            calibrations[processor] = calibration
            Self.save(calibration, of: processor, on: chip, environment: environment)
        }

        return calibrations
    }

    /// Measures the peak power of `processor`. A failure is returned as an unavailable entry, so it is stored and not repeated.
    private static func calibrate(_ processor: Processor, on chip: String, environment: CommandEnvironment) async -> ProcessorCalibration {
        environment.writeError("Calibrating \(processor.label) peak power for \(chip): loading the \(processor.label) for \(environment.calibrationDuration)...")
        do {
            return try await environment.calibrator(for: processor).measure(at: Date())
        }
        catch {
            environment.writeError(
                "\(processor.label) power calibration failed (\(error)); \(processor.label) power is shown without % of peak. Run `sysq calibrate --\(processor.rawValue)` to try again.")
            return ProcessorCalibration.unavailable(at: Date())
        }
    }

    private static func save(_ calibration: ProcessorCalibration, of processor: Processor, on chip: String, environment: CommandEnvironment) -> Void {
        do {
            try environment.calibrationStore.save(calibration, of: processor, on: chip)
        }
        catch {
            environment.writeError("Could not save the \(processor.label) calibration to \(environment.calibrationURL.path): \(error.localizedDescription)")
        }
    }
}
