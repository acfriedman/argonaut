# shorthand

The command line, which checks a phrases file and resolves or runs a phrase, so the same phrases work in a terminal, a script, and a team's CI.

## Overview

`shorthand check` prints each problem in compiler format and fails on errors, so CI can hold a shared file to the rules. `resolve` prints what a phrase opens without opening it, `run` opens it, and `list` prints the verbs or one verb's targets.
