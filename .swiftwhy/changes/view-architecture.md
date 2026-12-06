# Give each view a view model and view state

The app's views now see only view state and talk only to their view model, which holds the app's state and decides what each action means, as SwiftBounds checks. Start with ``PanelViewModel/state``, then the intents views call, such as ``PanelViewModel/didPressReturn()``.

## ArgonautApp

The panel, the menu bar, and Settings each have a view model and a view state, and each view is named for its role. The views no longer read ``Library``, `AppModel`, ``LoginItem``, or the matcher's types, nor use `NSWorkspace`; nothing a person sees changed. The files now sit in folders that follow the UI, `Panel/`, `Menu/` and `Settings/`, each holding its views beside their view model and view state.

Changes ``AppModel``, ``ArgonautApp``, ``AppDelegate``, ``MenuBarLabelView``, ``MenuContentView``, ``MenuViewModel``, ``MenuViewState``, ``MenuViewState/Problem``, ``PanelController``, ``PanelView``, ``CandidateRowView``, ``PanelViewModel``, ``prose(_:)``, ``PanelViewState``, ``PanelViewState/Row``, ``PhraseFieldView``, ``PhraseFieldView/Coordinator``, ``SettingsView``, ``SettingsViewModel``, ``SettingsViewState``, ``SettingsViewState/HotKeyOption``, ``Snapshot``, ``MenuBarLabel``, ``MenuContent``, ``PhraseCommand``, ``PanelModel``, ``CandidateRow``, ``PhraseField``, ``PhraseField/Coordinator``.

### ``AppModel/panel``

Holds the panel's view model, which the panel's model became.

### ``AppModel/init()``

Makes the panel's view model in place of its model.

### ``ArgonautApp/ArgonautApp/body``

Hands each scene its view model instead of the app's state, so no view holds `AppModel` or ``Library``.

### ``AppDelegate/model``

Made in ``AppDelegate/init()`` now, so the view models can be made from it.

### ``AppDelegate/menu``

The menu bar's view model, made once so the menu and its icon share it.

### ``AppDelegate/settings``

Settings' view model, made once with the app's state.

### ``AppDelegate/init()``

Makes the app's state first and each scene's view model from it, which stored properties alone can't do.

### ``MenuBarLabelView/viewModel``

The icon reads its symbol from the menu's view model instead of holding ``Library``.

### ``MenuBarLabelView/body``

Shows the symbol the view model chose, so the icon makes no decision of its own.

### ``MenuContentView/viewModel``

The menu talks only to its view model, instead of the app's state and its library.

### ``MenuContentView/openSettings``

Moved with the menu into its own file; Settings and Quit stay in the view, since both only drive the app's own windows.

### ``MenuContentView/body``

Draws the menu's view state and reports each item's tap, instead of reaching through `AppModel` to the library.

### ``MenuViewModel/listedProblems``

Names the five problems the menu lists, which the view used to hard-code.

### ``MenuViewModel/app``

Private, so views reach the app's state only through the view model's intents and view state.

### ``MenuViewModel/init(app:)``

Makes the menu's view model over the app's state.

### ``MenuViewModel/state``

Builds what the menu shows, including the titles and problem count the view used to work out.

### ``MenuViewModel/counted(_:_:)``

Moved from the menu view, since making a count's text is the view model's work.

### ``MenuViewModel/didTapOpen()``

The menu reports the tap; the view model decides it toggles the panel.

### ``MenuViewModel/didTapEdit()``

The menu reports the tap; the view model opens the phrases file.

### ``MenuViewModel/didTapReload()``

The menu reports the tap; the view model reloads the phrases file.

### ``MenuViewModel/didTapProblem(_:)``

The menu reports which problem was tapped; the view model opens the file where it is.

### ``MenuViewState/iconName``

The menu bar icon's symbol, chosen by the view model from whether the file has errors.

### ``MenuViewState/openTitle``

The open item's title with its hotkey, so the view doesn't read the hotkey choice.

### ``MenuViewState/editTitle``

The edit item's title with the file's name, so the view doesn't read the file's URL.

### ``MenuViewState/hotKeyProblem``

Why the hotkey isn't registered, for the menu to show.

### ``MenuViewState/problemCount``

The problem count as text, or nothing, so the view doesn't count or pluralize.

### ``MenuViewState/problems``

The listed problems as menu items, so the view never sees the file's ``Problem`` values.

### ``MenuViewState/launchFailure``

The last failed run, for the menu to show.

### ``MenuViewState/Problem/id``

Tells problems apart in the menu, as the list's offset did.

### ``MenuViewState/Problem/title``

The item's title, made by the view model from the problem's line and message.

### ``PanelController/model``

Holds the panel's view model, which the panel's model became.

### ``PanelController/init(model:)``

Takes the panel's view model, and hands it to ``PanelView``.

### ``PanelController/handleKeyEquivalent(_:)``

Reports ⌘E and ⌘S as intents, ``PanelViewModel/didPressEditSource()`` and ``PanelViewModel/didPressNameShortcut()``.

### ``PanelView/viewModel``

The panel talks only to its view model, in place of the model it read the prompt and library from.

### ``PanelView/body``

Draws the panel's view state and reports keys and height changes as intents.

### ``PanelView/rows(_:)``

Draws the rows from the view state and reports a click by the row's ID, instead of reading the prompt's candidates.

### ``PanelView/model``

Replaced by ``PanelView/viewModel``.

### ``PanelView/rows``

Replaced by ``PanelView/rows(_:)``, which draws from the view state.

### ``PanelView/problemMessage``

Moved to ``PanelViewModel``, since picking the first error and formatting it is the view model's work.

### ``CandidateRowView/row``

Takes the row's view state instead of a ``Candidate``, so the view never sees the matcher's types.

### ``CandidateRowView/viewModel``

The row reports clicks and typing to the panel's view model.

### ``CandidateRowView/isShortcutFocused``

Moved with the row, which now ends in `View` as views do.

### ``CandidateRowView/body``

Draws the row's view state: its title, dimming, highlight, and whether it's being named.

### ``CandidateRowView/shortcutField``

Reads the draft from the view state and reports typing, Return, and Escape as intents.

### ``CandidateRowView/keys``

Reports a click on the keys as ``PanelViewModel/didTapKeys(of:)``.

### ``PanelViewModel/prompt``

Private now, so views see the panel only through its view state.

### ``PanelViewModel/focusRequest``

Private now; views read it from the view state.

### ``PanelViewModel/naming``

Private now; views read which row is being named from the view state.

### ``PanelViewModel/shortcutDraft``

Private now; views read the draft from the view state.

### ``PanelViewModel/shortcutProblem``

Private now; views read the problem, already formatted, from the view state.

### ``PanelViewModel/library``

Private, so views can't reach the phrases file through the panel.

### ``PanelViewModel/onClose``

Moved with the panel's model, which became its view model.

### ``PanelViewModel/onResize``

Moved with the panel's model; the view calls ``PanelViewModel/didChangeHeight(_:)`` instead of this closure.

### ``PanelViewModel/launcher``

Moved with the panel's model, which became its view model.

### ``PanelViewModel/init(library:)``

Makes the panel's view model for a library, as the model's initializer did.

### ``PanelViewModel/state``

Builds what the panel shows from the prompt and the library, so the view never sees either.

### ``PanelViewModel/problemMessage``

Moved from ``PanelView``: the view model picks the first error or failed run to show.

### ``PanelViewModel/prepare()``

Moved with the panel's model; the panel's controller calls it as it opens the panel.

### ``PanelViewModel/didType(_:)``

Named for what the user did, in place of `type(_:)`.

### ``PanelViewModel/didPressUp()``

One intent per key the field passes on, in place of `handle(_:)` and its command enum.

### ``PanelViewModel/didPressDown()``

One intent per key the field passes on, in place of `handle(_:)` and its command enum.

### ``PanelViewModel/didPressTab()``

One intent per key the field passes on, in place of `handle(_:)` and its command enum.

### ``PanelViewModel/didPressReturn()``

One intent per key the field passes on, in place of `handle(_:)` and its command enum.

### ``PanelViewModel/didPressEscape()``

Takes over the private `cancel()`, as the intent for Escape.

### ``PanelViewModel/didTapRow(_:)``

Named for the click, in place of `run(at:)`, and takes the row's ID so the view keeps no indices.

### ``PanelViewModel/submit()``

Moved with the panel's model; Return and a row's click both end here.

### ``PanelViewModel/didTapKeys(of:)``

The click on a row's keys, which starts giving the row a shortcut, by the row's ID.

### ``PanelViewModel/didPressNameShortcut()``

⌘S, which starts giving the highlighted row a shortcut.

### ``PanelViewModel/startNaming()``

Private now, behind the two intents that start naming.

### ``PanelViewModel/didTypeShortcut(_:)``

Named for what the user did, in place of `typeShortcut(_:)`.

### ``PanelViewModel/didSubmitShortcut()``

Named for Return in the shortcut field, in place of `saveShortcut()`.

### ``PanelViewModel/didCancelShortcut()``

Named for Escape in the shortcut field, in place of `cancelNaming()`.

### ``PanelViewModel/didChangeHeight(_:)``

The view reports its height through an intent instead of calling the resize closure.

### ``PanelViewModel/didPressEditSource()``

⌘E, in place of `editSource()`.

### ``PanelViewModel/vocabularyChanged()``

Moved with the panel's model; the library calls it after each reload.

### ``prose(_:)``

Moved beside the view model and made private, since the view model now formats the messages the panel shows.

### ``PanelViewState/text``

The phrase field's text.

### ``PanelViewState/rows``

The rows to draw, made from the prompt's candidates.

### ``PanelViewState/selectedRowID``

The highlighted row, which the list scrolls to, in place of the prompt's index.

### ``PanelViewState/focusRequest``

Tells the phrase field when to take the keyboard.

### ``PanelViewState/shortcutDraft``

The shortcut typed so far.

### ``PanelViewState/shortcutProblem``

Why the shortcut can't be saved, formatted for the row to show.

### ``PanelViewState/problem``

The line under the rows, formatted for the panel to show.

### ``PanelViewState/Row/id``

Tells rows apart, and is how a row's click is reported.

### ``PanelViewState/Row/title``

The title, already formatted, so the row doesn't decide when to read backticks as code.

### ``PanelViewState/Row/key``

The phrase the row's keys show.

### ``PanelViewState/Row/isUnavailable``

Whether to dim the row, in place of the row reading the candidate's outcome.

### ``PanelViewState/Row/isSelected``

Whether to highlight the row.

### ``PanelViewState/Row/isNaming``

Whether the row shows the shortcut field, in place of the row comparing IDs.

### ``PhraseFieldView/text``

Moved with the field, which now ends in `View` as views do.

### ``PhraseFieldView/focusRequest``

Moved with the field, which now ends in `View` as views do.

### ``PhraseFieldView/onType``

Moved with the field, which now ends in `View` as views do.

### ``PhraseFieldView/onUp``

One hook per key, in place of a command enum the view model had to know.

### ``PhraseFieldView/onDown``

One hook per key, in place of a command enum the view model had to know.

### ``PhraseFieldView/onTab``

One hook per key, in place of a command enum the view model had to know.

### ``PhraseFieldView/onReturn``

One hook per key, in place of a command enum the view model had to know.

### ``PhraseFieldView/onEscape``

One hook per key, in place of a command enum the view model had to know.

### ``PhraseFieldView/makeNSView(context:)``

Moved with the field, which now ends in `View` as views do.

### ``PhraseFieldView/updateNSView(_:context:)``

Moved with the field, which now ends in `View` as views do.

### ``PhraseFieldView/makeCoordinator()``

Moved with the field, which now ends in `View` as views do.

### ``PhraseFieldView/Coordinator/parent``

Holds the renamed field.

### ``PhraseFieldView/Coordinator/focusRequest``

Moved with the field's coordinator.

### ``PhraseFieldView/Coordinator/init(parent:)``

Takes the renamed field.

### ``PhraseFieldView/Coordinator/controlTextDidChange(_:)``

Moved with the field's coordinator.

### ``PhraseFieldView/Coordinator/control(_:textView:doCommandBy:)``

Calls each key's own hook, and still leaves every other key to the field editor.

### ``SettingsView/viewModel``

Settings talks only to its view model, instead of the app's state, its library, and its login item.

### ``SettingsView/body``

Draws Settings' view state and reports each choice as an intent.

### ``SettingsView/chooseFile(from:)``

Still asks with an open panel, which is UI, and hands the chosen file to the view model.

### ``SettingsView/model``

Replaced by ``SettingsView/viewModel``.

### ``SettingsView/chooseFile()``

Replaced by ``SettingsView/chooseFile(from:)``, which takes the folder from the view state.

### ``SettingsViewModel/app``

Private, so Settings reaches the app's state only through the view model.

### ``SettingsViewModel/init(app:)``

Makes Settings' view model over the app's state.

### ``SettingsViewModel/state``

Builds what Settings shows, including the path with `~` the view used to make.

### ``SettingsViewModel/didChooseFile(_:)``

Switches to the file the user chose, which the view used to do through the library.

### ``SettingsViewModel/didTapShowInFinder()``

Shows the file in Finder here, so the view doesn't use `NSWorkspace`.

### ``SettingsViewModel/didTapUseStandardFile()``

Switches back to the standard file, which the view used to do through the library.

### ``SettingsViewModel/didChooseHotKey(_:)``

Takes the picked option's ID and turns it into a ``HotKeyChoice``, so the view never sees the choice type.

### ``SettingsViewModel/didToggleOpenAtLogin(_:)``

Switches opening at login, which the view used to do through the login item.

### ``SettingsViewModel/didAppear()``

Reads opening at login again as Settings opens, which the view used to do through the login item.

### ``SettingsViewState/filePath``

The file's path with `~`, ready to show.

### ``SettingsViewState/fileFolder``

Where the open panel starts, so the view doesn't read the file's URL.

### ``SettingsViewState/isStandardFile``

Whether Use Standard File has anything to do.

### ``SettingsViewState/hotKeyOptions``

The hotkeys to pick from, as plain options instead of ``HotKeyChoice`` values.

### ``SettingsViewState/hotKey``

The picked option's ID.

### ``SettingsViewState/showsSpotlightNote``

Whether to show the note about Spotlight's shortcut, decided by the view model.

### ``SettingsViewState/hotKeyProblem``

Why the hotkey isn't registered, for Settings to show.

### ``SettingsViewState/opensAtLogin``

The login switch's state.

### ``SettingsViewState/canOpenAtLogin``

Whether the login switch is enabled.

### ``SettingsViewState/loginNote``

What keeps the login switch from doing what it says.

### ``SettingsViewState/HotKeyOption/id``

Tells options apart in the picker, as the choice's raw value.

### ``SettingsViewState/HotKeyOption/label``

The keys as macOS writes them.

### ``Snapshot/take(of:panel:)``

Drives the panel through its intents, the same way the keys and clicks do.

### ``MenuBarLabel``

Renamed ``MenuBarLabelView`` and moved to its own file, since a view's name ends in `View`.

### ``MenuContent``

Renamed ``MenuContentView`` and moved to its own file, since a view's name ends in `View`.

### ``PhraseCommand``

Removed: the field now has one hook per key, so the view model needs no enum from a view.

### ``PanelModel``

Renamed ``PanelViewModel``, and now exposes only view state and intents.

### ``CandidateRow``

Renamed ``CandidateRowView``, since a view's name ends in `View`.

### ``PhraseField``

Renamed ``PhraseFieldView``, since a view's name ends in `View`.

### ``PhraseField/Coordinator``

Moved with the field to ``PhraseFieldView/Coordinator``.
