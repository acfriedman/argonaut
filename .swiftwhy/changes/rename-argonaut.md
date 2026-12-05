# Rename Shorthand to Argonaut

Shorthand clashed with a well-known product and read like a text expander. Argonaut is a crew sharing one ship, as a team shares one phrases file, and it hides argot, a group's own words. Every module, the CLI, the bundle identifier, the config path and the environment variables take the new name; nothing else changes. Start with the Makefile and ``Vocabulary/standardFile``.

## ArgonautApp

The menu bar app, renamed from ShorthandApp. Its menu, Settings, environment variables and support folder say Argonaut.

Changes ``AppModel``, ``ArgonautApp``, ``AppDelegate``, ``MenuBarLabel``, ``MenuContent``, ``HotKeyChoice``, ``HotKeyError``, ``HotKey``, ``Library``, ``FileWatcher``, ``LoginItem``, ``LauncherPanel``, ``PanelController``, ``PhraseCommand``, ``PanelModel``, ``PanelView``, ``CandidateRow``, ``prose(_:)``, ``PhraseField``, ``PhraseField/Coordinator``, ``SettingsView``, ``Snapshot``.

### ``AppModel``

Moved from ShorthandApp with the rename, unchanged.

### ``ArgonautApp/ArgonautApp/delegate``

Moved with the app type; the delegate itself is unchanged.

### ``ArgonautApp/ArgonautApp/body``

The menu's "Open" and "Quit" items now say Argonaut.

### ``AppDelegate``

Moved from ShorthandApp with the rename, unchanged.

### ``MenuBarLabel``

Moved from ShorthandApp with the rename, unchanged.

### ``MenuContent``

Moved from ShorthandApp with the rename, unchanged.

### ``MenuContent/body``

The menu's items now name Argonaut.

### ``HotKeyChoice``

Moved from ShorthandApp with the rename, unchanged.

### ``HotKeyError``

Moved from ShorthandApp with the rename, unchanged.

### ``HotKey``

Moved from ShorthandApp with the rename, unchanged.

### ``Library``

Moved from ShorthandApp with the rename, unchanged.

### ``Library/chosenFile``

Reads `ARGONAUT_CONFIG`, the environment variable's new name.

### ``Library/usageFile``

Reads `ARGONAUT_USAGE`, and keeps the tally under `Application Support/Argonaut`.

### ``FileWatcher``

Moved from ShorthandApp with the rename, unchanged.

### ``LoginItem``

Moved from ShorthandApp with the rename, unchanged.

### ``LoginItem/isEnabled``

Its doc names Argonaut.

### ``LoginItem/refresh()``

The note asking for approval in System Settings names Argonaut, the name macOS lists.

### ``LauncherPanel``

Moved from ShorthandApp with the rename, unchanged.

### ``PanelController``

Moved from ShorthandApp with the rename, unchanged.

### ``PhraseCommand``

Moved from ShorthandApp with the rename, unchanged.

### ``PanelModel``

Moved from ShorthandApp with the rename, unchanged.

### ``PanelView``

Moved from ShorthandApp with the rename, unchanged.

### ``CandidateRow``

Moved from ShorthandApp with the rename, unchanged.

### ``prose(_:)``

Moved from ShorthandApp with the rename, unchanged.

### ``PhraseField``

Moved from ShorthandApp with the rename, unchanged.

### ``PhraseField/Coordinator``

Moved from ShorthandApp with the rename, unchanged.

### ``SettingsView``

Moved from ShorthandApp with the rename, unchanged.

### ``SettingsView/body``

The hotkey picker reads "Open Argonaut with".

### ``Snapshot``

Moved from ShorthandApp with the rename, unchanged.

### ``Snapshot/requested``

Reads the `ARGONAUT_` variables, renamed with the app.

## ArgonautConfig

The phrases reader, renamed from ShorthandConfig. The standard file moves to `~/.config/argonaut/argonaut.toml`.

Changes ``Vocabulary``, ``isAliasesHeader(_:)``, ``isBareKeyScalar(_:)``, ``simpleEscapes``, ``hasScheme(_:)``, ``encode(_:for:)``, ``percentEncoded(_:)``, ``expandingTilde(_:home:)``, ``isKey(_:)``, ``Location``, ``Problem``, ``Problem/Severity``, ``TOMLReader``, ``Position``, ``TOMLNode``, ``TOMLValue``, ``TOMLEntry``, ``TOMLTable``, ``TOMLTable/Origin``, ``TOMLKey``, ``TOMLError``, ``Template``, ``Template/Part``, ``Template/Placement``, ``TemplateError``, ``Expansion``, ``Alias``, ``Verb``, ``Target``, ``TargetCollection``, ``VocabularyReader``, ``VerbSettings``.

### ``Vocabulary``

Moved from ShorthandConfig with the rename, unchanged.

### ``Vocabulary/starter``

The starter file's comments name Argonaut.

### ``Vocabulary/standardFile``

The standard file is now `~/.config/argonaut/argonaut.toml`.

### ``Vocabulary/defaultFile``

Reads `ARGONAUT_CONFIG`, the environment variable's new name.

### ``isAliasesHeader(_:)``

Moved from ShorthandConfig with the rename, unchanged.

### ``isBareKeyScalar(_:)``

Moved from ShorthandConfig with the rename, unchanged.

### ``simpleEscapes``

Moved from ShorthandConfig with the rename, unchanged.

### ``hasScheme(_:)``

Moved from ShorthandConfig with the rename, unchanged.

### ``encode(_:for:)``

Moved from ShorthandConfig with the rename, unchanged.

### ``percentEncoded(_:)``

Moved from ShorthandConfig with the rename, unchanged.

### ``expandingTilde(_:home:)``

Moved from ShorthandConfig with the rename, unchanged.

### ``isKey(_:)``

Moved from ShorthandConfig with the rename, unchanged.

### ``Location``

Moved from ShorthandConfig with the rename, unchanged.

### ``Problem``

Moved from ShorthandConfig with the rename, unchanged.

### ``Problem/Severity``

Moved from ShorthandConfig with the rename, unchanged.

### ``TOMLReader``

Moved from ShorthandConfig with the rename, unchanged.

### ``TOMLReader/value()``

Its doc says Argonaut instead of the old name.

### ``TOMLReader/bareValue(at:)``

The error for an unreadable value names Argonaut.

### ``Position``

Moved from ShorthandConfig with the rename, unchanged.

### ``TOMLNode``

Moved from ShorthandConfig with the rename, unchanged.

### ``TOMLValue``

Moved from ShorthandConfig with the rename, unchanged.

### ``TOMLEntry``

Moved from ShorthandConfig with the rename, unchanged.

### ``TOMLTable``

Moved from ShorthandConfig with the rename, unchanged.

### ``TOMLTable/Origin``

Moved from ShorthandConfig with the rename, unchanged.

### ``TOMLKey``

Moved from ShorthandConfig with the rename, unchanged.

### ``TOMLError``

Moved from ShorthandConfig with the rename, unchanged.

### ``Template``

Moved from ShorthandConfig with the rename, unchanged.

### ``Template/Part``

Moved from ShorthandConfig with the rename, unchanged.

### ``Template/Placement``

Moved from ShorthandConfig with the rename, unchanged.

### ``TemplateError``

Moved from ShorthandConfig with the rename, unchanged.

### ``Expansion``

Moved from ShorthandConfig with the rename, unchanged.

### ``Alias``

Moved from ShorthandConfig with the rename, unchanged.

### ``Verb``

Moved from ShorthandConfig with the rename, unchanged.

### ``Target``

Moved from ShorthandConfig with the rename, unchanged.

### ``TargetCollection``

Moved from ShorthandConfig with the rename, unchanged.

### ``VocabularyReader``

Moved from ShorthandConfig with the rename, unchanged.

### ``VerbSettings``

Moved from ShorthandConfig with the rename, unchanged.

## ArgonautLaunch

The launcher, renamed from ShorthandLaunch with nothing else changed.

Changes ``LaunchError``, ``Launcher``, ``Finished``.

### ``LaunchError``

Moved from ShorthandLaunch with the rename, unchanged.

### ``Launcher``

Moved from ShorthandLaunch with the rename, unchanged.

### ``Finished``

Moved from ShorthandLaunch with the rename, unchanged.

## ArgonautMatch

The matcher, renamed from ShorthandMatch with nothing else changed.

Changes ``Candidate``, ``Candidate/Outcome``, ``Keyed``, ``Matcher``, ``FolderItem``, ``Folders``, ``DiskFolders``, ``Matcher/Matches``, ``Matcher/Ranked``, ``Prompt``, ``Prompt/Submission``, ``Action``, ``Resolution``, ``Unresolved``, ``Resolver``, ``Usage``, ``merged(_:)``.

### ``Candidate``

Moved from ShorthandMatch with the rename, unchanged.

### ``Candidate/Outcome``

Moved from ShorthandMatch with the rename, unchanged.

### ``Keyed``

Moved from ShorthandMatch with the rename, unchanged.

### ``Matcher``

Moved from ShorthandMatch with the rename, unchanged.

### ``FolderItem``

Moved from ShorthandMatch with the rename, unchanged.

### ``Folders``

Moved from ShorthandMatch with the rename, unchanged.

### ``DiskFolders``

Moved from ShorthandMatch with the rename, unchanged.

### ``Matcher/Matches``

Moved from ShorthandMatch with the rename, unchanged.

### ``Matcher/Ranked``

Moved from ShorthandMatch with the rename, unchanged.

### ``Prompt``

Moved from ShorthandMatch with the rename, unchanged.

### ``Prompt/Submission``

Moved from ShorthandMatch with the rename, unchanged.

### ``Action``

Moved from ShorthandMatch with the rename, unchanged.

### ``Resolution``

Moved from ShorthandMatch with the rename, unchanged.

### ``Unresolved``

Moved from ShorthandMatch with the rename, unchanged.

### ``Resolver``

Moved from ShorthandMatch with the rename, unchanged.

### ``Usage``

Moved from ShorthandMatch with the rename, unchanged.

### ``merged(_:)``

Moved from ShorthandMatch with the rename, unchanged.

## argonaut

The CLI, renamed from `shorthand`. Its help and messages name the new command.

Changes ``top-level code``, ``complain(_:)``, ``loadVocabulary()``, ``counted(_:_:)``, ``check(_:)``, ``resolution(of:)``, ``described(_:)``, ``list(_:)``.

### ``top-level code``

The help and every error message name the `argonaut` command and its `ARGONAUT_CONFIG` file.

### ``complain(_:)``

Moved from shorthand with the rename, unchanged.

### ``loadVocabulary()``

Moved from shorthand with the rename, unchanged.

### ``counted(_:_:)``

Moved from shorthand with the rename, unchanged.

### ``check(_:)``

Moved from shorthand with the rename, unchanged.

### ``resolution(of:)``

Moved from shorthand with the rename, unchanged.

### ``described(_:)``

Moved from shorthand with the rename, unchanged.

### ``list(_:)``

Moved from shorthand with the rename, unchanged.

## ShorthandApp

Gone: renamed to ArgonautApp.

Changes ``prose(_:)``, ``ShorthandApp``.

### ``ShorthandApp``

Renamed to ``ArgonautApp``, the app's entry point under its new name.

## ShorthandConfig

Gone: renamed to ArgonautConfig, where its file-scope helpers now live.

Changes ``isAliasesHeader(_:)``, ``isBareKeyScalar(_:)``, ``simpleEscapes``, ``hasScheme(_:)``, ``encode(_:for:)``, ``percentEncoded(_:)``, ``expandingTilde(_:home:)``, ``isKey(_:)``.

## ShorthandMatch

Gone: renamed to ArgonautMatch.

Changes ``merged(_:)``.

## shorthand

Gone: the CLI is now `argonaut`.

Changes ``top-level code``, ``complain(_:)``, ``loadVocabulary()``, ``counted(_:_:)``, ``check(_:)``, ``resolution(of:)``, ``described(_:)``, ``list(_:)``.
