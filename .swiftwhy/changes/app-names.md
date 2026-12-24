# Complete the names of installed apps

A verb with `apps = true` opens an installed app by name, and the panel lists and completes the names as they're typed. Before, the closest a file could get was `run = "open -a {q}"`, which hands macOS whatever was typed, so `app fire` failed instead of finding Firefox and nothing was ever suggested. Start with ``InstalledApp``, then ``Matcher/appRows(_:)``.

## ArgonautConfig

A verb gains one key, `apps`. A key says plainly what the verb does, where guessing it from an `open -a` command would change what an existing file means.

Changes ``Vocabulary``, ``VocabularyReader``, ``Verb``, ``VerbSettings``.

### ``Vocabulary/starter``

A new file opens apps from the first launch, on any Mac.

### ``VocabularyReader/verbKeys``

Accepts `apps`.

### ``VocabularyReader/verbKeyList``

The error for an unknown key lists `apps` with the rest.

### ``VocabularyReader/readVerb(_:)``

Passes `apps` on to the verb, and warns when a web file's verb has it, since that verb would never open anything.

### ``VocabularyReader/readSettings(of:in:)``

`apps` is `true` or `false`, like `default`, so the two share an error.

### ``VocabularyReader/rule(broken:)``

`apps` already says what opens and from what, so any key but `title` beside it is a mistake worth an error.

### ``Verb/opensApps``

The resolver and the panel need to know the query names an app.

### ``VerbSettings/opensApps``

Holds `apps` until the verb is checked as a whole.

## ArgonautMatch

Finding an app sits beside going through folders, and reads the disk through the same ``Folders``, so tests bring their own apps. An app's name takes several words, which is why apps aren't targets: a target is one word.

Changes ``InstalledApp``, ``Resolver``, ``Resolution``, ``Matcher``.

### ``InstalledApp/name``

The file's name, not the one Finder translates, so a phrase means the same app in any language.

### ``InstalledApp/path``

Opening by path opens the app the row shows, where a name could find another copy.

### ``InstalledApp/isListed``

Spotlight and other system helpers opened by name through `open -a`, and still do, without about a hundred of them crowding the list.

### ``InstalledApp/all(home:folders:)``

Looks where people's apps are, one folder further in for `Utilities` and suites that install a folder, and lists an app installed twice once.

### ``InstalledApp/init(_:in:isListed:)``

Keeps what counts as an app in one place.

### ``InstalledApp/rank(_:)``

Matches the start of any word, since the word people know an app by is often not its first: `code` for Visual Studio Code.

### ``Resolver/apps``

The apps are read once, when the resolver is made, so typing never waits on the disk. The panel makes a resolver each time it opens, so a new app shows up without a reload.

### ``Resolver/init(vocabulary:home:folders:)``

Reads the apps only when a verb opens them, so a file without one costs nothing.

### ``Resolver/apps(matching:)``

The phrase and the rows pick from the same order, so Return opens the app at the top.

### ``Resolver/resolveApp(_:query:)``

Return on a partial name opens the best match, as a folder's does, and a name no app has says so before anything runs.

### ``Resolver/resolveTrusting(_:target:query:)``

Sends a verb that opens apps to ``Resolver/resolveApp(_:query:)``. The trust check after it already refuses a web file, since an app is a file.

### ``Resolution/steps``

Holds the app found too, so the row and the tally use its full name, as they do for folders.

### ``Resolution/init(action:verb:target:remark:steps:alias:)``

Its doc covers the app found.

### ``Matcher/appRows(_:)``

Lists the apps a name could be. It also says whether a name has been started, since with none there's no phrase to show first.

### ``Matcher/matches(for:)``

After a verb that opens apps, the rows are apps, and the first is ready to open where a row asking for a name would sit.

### ``Matcher/candidate(for:)``

The verb's row asks for an app's name, not a search.

### ``Matcher/row(id:words:resolution:completion:uses:)``

An alias that starts a name, followed by more of the name, is written out in full: the alias alone could open another app.

## argonaut

`list` covers a verb that opens apps.

Changes ``list(_:)``.

### ``top-level code``

The usage text says `list` prints apps too.

### ``list(_:)``

Prints each app with its path for a verb that opens apps, and marks the verb `(apps)` among the others.
