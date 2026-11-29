# ShorthandApp

The menu bar app, where a hotkey opens a floating panel and a typed phrase runs, so any phrase is a few keystrokes away from any app.

## Overview

``AppModel`` starts everything once AppKit is up. ``Library`` reads the phrases file and reloads it on every save, keeping the last version that parsed. ``PanelController`` shows the ``LauncherPanel``, whose ``PanelView`` draws what ``PanelModel`` holds. ``HotKey`` registers the hotkey through Carbon, which needs no Accessibility permission. ``LoginItem`` opens the app at login once it runs from a bundle.

## Topics

### The app

- ``ShorthandApp``
- ``AppModel``
- ``Library``
- ``FileWatcher``

### The panel

- ``PanelController``
- ``LauncherPanel``
- ``PanelModel``
- ``PanelView``
- ``PhraseField``

### Settings

- ``HotKey``
- ``HotKeyChoice``
- ``LoginItem``
- ``SettingsView``
