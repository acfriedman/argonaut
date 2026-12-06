# Include a team's phrases file, with trust

A personal phrases file can now include a team's file, so a team keeps one map of its dashboards, services and repos and each person builds on it. An included file opens web pages only unless its include says `trust = "full"`, so pulling a team repo can't make a Mac open a local file or run a command. Start with ``VocabularyLoader``, then ``Resolver/refusal(of:verb:target:)``.

## ArgonautConfig

Reading splits in two: ``VocabularyReader`` reads one file alone, and the new ``VocabularyLoader`` follows its includes, merges every file, and checks the rules that span files.

Each verb and target now carries the ``Trust`` of the file it came from, which the resolver checks before anything runs.

Changes ``Vocabulary``, ``includeKeyList``, ``VocabularyReader``, ``Include``, ``Trust``, ``Verb``, ``Target``, ``TargetCollection``, ``VocabularyLoader``, ``FileContents``.

### ``Vocabulary``

Its summary says it holds every file a personal file includes, not one file.

### ``Vocabulary/verbs``

Its doc says the order now spans files, included files first.

### ``Vocabulary/collections``

Its doc says the order now spans files, included files first.

### ``Vocabulary/aliases``

Its doc says the order now spans files.

### ``Vocabulary/problems``

Its doc says the problems may come from any of the files.

### ``Vocabulary/isParsed``

An include that doesn't parse counts too, so the app keeps its last good vocabulary while a pulled team file is broken.

### ``Vocabulary/files``

The app needs every file a load opened, readable or not, to reload when any of them is saved.

### ``Vocabulary/init(verbs:collections:aliases:problems:isParsed:files:)``

Takes the files read, defaulting to none so vocabularies made in checks and tests stay short.

### ``Vocabulary/init(verbs:collections:aliases:problems:isParsed:)``

Replaced by the initializer that also takes the files read.

### ``Vocabulary/withProblems(_:)``

Keeps the files, so a vocabulary kept after a bad save still names what it read.

### ``Vocabulary/load(_:)``

Now follows includes, by handing the disk to the loader.

### ``Vocabulary/read(_:file:)``

Hands the text to the loader for the named file, so includes in it are followed from the disk like any other.

### ``Vocabulary/load(_:named:reading:)``

Lets tests include files that live only in memory.

### ``includeKeyList``

An unknown key in an include lists the keys an include has, as a verb's does.

### ``VocabularyReader``

Its summary says it reads one file alone, and that rules spanning files moved to the loader.

### ``VocabularyReader/trust``

Each verb and target the reader makes is stamped with its file's trust.

### ``VocabularyReader/init(file:trust:)``

Takes the file's trust along with its name.

### ``VocabularyReader/init(file:)``

Replaced by the initializer that also takes the file's trust.

### ``VocabularyReader/read(_:)``

Returns what one file defines, includes included, for the loader to merge, where it returned a finished vocabulary and rejected `include`.

### ``VocabularyReader/readIncludes(_:)``

`include` is an array of files, which this reads instead of reporting `include` as unsupported.

### ``VocabularyReader/readInclude(_:)``

Holds each include to a `path` and an optional `trust` of `web` or `full`, so a typo is an error, not a silent full trust.

### ``VocabularyReader/readVerbs(_:)``

No longer takes the collections, since a verb may take one from another file.

### ``VocabularyReader/readVerbs(_:collections:)``

Replaced by the version without collections.

### ``VocabularyReader/readVerb(_:)``

Stamps the verb with its trust, and warns when a web file's verb runs a command, since that verb would never run.

### ``VocabularyReader/readVerb(_:collections:earlier:)``

Replaced by the version that checks only what one file can.

### ``VocabularyReader/rule(broken:)``

Keeps the rules a verb can be checked against alone; `takes` and a second `default` moved to the loader.

### ``VocabularyReader/rule(broken:collections:earlier:)``

Replaced by the one-file rules here and the merged ones in ``VocabularyLoader/rule(broken:earlier:)``.

### ``VocabularyReader/readTarget(_:collection:)``

Stamps the target with its file's trust.

### ``VocabularyReader/readAliases(_:)``

Reads only an alias's shape; whether its key is free is checked once every file's keys are known.

### ``VocabularyReader/readAliases(_:known:)``

Replaced by the shape-only version.

### ``VocabularyReader/check(verbs:collections:)``

Moved to ``VocabularyLoader/check(verbs:collections:)``, since a collection no verb takes may be taken by another file's verb.

### ``Include/path``

Kept as written, so a problem can quote it as the file says it.

### ``Include/trust``

Optional, so the loader can tell an include that says nothing, which is `web`, from one that asks for more than its file can give.

### ``Include/location``

A missing file or a cycle is reported at the include that names it.

### ``Trust/web``

The default for includes: a file someone else edits gets only what is safe to take from it.

### ``Trust/full``

The personal file's trust, and an include's when the person says so.

### ``Verb/trust``

The resolver holds an action to the trust of the verb that made it.

### ``Target/trust``

The resolver holds an action to the trust of the target it opens too, so a personal verb can't open a team file's path.

### ``TargetCollection/targets``

Its doc says the order now spans files.

### ``TargetCollection/location``

Its doc says a collection may be named in several files, and this is the first.

### ``VocabularyLoader/text``

Reading goes through a function, so tests need no disk.

### ``VocabularyLoader/verbs``

The verbs merge here file by file, each later key replacing an earlier one.

### ``VocabularyLoader/collections``

The collections merge here file by file, target by target.

### ``VocabularyLoader/aliases``

The aliases merge here file by file, so a team can ship shortcuts too.

### ``VocabularyLoader/problems``

Every file's problems gather here, each naming its own file.

### ``VocabularyLoader/files``

Records every file opened, for ``Vocabulary/files``.

### ``VocabularyLoader/isParsed``

Turns false when any file fails to parse, for ``Vocabulary/isParsed``.

### ``VocabularyLoader/init(reading:)``

Takes the function that reads files, the disk's or a test's.

### ``VocabularyLoader/load(_:named:)``

Starts at the personal file with full trust, then checks what only the merged vocabulary can show.

The checks run after merging because a personal verb can take a team collection, and an alias can clash with a verb from any file.

### ``VocabularyLoader/read(_:named:trust:chain:from:)``

Reads a file's includes before merging its own entries, so the including file always wins.

An unreadable include is an error at the include and the rest loads, so a personal file works before the team repo is cloned. An include never gets more trust than the file naming it, which closes the path from a web file to full trust.

### ``VocabularyLoader/start(of:)``

A personal file that can't be read has no better place to point than its first line.

### ``VocabularyLoader/identity(of:)``

Follows links before comparing files, so a cycle through a link is still caught.

### ``VocabularyLoader/resolve(_:from:)``

Team files are often included from `~`, and relative paths follow the including file, so a team file can include its neighbors.

### ``VocabularyLoader/merge(_:)``

Replaces whole entries in place and never merges fields, so what one file shows is the whole entry.

### ``VocabularyLoader/replacing(_:with:by:)``

Verbs, targets and aliases all merge by key the same way.

### ``VocabularyLoader/checkedVerbs()``

Drops verbs that break a rule only the merged files can show.

### ``VocabularyLoader/rule(broken:earlier:)``

`takes` and one `default` per collection need every file's verbs and collections, so they moved here from the reader.

### ``VocabularyLoader/check(verbs:collections:)``

The warnings moved here from the reader unchanged, so they judge the merged files.

### ``VocabularyLoader/report(_:_:at:)``

Every check after merging reports at an entry's location, which already names its file.

### ``FileContents/includes``

The loader follows these before merging the file.

### ``FileContents/verbs``

Held unmerged until the file's includes are in.

### ``FileContents/collections``

Held unmerged until the file's includes are in.

### ``FileContents/aliases``

Held unmerged until the file's includes are in.

## ArgonautMatch

A phrase resolves only to what its files' trust allows, and the panel says which file held it back.

Changes ``Matcher``, ``Resolver``.

### ``Resolver/resolve(_:target:query:)``

Every action from a verb and target now passes the trust check before it is returned.

### ``Resolver/resolveTrusting(_:target:query:)``

The former body of ``Resolver/resolve(_:target:query:)``, kept apart so the trust check wraps every way it resolves.

### ``Resolver/refusal(of:verb:target:)``

A web file may open `http` and `https` only, so file paths, other URL schemes and commands are refused.

The lower of the verb's and target's trust applies, naming the file it came from. It is public because the matcher checks the verb-alone row with it too.

### ``Resolver/appProblem(_:)``

`with` names an app by name or bundle identifier, but a path would reach an app checked into the team repo itself.

### ``Resolver/resolveExpanded(_:)``

A web verb typed alone still opens its app, as `ff` opens Firefox, unless its `with` is a path.

### ``Resolver/folder(for:target:)``

A web file's paths are never browsed, so the panel doesn't list folders it then refuses to open.

### ``Matcher/candidate(for:)``

The verb-alone row checks trust like the resolver, so the panel never offers to launch what Return would refuse.

## ArgonautApp

The app reloads when the personal file or any file it includes is saved, such as after a `git pull` in the team repo.

Changes ``Library``.

### ``Library/watchers``

One watcher per file, kept by file, so a reload that finds the same includes keeps the watchers it has.

### ``Library/watcher``

Replaced by ``Library/watchers``, one per file.

### ``Library/files``

The files the last reload opened, which the watchers follow.

### ``Library/isWatching``

A snapshot never watches, so a reload only starts watchers once ``Library/watch()`` has.

### ``Library/watch()``

Watches every file the last load opened, stopping only the watchers for files no longer included.

### ``Library/reload()``

Picks up a new or removed include on every reload, so editing `include` needs no restart.
