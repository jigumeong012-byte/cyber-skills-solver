---
name: check
description: >
  This skill should be used when the user asks to "check my solution against the marking sheet",
  "review my verify.sh output", "fix the FAIL items", "find where I would lose points",
  "채점지랑 비교해줘", "FAIL 고쳐줘", or shares their own skills-competition config, commands or output
  and wants it judged. It rates every marking item PASS / FAIL / PARTIAL / UNKNOWN with evidence and gives exact fixes.
argument-hint: "[paste verify.sh output or your config]"
metadata:
  version: "0.4.0"
---

# Verify a solution against the marking sheet

Compare the user's work (config files, scripts, `show`/`kubectl` output, `verify.sh` output, screenshots) with **each marking item**, judge it, and give exact fixes for what fails. Write in the user's language, explain why it failed, no emojis, keep it short.

## 1. Inputs

- The marking sheet is required. Ask for it if missing (reuse one from earlier in the conversation). Use the task sheet, if available, to compare values.
- Real command output is stronger evidence than a config file. With config but no output, write "PASS by config, not confirmed".

## 2. Judge each item

One table in marking-sheet order:

| Mark ID | Marking item | Result | Evidence (quoted from the user's material) | Fix |
|---|---|---|---|---|
| 1-1 | namespace web | PASS | `web Active 3m` | — |
| 1-2 | only web reaches db | FAIL | curl from default ns returned 200 | see below |
| 1-3 | audit log path | UNKNOWN | not in the material | need `ls -l /var/log/...` |

- **PASS**: the required result is visible, with names, values and case matching.
- **FAIL**: result differs, a value is misspelled, or only one of allow/deny is correct.
- **PARTIAL**: some sub-conditions met (state the partial-credit rule if the sheet has one).
- **UNKNOWN**: no evidence — name the exact command output needed.

Never award PASS on a guess.

## 3. Easy-to-miss deductions

Check these separately and list any that apply under the table:

- Missing persistence: unsaved device config (running vs `show startup-config`), no `systemctl enable`, unsaved iptables, only `sysctl -w`
- Only the allow side or only the deny side tested
- Name/value typos versus the sheets, character by character
- A setting that broke another item: over-broad default deny blocking DNS, routing protocols or management
- Leftover test resources (test pods, temporary rules)

For domain details, read the `solve` skill's `references/` (k8s-cilium, network, linux, troubleshooting).

## 4. Fixes

For each FAIL/PARTIAL item:

1. **Cause** — one or two lines
2. **Fix** — ready to run, with host/device/mode shown, idempotent
3. **Re-check** — command and expected output

If a fix affects other items (e.g. changing one policy changes other connectivity results), say which items to re-check.

## 5. Wrap up

- First line: `PASS n / FAIL n / PARTIAL n / UNKNOWN n`.
- With many fixes, bundle them into one fix script or paste block as a file (follow `solve`'s `references/script-style.md`; pass `bash -n` and `shellcheck`).
- When the user sends new `verify.sh` output, repeat only for remaining FAIL items.
- If the task's solution page exists in Notion (see `solve`'s `references/notion-publish.md`), fetch it, correct the fixed steps, and add newly found symptoms as toggles inside that step's "If it fails" toggle. Change only what is needed.
