# Requirement matrix

The matrix is the backbone of the solution. Put it in the write-up right after the parameter table.

## Format

| Mark ID | Points | Marking item (verbatim) | Task-sheet source (verbatim + location) | How it is marked | Step | verify check | State |
|---|---|---|---|---|---|---|---|
| 1-1 | 2 | Namespace web exists | "Create the namespace web" (p.3, 2-a) | `kubectl get ns web` | Step 2 | `1-1` | DONE |
| 1-2 | 3 | Only web can reach db | "db is reachable only from web" (p.4) | curl from a pod in another ns → fails | Step 5 | `1-2a`, `1-2b` | [CONFLICT] |

- **Mark ID**: exactly as on the marking sheet (1-1, A3 ...). Never renumber.
- **Marking item**: the sheet's wording, not a summary.
- **Task-sheet source**: the sentence that creates the requirement, with location. `no source` if none.
- **How it is marked**: as written on the sheet; otherwise `(assumed) ...`.
- **verify check**: check IDs in the verify script. Add `a`, `b` when one item has an allow and a deny check.
- **State**: DONE / [CONFLICT] / [CHECK] (value unreadable etc.) / [NOT MARKED] (task sheet only)

## Reading the marking sheet

- Split items with words like "all", "only", "except", "must" into sub-conditions.
  "Reachable only from web" = (1) web → allowed (2) anything else → blocked. Two checks.
- If there is partial credit (e.g. 1 point for 2 of 3), give each sub-condition its own row.
- "Must not be able to ..." becomes a deny check (`check_fail`).
- Time/order conditions ("after reboot", "after service restart") link to the persistence step.
- Output-format conditions (log path, file name, permission digits, exact strings) go into the parameter table.

## Task sheet vs marking sheet conflicts

| Situation | Handling |
|---|---|
| Task sheet "port 8080", marking sheet "curl :80" | [CONFLICT]; follow the marking sheet, and satisfy both if possible (Service port 80 → targetPort 8080) |
| Task sheet name `web-svc`, marking sheet `websvc` | [CONFLICT]; use the marking-sheet name and note it at the top |
| Item only on the marking sheet | [CONFLICT]; implement it anyway |
| Requirement only on the task sheet | [NOT MARKED]; implement it |

## Final coverage check

These three lists must be identical before delivery.

```bash
# put the marking IDs one per line in ids.txt
grep -oE '^\s*check(_out|_fail)? +"[^"]+"' verify.sh | grep -oE '"[^"]+"' | tr -d '"' | sed 's/[ab]$//' | sort -u > verify_ids.txt
sort -u ids.txt | diff - verify_ids.txt && echo "coverage OK"
```
