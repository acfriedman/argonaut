# ArgonautConfig

Reads a phrases file and the files it includes into the verbs and targets phrases are made of, with every problem at its line and column, so the CLI and the app read a file the same way.

## Overview

``Vocabulary`` holds a file's verbs and collections of targets, in the order the file writes them. A ``Verb`` says how to open something and a ``Target`` says what, grouped in a ``TargetCollection``, and an ``Alias`` is a short key for a whole phrase. A ``Template`` is a verb's or target's string with placeholders, filled in as an ``Expansion`` when a phrase runs. A bad entry is left out with a ``Problem`` at its ``Location``, and the rest loads. Included files load first, and each verb and target carries its file's ``Trust``.

## Topics

### The vocabulary

- ``Vocabulary``
- ``Verb``
- ``Target``
- ``TargetCollection``
- ``Alias``
- ``Trust``

### Templates

- ``Template``
- ``Template/Part``
- ``Template/Placement``
- ``Expansion``
- ``TemplateError``

### Problems

- ``Problem``
- ``Problem/Severity``
- ``Location``
