---
name: penny
description: Read and update Taylan's Pennyworth board (tasks PEN-n, buckets, the crew's progress) with the `penny` CLI. Use when work in a local session relates to a board task, when asked to check a task's status, file a task, post progress, close a task, or hand a note to a Pennyworth agent (Ada, Linus, Whit, Grace).
---

# penny: the Pennyworth board from here

`penny` is on PATH and signed in to Taylan's board (`penny whoami` shows which). Everything it writes is marked as **a local agent's**, never Taylan's word: Pennyworth's agents read it as context, and nothing it writes can authorize a push, a merge, a calendar invite or a memory. So write freely about your own work, and never phrase a note as if Taylan said it.

If `penny whoami` says you aren't signed in, stop and tell Taylan: he runs `penny login https://pennyworth.taila10490.ts.net` and approves the code on the board. Never try to sign in yourself or look for another token.

## Read

```sh
penny board                          # Triage, In Progress, Later, Backlog, Snoozed
penny board --bucket active          # one column; --query <text> filters what's on the board
penny search <text>                  # every task, closed ones too, by title or description
penny show PEN-123                   # the task, its crew and the latest conversation (--all for everything)
penny agents                         # what the crew is working on now
```

Add `--json` for the board's own JSON when you need fields (ids, statuses, PR links).

## Write

```sh
penny new "Port the retry job" -d "From the factory: …" --bucket today   # Triage by default
penny comment PEN-123 "CI is green on #456; ready for review."
penny comment PEN-123 - < notes.md   # long text from stdin
penny edit PEN-123 --title "…" -d -  # not on an agent's part or a recurring task
penny start|done|cancel|reopen PEN-123
penny move PEN-123 tomorrow [--bottom]
penny schedule PEN-123 2026-12-15 | penny schedule PEN-123 --clear
penny subtask PEN-123 "Update the docs"
penny attach PEN-123 report.pdf
```

- **Keep the board in step with your work:** comment progress and results (PR links, what's left) on the task you're working from, and close it with `penny done` when it's finished. File a task with `penny new` only for something Taylan should do or see, not as a scratchpad.
- **Comments are quiet:** a plain comment starts nothing. To hand work to one of the runner's agents, add `--wake <agent>` (ada, linus, whit, grace or their role name): the note goes to that agent's part of the task and starts its turn, fenced as a local agent's note. Only on a part Taylan gave that agent; the board says why when it refuses. Wake only when the agent should act now, and say exactly what you need.
- **What stays with Taylan:** assigning the crew, an agent's instructions, merges, labels (such as `hands-off`), settings and other devices. The board refuses these to a CLI token. Ask him instead of working around it, and don't use `penny api` to try.

## Several deployments

`penny deployments`, `penny use <name>`, or `--deployment <name>` per command. `PENNY_URL` and `PENNY_TOKEN` override the saved sign-in.
