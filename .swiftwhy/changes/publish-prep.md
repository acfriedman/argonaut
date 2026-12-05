# Prepare Argonaut to publish

The repo is going public under the MIT License, so its examples now use made-up repos (`website`, `api`,
`glacier`) instead of real projects, and the spec's open question about a license is settled. No
behavior changes; only doc comments, messages and test fixtures.

## ArgonautConfig

Doc examples and an error message name a made-up repo.

Changes ``Alias``, ``VocabularyReader``.

### ``Alias``

Its doc's examples alias `repo api Package.swift` and `repo website`, made-up repos.

### ``VocabularyReader/readAliases(_:known:)``

The error for a bad alias shows `repo website` as the example phrase.

## ArgonautMatch

Doc examples name a made-up repo.

Changes ``Matcher``, ``Usage``.

### ``Matcher``

Its doc shows `webs` finding `ff gh website`.

### ``Usage/phrases(containing:)``

Its doc shows `webs` finding `ff gh website`.
