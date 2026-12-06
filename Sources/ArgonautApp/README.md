# ArgonautApp

The menu bar app, where a hotkey opens a floating panel and a typed phrase runs, so any phrase is a few keystrokes away from any app.

## Overview

``AppModel`` starts everything once AppKit is up, and ``Library`` reads the phrases file and reloads it on every save. ``PanelController`` shows the ``LauncherPanel``, ``HotKey`` registers the hotkey through Carbon, and ``LoginItem`` opens the app at login. Each view sees only its view state and talks only to its view model, which holds the app's state and decides what each action means. ``PanelView`` draws ``PanelViewState`` from ``PanelViewModel``, the menu bar draws ``MenuViewState`` from ``MenuViewModel``, and ``SettingsView`` draws ``SettingsViewState`` from ``SettingsViewModel``. Views report what the user did, such as ``PanelViewModel/didPressReturn()``, and never reach the phrases file, the hotkey, or the login item themselves.

## Topics

### The app

- ``ArgonautApp``
- ``AppModel``
- ``Library``
- ``FileWatcher``

### The panel

- ``PanelController``
- ``LauncherPanel``
- ``PanelViewModel``
- ``PanelViewState``
- ``PanelView``
- ``CandidateRowView``
- ``PhraseFieldView``

### The menu bar

- ``MenuViewModel``
- ``MenuViewState``
- ``MenuBarLabelView``
- ``MenuContentView``

### Settings

- ``HotKey``
- ``HotKeyChoice``
- ``LoginItem``
- ``SettingsViewModel``
- ``SettingsViewState``
- ``SettingsView``
