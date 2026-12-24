# Argonaut spec

2026-12-06. The first two [milestones](#milestones), the language with its CLI and the panel, are built,
and so are milestone 3's includes with trust, app bundle, and launch at login; an example team repo is next.

## What it is

Argonaut is a keyboard launcher for macOS. Press a hotkey, type `ff te china trade`, press Return, and
Firefox opens The Economist's search for "china trade". Every phrase comes from a plain-text file you keep
in git, and a team can keep a file of its own that everyone includes.

## Why

Spotlight, Raycast and Alfred can each be taught a phrase like that, but the phrases live inside the app:
one Shortcut per verb in Spotlight, one Quicklink per site and browser in Raycast. Argonaut's phrases are a
small language instead. Verbs say how to open something, targets say what to open, and any verb combines
with any target it fits, so ten verbs and fifty sites take sixty entries, not five hundred. Because the
language lives in a file, it is reviewed, diffed, shared and checked in CI like code.

## Principles

1. **The file is the product.** What a phrase does is decided by the config alone. The app's only state
   is a tally of what has run, which orders rows but never changes what a phrase does.
2. **Same keystrokes, same result.** An exact phrase always resolves the same way, so muscle memory holds.
   Fuzzy matching helps you find a phrase; it never changes what an exact one does.
3. **Show before doing, briefly.** The highlighted row names what Return runs, by its target and query, and
   the keys that run it. Where it goes lives in the file, which ⌘E opens.
4. **Shared files can't run code.** A file included from someone else opens web pages only; commands and
   local paths come from files you trust ([Includes and trust](#includes-and-trust)).
5. **Small.** The first versions are the language, the panel, the hotkey and live reload.

## The language

### Phrases

A phrase has up to three parts, separated by spaces:

```
verb  target  query…
ff    te      china trade
```

- **verb**: how to open. `ff` opens in Firefox, `gr` opens a repo on GitHub, `g` searches Google.
- **target**: what to open, from the collection the verb takes. `te` is in `sites`, `api` is in `repos`.
  A verb that takes no collection has no target.
- **query**: the rest, as free text, for verbs and targets that search.

A target typed on its own (`te`) runs its collection's default verb, if it has one.

### The file

The personal file is `~/.config/argonaut/argonaut.toml`, where a dotfiles repo can link it into place;
Settings can point elsewhere, and `$ARGONAUT_CONFIG` overrides both. The app writes a starter file there on
first launch. The top-level `include`, `verbs`, and `aliases` keys are reserved; every other top-level table is a
collection of targets.

It is [TOML](https://toml.io), read by Argonaut's own reader so every key knows its line and column. It
reads the parts a phrases file uses: comments, strings in all four forms, `true` and `false`, arrays,
`[tables]`, and inline tables, which may span lines. Numbers, dates, and `[[arrays of tables]]` are errors.

```toml
include = [
  { path = "~/src/team-argonaut/argonaut.toml" }
]

[verbs.ff]
title   = "Firefox"
takes   = "sites"
open    = "{url}"
query   = "{search}"
with    = "Firefox"
default = true

[verbs.ch]
title = "Chrome"
takes = "sites"
open  = "{url}"
query = "{search}"
with  = "Google Chrome"

[verbs.g]
title = "Google"
query = "https://www.google.com/search?q={q}"

[verbs.gr]
title = "GitHub repo"
takes = "repos"
open  = "https://github.com/{github}"
query = "https://github.com/{github}/search?q={q}"

[verbs.ed]
title = "Edit repo"
takes = "repos"
open  = "{path}"
with  = "Visual Studio Code"

[verbs.src]
title = "Source folder"
open  = "~/src"

[sites]
te = { title = "The Economist", url = "https://www.economist.com", search = "https://www.economist.com/search?q={q}" }
hn = { title = "Hacker News", url = "https://news.ycombinator.com", search = "https://hn.algolia.com/?q={q}" }
yt = { title = "YouTube", url = "https://www.youtube.com", search = "https://www.youtube.com/results?search_query={q}" }

[repos]
api = { title = "API", path = "~/src/api", github = "example/api" }
```

With that file, `ff te`, `ch te`, `te china trade`, `gr api`, `ed api`, `g swift testing` and `src` all
work, and adding a site is one line that every site verb picks up.

### Verbs

| Key | Does |
| --- | --- |
| `title` | the name the panel shows; the key when absent |
| `takes` | the collection whose targets the verb takes; without it, the verb takes no target |
| `open` | what to open without a query: a URL or a path, as a [template](#templates) |
| `query` | what to open with a query, as a template that uses `{q}` |
| `with` | the app that opens it, by name or bundle identifier; without it, the system default. A verb that takes a collection and has `with` opens the app when typed alone, as `ff` opens Firefox |
| `run` | a shell command to run instead of opening anything, as a template; one that uses `{q}` waits for a query; trusted files only |
| `apps` | `true` to open the [installed app](#opening-apps) the query names; its only other key can be `title`; trusted files only |
| `default` | `true` to run this verb for a target typed on its own; at most one per collection |

A verb has `open`, `query` or both, or else `run` or `apps`.

### Targets

A target is a table of string fields. `title` is the name the panel shows; every other field is whatever
its collection's verbs use. Collections have no schema of their own: `argonaut check` reports a target
missing a field that one of its verbs' `open` templates needs.

Verb and target keys are lowercase letters, digits, `-` and `_`. Typed keys match case-insensitively; the
query keeps its case.

### Templates

- `{name}` is the target's field `name`.
- `{q}` is the query, encoded for where it lands: percent-encoded as UTF-8 (unreserved characters kept)
  when the expanded template is a URL with a scheme, as typed when it is a path, and quoted for the shell
  in `run`.
- Fields expand first, then `{q}`, so a field can hold `{q}` itself, as `search` does above.
- A path starting with `~` starts in the home folder. In `run`, fields go in as written, so the shell
  expands `~` itself; only the query is quoted.
- `{{` and `}}` are literal braces.

### Resolving a phrase

1. The first word is matched against verb keys. If the verb takes a collection, the second word is a
   target in it and the rest is the query; otherwise the rest is the query.
2. If the first word is no verb but a target in a collection with a default verb, that verb runs with
   this target, and the rest is the query.
3. With a query, the verb's `query` template is used. If it has none, or the target lacks a field it
   needs, `open` is used, and the panel says the query was left out.
4. Without a query, `open` is used. A verb with only `query` asks for one.

A key that is both a verb and a default verb's target resolves as the verb, and `argonaut check` warns
about it.

### Going through folders

When a verb's `query` is a folder path ending in `/{q}`, such as `~/Repositories/{q}`, each word of the
query goes one level deeper: `repo website scripts` opens `~/Repositories/website/scripts`. A word picks the
item named it, ignoring case, or else the first item, in Finder's order, whose name starts with it, so
`repo web scr` opens the same folder. Several words can name an item with spaces in it, as `my notes` names
`My Notes`. A word that picks nothing, or one after a file, makes the phrase unresolved. A phrase that went
through folders is counted with the names it went through, so `repo web` and `repo website` are one phrase.

In the panel, such a phrase lists what's inside the folder it has reached, filtered by the word being typed,
most used first and then folders before files, and Tab completes the highlighted name, with a space after a folder.

### Opening apps

A verb with `apps = true` opens an installed app by name:

```toml
[verbs.app]
title = "App"
apps  = true
```

The words after the verb pick the app with that whole name, or else the first app, in Finder's order, whose
name starts with the words, or else the first with words in its name that start with the typed words, in
order. So `app visual studio code`, `app vis` and `app code` all open Visual Studio Code. Case and spaces
don't matter to the first two. A phrase that no app matches is unresolved, and one that resolves is counted
with the app's full name.

Apps come from `/Applications`, `~/Applications` and `/System/Applications`, and from the folders directly
inside each, such as `Utilities`; of two apps with the same name, the first in that order wins. Finder is
found too. The other apps in `/System/Library/CoreServices`, such as Spotlight, open by whole name and are
never listed. The panel looks for apps each time it opens, so a new app needs no reload.

In the panel, such a phrase lists the apps the name could be, most used first, and Tab completes the
highlighted name.

### Aliases

An alias is a short key for a whole phrase, under `[aliases]`:

```toml
[aliases]
website = "repo website"
spkg   = "repo Argonaut Package.swift"
```

Typed as a phrase's first word, an alias expands to its phrase, and any words after it follow, so `website
scripts` runs `repo website scripts`. It expands once, so one that starts with an alias doesn't loop. Its
row is named like its phrase and keyed by the alias, and the tally counts it by the alias. An alias can't
take the key of a verb, a target a default verb runs, or another alias.

In the panel, a click on a row's keys, or ⌘S, turns them into a field for the row's shortcut; Return writes
it under `[aliases]` in the phrases file, adding the table at the end when there is none and leaving every
other line as it was, and Escape cancels. A phrase that starts with an alias is written out in full.

### Includes and trust

`include` lists other files, each a table with a `path` and an optional `trust`. A path is absolute,
starts with `~`, or is relative to the folder of the file that includes it, as that file is named, without
following a link to it. Included files may include others; a cycle is an error at the include that closes
it. A file that can't be read is an error at its include, and the rest still loads, so a personal file
works before the team repo is cloned. Every included file is watched for saves, like the personal file.

Included files load first, in order, and the including file last. A later verb with the same key, a later
target with the same collection and key, or a later alias with the same key replaces the earlier one
whole, in the earlier one's place; fields don't merge, so what you see in one place is the whole entry. A
verb can take a collection from another file, and rules that span files, such as one `default` verb per
collection, are checked once every file is merged.

Each file has a trust:

| `trust` | Its verbs and targets may |
| --- | --- |
| `"web"` | open `http` and `https` URLs only, in the default browser or an app `with` names by name or bundle identifier. The default for includes |
| `"full"` | do anything: paths, other URL schemes, apps by path, `run`, `apps`. Always the personal file's trust |

A file can't give more trust than it has, so a `web` file's includes are `web` whatever they ask for, with
a warning at the include.

A resolved action is held to the lowest trust among the files it came from, so a personal `ed` verb
opening a team file's `path` is held to the team file's trust. Opening a path can launch an app or run a
`.command` script, a custom URL scheme can drive another app, and an app named by path could be one
checked into the team repo, so only web URLs are safe to take from a file someone else edits. A phrase
that would do more doesn't resolve, and the panel says which file held it back; a `run` verb in a `web`
file, or one with `apps`, is also a warning when the file loads. Pulling a team repo can't make your machine
run anything.

## The panel

One text field over a list of four rows: the phrase as typed when there is one, and at least three more.
Each row is one line: a title on the leading side, and the phrase that runs it on the trailing side, like
a menu's shortcuts, so a long phrase never moves a title. A phrase's title names the verb when it was
typed, then the target and query, as in `Firefox · GitHub · glacier`; a target typed on its own, which runs
its default verb, is just `GitHub`. Counts, URLs, and notes stay out of the row. A banner under the list
shows errors in the files; warnings stay in the menu and `argonaut check`.

The rows follow the part of the phrase being typed:

- **First word:** verbs, and the targets of collections with a default verb.
- **After a verb that takes a collection:** that collection's targets.
- **After a verb with `apps`:** the installed apps.
- **After the target, or a verb that takes none:** the resolved action, updating with the query.

### Predictions

The app tallies each phrase that runs from the panel, kept on this Mac in
`~/Library/Application Support/Argonaut/usage.json` (or `$ARGONAUT_USAGE`) and never in the phrases
file. The rows lead with the phrases that continue what's typed, most used first:
opened fresh, the four phrases run most; after `ff `, what ran most after `ff`; after `ff gh `, the repos
opened most with it. The rows from the vocabulary follow, also ordered by how often they led to a run.

Two rows always stay first, so the same keystrokes always do the same thing: a key typed exactly, and the
phrase as typed once it's past its choices. Return on `ff gh gl` opens `gl`, even if `ff gh glacier` is the
row below it.

Phrases that differ only in case count as one, under the spelling used last. After the vocabulary's own
matches come phrases with a word that starts with each typed word, in order, so `webs` finds `ff gh
website` and `term` finds `app Terminal`. Rows that only have the typed letters scattered through them
come after those.

Of rows that go to the same page, folder, or command, only the highest is listed, whichever app opens it,
so `gh website` doesn't sit under `ff gh website`. A query a phrase left out, such as one typed after
a verb that doesn't search, isn't counted, so a misfire is never offered back.

A word matches keys and titles, best first: an exact key, then a key prefix, then a prefix of a word in
the title (`eco` finds The Economist), then the word's letters in order anywhere in a key or title. Use
outranks how well a word matched, after an exact key; ties keep file order, so the file's author sets it.

| Key | Does |
| --- | --- |
| Return | runs the highlighted row; on a verb that takes a collection and has no app, completes it like Tab |
| Tab | completes the highlighted row's key and adds a space |
| ↑ ↓ | moves the highlight |
| Esc | clears the text, then closes the panel |
| ⌘E | opens the file that defines the highlighted row |
| ⌘S | gives the highlighted row a shortcut, as a click on its keys does |

The panel closes after running a phrase, on Esc, or when it loses focus, and opens empty, in the middle of
the screen the pointer is on; its top edge stays put as rows come and go. It is created once and shown
and hidden after that, so it appears on the hotkey's frame. Matching runs on every
keystroke; a vocabulary of hundreds of entries needs no indexing.

## Problems

Argonaut watches every file it loaded and reloads on save. A file that doesn't parse keeps its last
version that did, so a typo never empties the vocabulary. A bad entry (an unknown key, a verb that takes a
collection nobody defines, a key with spaces) is left out and the rest loads. Every problem names its
file, line and column, shows in the panel's banner, and marks the menu bar icon. Unknown keys are errors,
so a misspelled key can't quietly do nothing.

## The app

- A SwiftUI `App` with a `MenuBarExtra` (open the panel, edit the file, reload, problems, settings, quit)
  and a `Settings` scene (hotkey, file path, launch at login). No Dock icon: the app runs as an accessory.
- The panel is an `NSPanel` that floats, joins every Space, and takes the keyboard without activating the
  app, so focus returns to where it was when it closes. It hosts SwiftUI through `NSHostingView`, since a
  SwiftUI window can't be a non-activating panel. The phrase field is an `NSTextField`, so the arrow keys,
  Tab, Return, and Escape reach the panel before the field editor acts on them. Those and the hotkey are
  the app's only AppKit and Carbon.
- The hotkey goes through Carbon's `RegisterEventHotKey`, which needs no Accessibility permission. It
  defaults to ⌥Space, and Settings offers ⌘Space (once Spotlight's shortcut is off), ⌃⌥Space, ⇧⌘Space, and
  Hyper-Space; a recorder for any key can come later. ⌘Space belongs to Spotlight unless you turn that off
  in System Settings.
- `NSWorkspace` opens URLs and paths in the named app. `run` commands go through a login `zsh`, so they
  see your `PATH`; one that fails marks the menu bar icon with its output under Problems.
- Launch at login uses `SMAppService`, which needs an app bundle ([Building](#building)). Settings shows
  the switch turned off, with the reason, when the app runs unbundled from `swift run`.

## The CLI

`argonaut` is built from the same modules as the app.

| Command | Does |
| --- | --- |
| `argonaut check [file]` | loads a file and its includes and prints problems in compiler format; exits non-zero on errors |
| `argonaut resolve <phrase…>` | prints what a phrase opens, without opening it |
| `argonaut run <phrase…>` | opens it, so the same phrases work in a terminal and in scripts |
| `argonaut list [verb]` | prints the verbs, or the targets or apps a verb opens |

`check` is what a team repo runs in CI and in its hooks. `run` also keeps Spotlight open as an entry
point: one Shortcut with a Quick Key that passes its text to `argonaut run` covers every verb.

## Sharing

A team keeps a repo with its own `argonaut.toml` of dashboards, services, runbooks and repos on GitHub,
and runs `argonaut check` on it in CI. Each person includes it from their personal file and adds or
overrides entries there. Paths differ from machine to machine, so team files keep to URLs, and local
checkouts belong in personal files.

## Architecture

A SwiftPM package in the Swift 6 language mode, for macOS 14 and later. Each module depends only on the
ones above it, and each has a `README.md` as its page:

| Module | Holds |
| --- | --- |
| `ArgonautConfig` | reads the files and their includes into a `Vocabulary` of verbs and targets, with each one's trust and the problems found |
| `ArgonautMatch` | turns typed text and a `Vocabulary` into ranked `Candidate`s, each carrying the `Action` it resolves to; no AppKit |
| `ArgonautLaunch` | performs an `Action`: opens a URL or path in an app, or runs a command |
| `ArgonautApp` | the SwiftUI app: menu bar, panel, hotkey, settings, file watching |
| `argonaut` | the CLI |
| `ArgonautTests` | Swift Testing; the language is tested without any UI |

`ArgonautConfig` reads TOML itself, so every problem has a line and column and the package has no
dependencies.

### Building

`make run` (`swift run ArgonautApp`) while developing, and `make install` to use it day to day.
`ARGONAUT_SNAPSHOT=<png>` makes the app write the panel to a PNG and quit, after typing `ARGONAUT_TYPE`
and moving down `ARGONAUT_DOWN` rows, so the panel can be reviewed from a script; a snapshot doesn't take
the keyboard or register the hotkey.

`make app` wraps a release build in `build/Argonaut.app` with `Support/Info.plist` (`LSUIElement`, bundle
identifier `io.github.acfriedman.Argonaut`, the version from `VERSION` and a build number from the commit
count) and signs it with the keychain's first code-signing identity and the hardened runtime, or ad hoc
when there is none. A stable identity keeps the login item across rebuilds. `make install` copies it to
`~/Applications` and restarts it, moving settings saved by the unbundled app to the bundle's identifier
once.

Releasing it to others still needs: a Developer ID signature and notarization, so Gatekeeper opens it
without a warning; a universal (arm64 and x86_64) build; an icon; and a way to get it, such as a zipped app
on a release page or a Homebrew cask.

## Tooling

- **SwiftLint and SwiftFormat** (`.swiftlint.yml`, `.swiftformat`) keep their defaults on purpose, with
  120 columns, no trailing commas, and doc-comment shape rules.
- **SwiftLucid** 0.2.0, pinned in `BuildTools`, lints every doc comment and module page. With no
  `.swiftlucid.json`, every rule is an error and internal declarations owe docs.
- **SwiftStepdown** 0.1.1, pinned in `BuildTools`, puts helpers below their callers, moving internal
  declarations too (`.swiftstepdown.json`), which suits app code.
- **SwiftWhy** 0.1.0, pinned in `BuildTools`, holds each branch to a story at
  `.swiftwhy/changes/<branch>.md` that gives a reason for every declaration the branch changed.
- **`.githooks/pre-commit`** runs all five on each commit: the formatters fix the staged Swift files, then
  SwiftLint blocks on errors, SwiftLucid on doc problems, and SwiftWhy on changes the story gives no
  reason for. `make lint` runs the checks over every file. Enable it once per clone with
  `git config core.hooksPath .githooks`.

## Milestones

1. **The language and the CLI** (built). `ArgonautConfig`, `ArgonautMatch`, `ArgonautLaunch` and the
   four commands, with tests, so the language gets real use from a terminal before any UI exists.
2. **The panel** (built). The menu bar app, hotkey, panel with matching and preview, live reload and
   problems.
3. **Sharing.** Includes with trust (built), an example team repo that runs `argonaut check` in CI, the
   app bundle (built), and launch at login (built).

## Later, maybe

- Bundles: one key that opens several things (`morning`).
- Alternate actions on ⌘Return, such as copying the URL.
- Verbs that show only while certain apps are frontmost.
- Personal variables a team file can use in paths (`{repos}/api`), so team files can name local checkouts.
- A sequence mode that runs keys as you press them, without typing a phrase.
