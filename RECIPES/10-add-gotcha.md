# 10 — Add a gotcha entry

> **trigger** you burned an hour on something, or fixed a bug whose cause a future agent will
> not guess · **last-verified** 2027-01-02 · **danger** none

**Preconditions** — you can state the **symptom** before the cause. A gotcha titled after the
cause is unfindable; the next agent searches for what they can see.

**Steps**

1. Pick the next free ID: `grep -hoE '^## G-[0-9]{3}' GOTCHAS/*.md | sort | tail -1` → increment.
2. Append the new entry to the right ten-entry page in [`../GOTCHAS/`](../GOTCHAS/01-g001-g010.md)
   (or start the next `NN-gNNN-gNNN.md` page if the last one is full), with an
   `<a id="g-0nn"></a>` anchor line above the heading:

```markdown
## G-0NN — <symptom-first title: what you observe>

<2–6 lines: what it looks like, why it happens, the fix. Link the commit
(`init 7165356`) and the sprint. No story, no "we then realised".>
```

3. Add the row to the `## Index` table at the top of [`../08-gotchas.md`](../08-gotchas.md):
   `| G-0NN | <how an agent would phrase the symptom> | <keywords> | G-0NN -> GOTCHAS/<page>.md#g-0nn (as a Markdown link) |`
4. If the symptom is greppable and would send someone to the wrong place, add a line to
   [`../INTENTS.md`](../INTENTS.md).
5. `tools/check-map.sh` (unique + contiguous IDs, index row present).
6. Commit: `map: G-0NN <symptom>`.

**Success signal** — `tools/check-map.sh` passes, and this works:

```sh
grep -i "<the phrase you would actually search>" 08-gotchas.md GOTCHAS/*.md   # lands on your entry
```

**Known failures**

- Entry written as a success story ("we hardened X") instead of a trap. If it does not name a
  symptom, it belongs in the sprint doc, not here.
- Duplicate section: `## Rendering and recovery` was written three times before the index
  existed. Search the index for your symptom first.
- Numbering collisions after a merge — run `check-map.sh`, not your eyes.

**Evidence** — the commit; and if the gotcha closes a sprint acceptance item, the line in that
sprint's doc.
