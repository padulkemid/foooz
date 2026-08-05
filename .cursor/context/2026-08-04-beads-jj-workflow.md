# Beads (`br`) + Jujutsu (`jj`) workflow

Verified against `br 0.2.19` and `jj 0.42.0` in this repo on 2026-08-04.
Everything below was run for real, not copied from docs.

## What `br` is

An issue tracker that lives in the repo. Two storage layers:

- `.beads/beads.db` — SQLite, the source of truth while you work. **Gitignored.**
- `.beads/issues.jsonl` — plain-text export, one JSON object per issue. **Versioned.**

So teammates and future sessions read the JSONL; the DB is a local cache rebuilt
from it. `br` never runs git or jj itself — it only writes files.

Tracked files in `.beads/`: `issues.jsonl`, `config.yaml`, `metadata.json`,
`.gitignore`. Everything else (db, wal, locks) is ignored.

This repo's issue prefix is `foooz`, so IDs look like `foooz-o4u`.

## Auto-flush: you usually do NOT need `br sync`

Every mutating command (`create`, `update`, `close`, `delete`) exports the JSONL
automatically unless you pass `--no-auto-flush`. Confirmed empirically:
`br create` grew `issues.jsonl` from 0 to 342 bytes with no sync command, and
after `br close` `br sync --status` reported `Status: In sync`.

`br sync --flush-only` is therefore a **safety net**, not a required step. Run
`br sync --status` when unsure; flush only if it reports dirty issues.

## Command notes worth remembering

| Command | Note |
| --- | --- |
| `br ready` | The one work-discovery entrypoint. Open, unblocked, not deferred. Do not hand-roll `br list -s open`. |
| `br update <id> --claim` | Atomic: sets `assignee=actor` **and** `status=in_progress` in one call. Shorter than `--status=in_progress`. |
| `br update <id> -s closed` | **Refused.** Terminal states must go through `br close` so close-policy and dependency rewiring run. |
| `br close <id> --reason="..."` | Reason should carry proof, not "done". Accepts multiple IDs. |
| `br delete <id> --hard` | Deletes and prunes the tombstone from JSONL immediately. Without `--hard` a tombstone line lingers. |
| `br q "title"` | Quick capture; prints only the new ID. Good for "found a thing, keep going". |
| `br robot-docs guide` | Official short agent guide, printed from the binary. Re-read it when `br` upgrades. |
| `br --json` | Any command. Use it when parsing. |

Priorities are numbers: `0`=critical .. `4`=backlog. Types: task, bug, feature,
epic, chore, docs, question.

## Labels + priority (required on every create)

Agreed 2026-08-05. Every `br create` must set **both** `-p` and `-l`. Labels are
a fixed vocabulary (multi-label OK). Do not invent free-form labels.

### Labels

| Label | Means |
| --- | --- |
| `area:gameplay` | player, enemies, projectiles, collisions, spawn |
| `area:ui` | menu, pause, HUD, overlays |
| `area:render` | draw / sky / visuals (not game rules) |
| `area:input` | keys / controls |
| `area:tooling` | beads, jj, build, docs, agent rules |
| `area:odin-learn` | teaching / readability for the human, not a ship feature |
| `kind:bug` | broken now |
| `kind:feature` | new behaviour |
| `kind:chore` | cleanup / workflow |
| `kind:docs` | context / AGENTS / comments-as-docs |

Example:

```bash
br create "title" -t feature -p 2 -l "area:gameplay,kind:feature" --description-file notes.md
```

Filter later with `br list --label area:gameplay` or `br count --by label`.

### Priority cheat-sheet

| P | Use when |
| --- | --- |
| **P0** | Game unplayable / data loss / window will not open. Rare. |
| **P1** | Core loop broken or blocked (cannot shoot, menu stuck, crash in play). |
| **P2** | Default feature work (new behaviour, polish that matters this week). |
| **P3** | Nice-to-have / soft polish / learning-only comment pass. |
| **P4** | Backlog / "someday" / ideas not scheduled. |

`area:odin-learn` defaults to **P3** unless it blocks shipping.

Type (`-t`) and `kind:` label overlap on purpose: type is the beads field;
`kind:` is for filtering alongside `area:`. Prefer matching them when both apply.

## How `br` and `jj` fit together

`jj` has no staging area — every edit in the working copy is already inside the
working commit `@`. That single fact drives the ordering:

1. Because `br close` writes `.beads/issues.jsonl` immediately, closing an issue
   **before** you fold `@` into its parent puts the issue state and the code that
   satisfies it in the *same* commit.
2. Close it after squashing and the JSONL change dangles alone in the new empty
   `@`, so the commit that "did the work" does not record that the work is done.

Per-task loop (also written into `AGENTS.md`):

```bash
br ready                                    # pick work
br update <id> --claim                      # assignee + in_progress, atomic
jj new                                      # fresh commit BEFORE editing anything
# ... edit code, `odin build . -vet -strict-style` ...
br close <id> --reason="<proof>"            # JSONL lands in this same commit
jj describe -m ":hammer: short summary"     # immediately, no permission needed
jj new                                      # next empty working commit
```

An earlier draft folded work into an empty parent with
`jj squash --use-destination-message` and then described `@-`. That works, and
`--use-destination-message` does avoid the editor popup that `jj squash` shows
when both commits carry a description, but it is two commands where one does.
Since `jj new` already happens up front, `@` *is* the feature commit and can be
described directly.

Rule agreed 2026-08-04: describe as soon as the work is done, without asking
first, and report the message used. Waiting for approval left commits sitting at
`(no description set)`, which is exactly the state rollback cannot reason about.

`jj bookmark set main -r @-` then `jj git push` publishes. In `jj` a bookmark is
not dragged along by new commits the way a git branch is, so it must be moved
explicitly.

## Division of labour: context notes vs beads

Agreed 2026-08-04. Two homes, no overlap:

- `.cursor/context/*.md` — **understanding**. The scope of an MVP or feature, the
  ubiquitous language, the decisions we settled on, how the system works. One
  note per feature, written to teach. No task lists, no TODOs, no "next steps".
- beads — **work**. Every actionable item, no exceptions.

`2026-07-22-project-baseline.md` originally carried "Notes for next work" and
"Suggested first cleanup targets". All of it turned out to be done (`grep`
confirms the unused `log` proc and the `projectile_pos` binding no longer exist),
so the sections were removed rather than migrated, and beads starts empty.

### Status vocabulary

We use the canonical `open` → `in_progress` → `closed`.

`open` is "todo", `in_progress` is "doing". `br update <id> -s todo` and
`-s doing` are *accepted* by the CLI — verified, no error — but `br ready`
resolves readiness from `status=open` only, so a `todo` issue silently drops out
of work discovery. Widening it would mean adding
`workflow.status_groups.ready: [open, todo]` to `.beads/policy.yaml`; we chose
the zero-config path instead, which also keeps `br update --claim` correct since
that flag hardcodes `in_progress`.

## AGENTS.md hazard

The beads section of `AGENTS.md` sits between the HTML comments
`<!-- br-agent-instructions-v1 -->` and `<!-- end-br-agent-instructions -->`.
`br agents --update` rewrites **everything between those markers**.

So all repo-specific jj instructions live *below* the end marker. Never put
custom content inside the block, it will be silently overwritten on upgrade.
