import Foundation

/// One line of `sysq` output: every metric for one report interval.
///
/// The `--json` output is one encoded report per line; remote mode decodes the same type.
public struct Report: Sendable, Codable, Equatable {
    /// Bumped whenever the JSON shape changes incompatibly.
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public let timestamp: Date
    public let ane: ANEReport

    public init(timestamp: Date, ane: ANEReport) {
        self.schemaVersion = Self.currentSchemaVersion
        self.timestamp = timestamp
        self.ane = ane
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
