# ShorthandLaunch

Performs what a phrase resolves to, opening a URL or file in an app or running a shell command, so the CLI and the app launch things the same way.

## Overview

``Launcher`` finds a verb's app by bundle identifier or name and opens through the system, as a click in Finder would. A command runs in a login `zsh`, and one that fails throws a ``LaunchError`` with its output.

## Topics

### Launching

- ``Launcher``
- ``LaunchError``
