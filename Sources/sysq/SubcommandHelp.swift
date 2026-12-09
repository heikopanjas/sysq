import ArgumentParser

/// A hidden `-h`/`--help` flag for subcommands.
///
/// Subcommands turn off ArgumentParser's built-in help names (`helpNames: []`), which ArgumentParser would otherwise list
/// on every subcommand's help page. This flag keeps `sysq <subcommand> --help` working without being listed; only the
/// root help page lists `--help` and `--version`.
struct SubcommandHelp: ParsableArguments {
    @Flag(name: [.customShort("h"), .customLong("help")], help: .hidden)
    var isRequested = false

    /// Shows `command`'s help page and exits when the flag was given. Call it first in the command's `validate()`.
    func check(_ command: any ParsableCommand) throws -> Void {
        if self.isRequested == true {
            throw CleanExit.helpRequest(command)
        }
    }
}
