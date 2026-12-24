# ArgonautMatch

Resolves typed phrases against a vocabulary and ranks what could come next, so the panel and the CLI agree on what every phrase does.

## Overview

A ``Resolver`` turns an exact phrase into a ``Resolution`` holding the ``Action`` it runs, or says why it can't with ``Unresolved``. A ``Matcher`` turns text still being typed into each ``Candidate`` the panel lists, exact keys first, then what ``Usage`` says has run most. A verb whose query is a folder path goes one level deeper per word through ``Folders``, which ``DiskFolders`` reads from the disk as each ``FolderItem``. A verb that opens apps finds each ``InstalledApp`` the same way. A ``Prompt`` holds the panel's text and highlight and decides what each key does, so that behavior is tested without a window.

## Topics

### Resolving

- ``Resolver``
- ``Resolution``
- ``Unresolved``
- ``Action``

### Matching

- ``Matcher``
- ``Candidate``
- ``Candidate/Outcome``
- ``Usage``
- ``Prompt``
- ``Prompt/Submission``

### Folders

- ``Folders``
- ``DiskFolders``
- ``FolderItem``

### Apps

- ``InstalledApp``
