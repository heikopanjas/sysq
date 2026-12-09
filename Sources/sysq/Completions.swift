import ArgumentParser
import Foundation

/// Prints the shell completion script, a friendlier front for ArgumentParser's hidden `--generate-completion-script`.
struct Completions: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Print the shell completion script for zsh, bash or fish.",
        discussion: """
            Save the script where your shell loads completions, for example:

              zsh:   sysq completions zsh > ~/.zfunc/_sysq
                     (with fpath=(~/.zfunc $fpath) before compinit in ~/.zshrc)
              bash:  sysq completions bash > "$(brew --prefix)/etc/bash_completion.d/sysq"
              fish:  sysq completions fish > ~/.config/fish/completions/sysq.fish

            Then start a new shell.
            """,
        helpNames: []
    )

    @OptionGroup var help: SubcommandHelp

    @Argument(help: "zsh, bash or fish. Default: your login shell ($SHELL).")
    var shell: CompletionShell?

    func validate() throws {
        try self.help.check(self)
    }

    func run() throws {
        let environment = CommandEnvironment.current
        guard let shell = self.shell ?? Self.loginShell(in: environment) else {
            throw ValidationError("Can't tell which shell to use from $SHELL; name it: sysq completions zsh, bash or fish.")
        }

        environment.write(Sysq.completionScript(for: shell))
    }

    private static func loginShell(in environment: CommandEnvironment) -> CompletionShell? {
        return environment.loginShell().flatMap { CompletionShell(rawValue: URL(filePath: $0).lastPathComponent) }
    }
}
