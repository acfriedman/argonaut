# Argonaut

A keyboard launcher for macOS whose phrases live in a text file you keep in git. Press ⌥Space, type
`ff te china trade`, press Return, and Firefox opens The Economist's search for "china trade".

## Why

Spotlight, Raycast and Alfred can each learn a phrase like `ff te china trade`, but the phrase lives
inside the launcher, one entry at a time: a Quicklink for every site in every browser. Argonaut's phrases
are a small language instead.

- **Verbs times targets.** A verb (`ff`) says how to open something, and a target (`te`) says what to
  open. Any verb combines with any target the verb fits, so ten verbs and fifty sites take sixty entries,
  not five hundred.
- **A file, not settings.** The phrases file is plain TOML, so the file is reviewed, diffed, shared and
  checked in CI like code. Save the file and the panel picks up the change.
- **Same keystrokes, same result.** An exact phrase always opens the same thing. Fuzzy matching helps you
  find a phrase but never changes what an exact phrase does.
- **No permissions to grant.** The hotkey needs no Accessibility access, and the panel hands the keyboard
  back to the app you were in.

## A phrases file

```toml
[verbs.ff]
title = "Firefox"
takes = "sites"
open  = "{url}"
query = "{search}"
with  = "Firefox"

[verbs.go]
title   = "Open"
takes   = "sites"
open    = "{url}"
query   = "{search}"
default = true  # so a site typed alone, like `gh`, opens in the default browser

[verbs.repo]
title = "Repositories"
open  = "~/Repositories"
query = "~/Repositories/{q}"

[verbs.app]
title = "App"
apps  = true

[sites]
gh = { title = "GitHub", url = "https://github.com", search = "https://github.com/search?q={q}" }
te = { title = "The Economist", url = "https://www.economist.com", search = "https://www.economist.com/search?q={q}" }

[aliases]
web = "repo website"
```

With that file:

| Type, then Return | Opens |
| --- | --- |
| `ff te china trade` | The Economist's search for "china trade", in Firefox |
| `gh` | GitHub in the default browser, since `go` is the default verb for sites |
| `go gh swiftui` | GitHub's search for "swiftui" |
| `ff` | Firefox |
| `repo web scr` | `~/Repositories/website/scripts`: each word goes one folder deeper, and a word can be the start of a name |
| `app code` | Visual Studio Code: `apps = true` finds an installed app by its name, or the start of any word in the name |
| `web scripts` | the same folder, since the alias `web` stands for `repo website` |

[The spec](docs/Spec.md) covers every key, the templates, and how a phrase resolves.

## Sharing with a team

A team keeps its own phrases file in a repo, and each person includes it at the top of a personal file:

```toml
include = [{ path = "~/src/team-argonaut/argonaut.toml" }]
```

The team's verbs and targets load first, and a personal entry with the same key replaces the team's. An
included file can open `http` and `https` URLs only, so pulling the team repo can't make your Mac open a
local file or run a command; add `trust = "full"` to an include you trust as much as your own file.

## The panel

- **Rows predict.** Argonaut tallies the phrases you run, on your Mac only, and lists first the most-used
  phrases that continue what you typed.
- **Tab completes** the highlighted row, folder and app names included.
- **⌘S saves an alias.** The highlighted row's phrase gets a short key, written into the phrases file.
- **⌘E opens the phrases file.**
- **A typo never empties the file.** A file that doesn't parse keeps the last version that did, a bad
  entry is left out while the rest loads, and a banner under the rows names each problem's line and column.

## Get started

Argonaut needs macOS 14 or later and Swift 6 (Xcode 16 or later). Releases are source
only, so build Argonaut yourself:

```bash
git clone https://github.com/acfriedman/argonaut.git
cd argonaut
make install
```

`make install` builds `Argonaut.app`, signs the app with the first code-signing identity in your keychain
(or ad hoc, for your Mac only, when the keychain has none), copies the app into `~/Applications`, and
starts the app. The first launch writes a starter phrases file to `~/.config/argonaut/argonaut.toml`.

1. Press ⌥Space, type `te`, and press Return. The Economist opens.
2. Press ⌥Space, then ⌘E, and add a site or a verb to the phrases file.
3. Turn on Settings → Open at login to keep Argonaut in the menu bar after a restart. Settings also
   changes the hotkey and where the phrases file lives.

`make help` lists the other targets.

## The command line

The `argonaut` command is built from the same code as the app, so the same phrases work in a terminal and
in scripts. From the checkout, run a command with `swift run argonaut check`.

| Command | Does |
| --- | --- |
| `argonaut check [file]` | prints the file's problems in compiler format, and exits non-zero on errors, so CI can hold a shared file to the rules |
| `argonaut resolve <phrase…>` | prints what a phrase opens, without opening anything |
| `argonaut run <phrase…>` | opens what a phrase resolves to |
| `argonaut list [verb]` | prints the verbs, or the targets or apps one verb opens |

## Status

Argonaut is in daily use, and its releases are source only for now. A team can keep dashboards, services and runbooks in a
team phrases file and check it in CI, and each person includes the team file from a personal file. An
included file opens web pages only unless you give it full trust; commands and local paths come from files
you trust. An example team repo comes next.

## Development

Enable the commit hook once per clone:

```bash
git config core.hooksPath .githooks
```

The hook orders declarations with SwiftStepdown, formats with SwiftFormat, lints with SwiftLint and
SwiftLucid, and checks with SwiftWhy that the branch's story, at `.swiftwhy/changes/<branch>.md`, gives a
reason for every changed declaration. SwiftLint and SwiftFormat come from Homebrew; SwiftLucid,
SwiftStepdown and SwiftWhy are pinned in `BuildTools`. `make test` runs the tests, and `make lint` runs the
hook's checks over every file.

## License

Copyright 2026 Andrew C. Friedman. Licensed under the [MIT License](LICENSE).
