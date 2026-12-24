# 11 — Write a sprint

> **trigger** "spec a new sprint", "turn this into a sprint", "what shape does a sprint doc take" ·
> **last-verified** 2026-12-24 (template + checker re-read; 103 sprint docs present) ·
> **danger** none

**Preconditions** — the outcome is demonstrable (you can name the evidence that closes it), you
know which repositories it writes to, and you have read the lanes in
`playos-spec/src/sprints/roadmap.md` (execution order is dependency-based, not numeric).

**Steps**

```sh
cd /home/nikmes/playos/playos-spec
cp src/sprints/_TEMPLATE.md src/sprints/Sprint-NN.md
$EDITOR src/sprints/Sprint-NN.md          # fill every section; delete hints you don't need
$EDITOR src/sprints/roadmap.md            # Sprint Plan table AND the Implementation Order lanes
$EDITOR src/SUMMARY.md                    # Delivery section, numeric order
tools/check-sprints.sh && mdbook build
git add -A && git commit -m "spec: Sprint NN — <title>"
```

The template carries the shape that `Sprint-21` and `Sprint-27` actually use. Three sections are
universal across all 103 sprint docs and are enforced: `Required Repository Changes`,
`Agent Task Breakdown`, `Acceptance Criteria`. The agent handover layer
(`Handover for a new agent`, `Gotchas that will cost hours`, `Test Strategy`, `Risks`) is
enforced for any sprint marked `Specified … not started`, because an agent will start it cold.

**Success signal**

```
103 sprint document(s): 0 failure(s), 0 warning(s)     # tools/check-sprints.sh
mdbook build                                           # no broken links/warnings
```

At 2026-12-24 `tools/check-sprints.sh` reports 3 failures in `Sprint-80.md` (missing the three
enforced sections); a clean run requires fixing that doc first, or scoping the check.

**Known failures**

- Task IDs from another sprint (`S27-T1` inside `Sprint-23.md`) — the checker fails it. IDs are
  `S<NN>-T<k>`, sub-sprints included (`S13.6-T2`).
- Not registered in `SUMMARY.md` or `roadmap.md` → the doc exists but is invisible to readers
  and to the roadmap's dependency order.
- Writing acceptance criteria as activities ("implement the store client") rather than
  observable outcomes ("a published package installs from the LAN store in under 30 s on the
  Ally"). Unfalsifiable criteria are how a sprint closes without working software.
- Editing a completed sprint's decisions instead of superseding an ADR. ADRs are append-only.
- Forgetting the close-out task: it is what records evidence and bumps pins.

**Evidence** — the spec commit, plus one line in `playos-memorymap/STATUS.md` if the sprint
changes what is next or what is parked.
