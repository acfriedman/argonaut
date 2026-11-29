# Install Shorthand as an app that opens at login

Shorthand only ran from `swift run`, so it was gone after every restart. `make install` now builds a signed
`Shorthand.app` into `~/Applications`, and a switch in Settings makes macOS open it at login. This is the
first piece of packaging it for other people too; what a release still needs is listed in the spec's
Building section. Start with ``LoginItem``, then the Makefile.

## Opening at login

macOS opens an app at login only through a login item, and only an app bundle can register one, so the
switch has to know whether it is running from one.

The bundle's identifier also moves saved settings to a new defaults domain; `make install` copies them over
once, so the hotkey and phrases file carry across.

### ``LoginItem/isEnabled``

The switch's state, read back from macOS rather than remembered, since the user can turn it off in System
Settings.

### ``LoginItem/note``

Says why the switch isn't doing what it shows, so a login item waiting for approval or a `swift run` copy
isn't a silent failure.

### ``LoginItem/isAvailable``

`SMAppService` can't register an unbundled executable, so Settings disables the switch instead of letting
it fail.

### ``LoginItem/init()``

Reads the state up front, so Settings opens showing what macOS will actually do.

### ``LoginItem/set(_:)``

Registers or unregisters the app, then reads back the result, since macOS may hold a registration for
approval instead of enabling it.

### ``LoginItem/refresh()``

Settings calls it on appearing, because a login item can change in System Settings while Shorthand runs.

## Settings shows the switch

The app's state gains the login item, and Settings gets a Startup section for it.

### ``AppModel``

Its summary names opening at login now that it holds that too.

### ``AppModel/loginItem``

Lives on the model, like the hotkey, so Settings and any later menu item share one.

### ``SettingsView``

Its summary names the new Startup section.

### ``SettingsView/body``

Adds the Open at login switch with its note, and refreshes it each time Settings opens.
