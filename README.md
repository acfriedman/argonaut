# Shorthand

A keyboard launcher for macOS whose phrases live in a text file you keep in git. Press a hotkey, type
`ff te china trade`, press Return, and Firefox opens The Economist's search for "china trade". Verbs (`ff`)
say how to open, targets (`te`) say what, and any verb combines with any target it fits. A team can share
a file of its own.

Nothing is built yet; [the spec](docs/Spec.md) says what the first versions will be.

## Development

Enable the commit hook once per clone:

```bash
git config core.hooksPath .githooks
```

It reorders with SwiftStepdown and formats with SwiftFormat, then lints with SwiftLint and SwiftLucid.
SwiftLint and SwiftFormat come from Homebrew; SwiftLucid and SwiftStepdown are pinned in `BuildTools`.
