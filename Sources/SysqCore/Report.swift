import Foundation

/// One line of `sysq` output: every selected processor for one report interval.
///
/// The `--json` output is one encoded report per line; remote mode decodes the same type. Processors that were not
/// selected are left out of the JSON.
public struct Report: Sendable, Codable, Equatable {
    /// Bumped whenever the JSON shape changes incompatibly. Version 2 replaced the single `ane` object with `cpu`, `gpu` and `ane`.
    public static let currentSchemaVersion = 2

    public let schemaVersion: Int
    public let timestamp: Date
    public let cpu: ProcessorReport?
    public let gpu: ProcessorReport?
    public let ane: ProcessorReport?

    public init(timestamp: Date, processors: [Processor: ProcessorReport]) {
        self.schemaVersion = Self.currentSchemaVersion
        self.timestamp = timestamp
        self.cpu = processors[.cpu]
        self.gpu = processors[.gpu]
        self.ane = processors[.ane]
    }

    /// The selected processors' reports in display order.
    public var processors: [(processor: Processor, report: ProcessorReport)] {
        let reports = [(Processor.cpu, self.cpu), (Processor.gpu, self.gpu), (Processor.ane, self.ane)]
        return reports.compactMap { processor, report in
            return report.map { (processor, $0) }
        }
    }

    /// The encoder for the `--json` line format: single-line output, ISO 8601 timestamps.
    public static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    /// The decoder matching ``makeEncoder()``.
    public static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
