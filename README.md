# Shorthand

A keyboard launcher for macOS whose phrases live in a text file you keep in git. Press a hotkey, type
`ff te china trade`, press Return, and Firefox opens The Economist's search for "china trade". Verbs (`ff`)
say how to open, targets (`te`) say what, and any verb combines with any target it fits. A team can share
a file of its own.

The language, the CLI, and the menu bar panel work; sharing a team's file is next. [The spec](docs/Spec.md)
describes the language and where it's going.

## Try it

```bash
swift run ShorthandApp
```

The first launch writes a starter file to `~/.config/shorthand/shorthand.toml`. Press ⌥Space, type
`go te`, and press Return. Save the file and the panel picks up the change. From a terminal:

```bash
swift run shorthand check
swift run shorthand resolve go te china trade
```

## Development

Enable the commit hook once per clone:

```bash
git config core.hooksPath .githooks
```

It reorders with SwiftStepdown and formats with SwiftFormat, then lints with SwiftLint and SwiftLucid.
SwiftLint and SwiftFormat come from Homebrew; SwiftLucid and SwiftStepdown are pinned in `BuildTools`.
