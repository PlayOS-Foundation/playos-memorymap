# 10 — Add a gotcha entry

> **trigger** you burned an hour on something, or fixed a bug whose cause a future agent will
> not guess · **last-verified** 2026-11-12 · **danger** none

**Preconditions** — you can state the **symptom** before the cause. A gotcha titled after the
cause is unfindable; the next agent searches for what they can see.

**Steps**

1. Pick the next free ID: `grep -o '^## G-[0-9]*' 08-gotchas.md | sort | tail -1` → increment.
2. Append to [`../08-gotchas.md`](../08-gotchas.md):

```markdown
## G-0NN — <symptom-first title: what you observe>

<2–6 lines: what it looks like, why it happens, the fix. Link the commit
(`init 7165356`) and the sprint. No story, no "we then realised".>
```

3. Add the row to the `## Index` table at the top of the same file:
   `| G-0NN | <how an agent would phrase the symptom> | <keywords> | <file/section> |`
4. If the symptom is greppable and would send someone to the wrong place, add a line to
   [`../INTENTS.md`](../INTENTS.md).
5. `tools/check-map.sh` (unique + contiguous IDs, index row present).
6. Commit: `map: G-0NN <symptom>`.

**Success signal** — `tools/check-map.sh` passes, and this works:

```sh
grep -i "<the phrase you would actually search>" 08-gotchas.md   # lands on your entry
```

**Known failures**

- Entry written as a success story ("we hardened X") instead of a trap. If it does not name a
  symptom, it belongs in the sprint doc, not here.
- Duplicate section: `## Rendering and recovery` was written three times before the index
  existed. Search the index for your symptom first.
- Numbering collisions after a merge — run `check-map.sh`, not your eyes.

**Evidence** — the commit; and if the gotcha closes a sprint acceptance item, the line in that
sprint's doc.
