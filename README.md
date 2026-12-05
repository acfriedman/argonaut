# Argonaut

A keyboard launcher for macOS whose phrases live in a text file you keep in git. Press a hotkey, type
`ff te china trade`, press Return, and Firefox opens The Economist's search for "china trade". Verbs (`ff`)
say how to open, targets (`te`) say what, and any verb combines with any target it fits. A team can share
a file of its own.

The language, the CLI, and the menu bar panel work; sharing a team's file is next. [The spec](docs/Spec.md)
describes the language and where it's going.

## Try it

```bash
make install
```

That builds `Argonaut.app`, puts it in `~/Applications`, and starts it; turn on Settings → Open at login
to keep it in the menu bar after a restart. `make run` runs it from the build folder instead, and
`make help` lists the rest. The first launch writes a starter file to `~/.config/argonaut/argonaut.toml`. Press ⌥Space, type
`go te`, and press Return. Save the file and the panel picks up the change. From a terminal:

```bash
swift run argonaut check
swift run argonaut resolve go te china trade
```

## Development

Enable the commit hook once per clone:

```bash
git config core.hooksPath .githooks
```

It reorders with SwiftStepdown and formats with SwiftFormat, then lints with SwiftLint and SwiftLucid,
and checks with SwiftWhy that the branch's story, at `.swiftwhy/changes/<branch>.md`, gives a reason for
every change. SwiftLint and SwiftFormat come from Homebrew; SwiftLucid, SwiftStepdown and SwiftWhy are
pinned in `BuildTools`. `make lint` runs the same checks over every file.

## License

Copyright 2026 Andrew C. Friedman. Licensed under the [MIT License](LICENSE).
