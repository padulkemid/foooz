# foooz

Small prototype game written in Odin with raylib. a block shooter than runs
endlessly.

![foooz](https://i.imgur.com/0FYGLFw.png)

## Stack

- Odin
- raylib (`vendor:raylib`)
- Jujutsu (`jj`) for version control workflow

## Run

```shell
odin run .
```

## Build

```shell
odin build . -vet -strict-style
./foooz
```

## Test

Covers the pure logic: menu selection, reset, collision, spawning, movement, and
cleanup. Anything needing keyboard input or a window is verified by playing.

```shell
odin test .
```

## Issue Tracking

Work is tracked with [beads](https://github.com/Dicklesworthstone/beads_rust).
`br ready` lists what is actionable; see `AGENTS.md` for the full workflow.

## Context Notes

Project context logs live in `.cursor/context`.
Use filename format: `YYYY-MM-DD-<feature>.md`.

- Humans: read these notes first to understand decisions, glossary, and recent changes.
- Agent: uses these notes as working memory to continue features consistently.
