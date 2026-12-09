import ArgumentParser

// Lets `sysq completions` take the shell as an argument and offer zsh, bash and fish as values.
extension CompletionShell: @retroactive ExpressibleByArgument {}
