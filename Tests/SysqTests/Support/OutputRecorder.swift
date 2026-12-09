import Synchronization

/// Collects the lines a command writes, in place of standard output.
final class OutputRecorder: Sendable {
    private let storage = Mutex<[String]>([])

    var lines: [String] {
        return self.storage.withLock { $0 }
    }

    func write(_ line: String) -> Void {
        self.storage.withLock { $0.append(line) }
    }
}
