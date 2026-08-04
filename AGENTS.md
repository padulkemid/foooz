<!-- br-agent-instructions-v1 -->

---

## Beads Workflow Integration

This project uses [beads_rust](https://github.com/Dicklesworthstone/beads_rust) (`br`) for issue tracking. Issues live in `.beads/`: `beads.db` is the local SQLite source of truth (gitignored) and `issues.jsonl` is the versioned export.

### Essential Commands

```bash
# View ready issues (open, unblocked, not deferred)
br ready              # the single work-discovery entrypoint

# List and search
br list --status=open # All open issues
br show <id>          # Full issue details with dependencies
br search "keyword"   # Full-text search

# Create and update
br create "title" -t task -p 2 --description-file notes.md
br update <id> --acceptance-criteria "..."   # br create has no such flag; set it after
br q "title"          # Quick capture, prints only the new ID
br update <id> --claim        # Atomic: assignee=actor + status=in_progress
br close <id> --reason="Completed: <proof>"
br close <id1> <id2>  # Close multiple issues at once
br delete <id> --hard # Remove issue and prune its tombstone from JSONL

# Sync / diagnostics
br sync --status      # Are there unexported changes?
br sync --flush-only  # Force export DB to .beads/issues.jsonl
br robot-docs guide   # Official agent guide, printed by the binary
```

Every mutating command auto-exports the JSONL, so `br sync --flush-only` is a
safety net rather than a required step. Check `br sync --status` if unsure.

`br update -s closed` is refused on purpose; terminal states must go through
`br close` so close-policy and dependency rewiring run.

### Key Concepts

- **Dependencies**: Issues can block other issues. `br ready` shows only open, unblocked work.
- **Status**: use the canonical `open` → `in_progress` → `closed`. `open` is our "todo", `in_progress` is our "doing". The CLI also accepts free-form words like `todo`/`doing`, but `br ready` only surfaces `open`, so anything else disappears from work discovery.
- **Priority**: P0=critical, P1=high, P2=medium, P3=low, P4=backlog (use numbers 0-4, not words)
- **Types**: task, bug, feature, epic, chore, docs, question
- **Blocking**: `br dep add <issue> <depends-on>` to add dependencies

### Best Practices

- Check `br ready` at session start to find available work
- Update status as you work (in_progress → closed)
- Create new issues with `br create` when you discover tasks
- Use descriptive titles and set appropriate priority/type
- Close reasons should carry proof, not just "done"
- Tasks live here, never in `.cursor/context/`. Context notes hold feature scope, language, and decisions; anything actionable becomes an issue.

<!-- end-br-agent-instructions -->

> Everything between the two `br-agent-instructions` comments above is regenerated
> by `br agents --update`. Repo-specific rules go below this line, never inside it.

## Version Control: Jujutsu, not git

This repo uses `jj`. There is no staging area and no `git add`: every edit in the
working copy already belongs to the working commit `@`. Never reach for raw `git`
commands.

### Per-Task Sequence

One task, one described commit, `@` always left empty for the next task.

```bash
# 1. pick and claim
br ready
br update <id> --claim

# 2. sanity check: @ should be the only commit without a description
jj log

# 3. fresh working commit for this task
jj new

# 4. do the work; build with `odin build .`

# 5. close BEFORE squashing. br writes .beads/issues.jsonl straight away, so the
#    issue state lands in the same commit as the code that satisfies it.
br close <id> --reason="<proof>"

# 6. fold @ into its parent, then name it.
#    --use-destination-message avoids the interactive editor that opens when both
#    commits already carry a description.
jj squash --use-destination-message
jj describe -r @- -m ":hammer: short present tense summary"

# 7. verify: task commit described, @ empty and unnamed
jj log
```

Description format is `:<emoji>: <3-4 words>` (see `.cursor/rules/jujutsu.mdc`).
Confirm the wording with the user before running `jj describe`.

There are no automated tests yet, so step 4 ends at "it builds and the change was
verified by eye". When a task adds testable logic, leave one runnable check
behind and run it here.

### Session Protocol

```bash
jj status                       # What does the working commit hold?
br sync --status                # Beads exported? flush only if dirty
jj describe -m ":hammer: ..."   # Name @ if it still holds real changes
jj new                          # Leave a clean empty working commit

# publishing, only when asked
jj bookmark set main -r @-      # jj bookmarks do not follow new commits
jj git push
```

Never end a session with an undescribed, non-empty `@`; that is the state
rollbacks cannot reason about.

Deeper notes and the reasoning behind this ordering:
`.cursor/context/2026-08-04-beads-jj-workflow.md`.
