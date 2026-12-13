---
name: solve
description: >
  This skill should be used when the user attaches a skills-competition task sheet and marking sheet
  (e.g. Korea National Skills Competition / WorldSkills, Cyber Security) and asks to "solve this task",
  "write a solution", "make a solution that passes the marking sheet", "문제 풀어줘", "풀이 만들어줘",
  "채점지 기준으로 솔루션 작성해줘". It produces a step-by-step write-up, an idempotent apply script,
  and a self-grading verify script mapped 1:1 to every marking item, and can publish the write-up to Notion.
argument-hint: "[attach task sheet + marking sheet, then task number]"
metadata:
  version: "0.4.0"
---

# Solve a skills-competition task

Goal: a solution that passes **every item on the marking sheet**, written so it is easy to read and hard to get wrong.

Always produce four outputs:

1. `solution.md` — steps in marking-sheet order, each with Why / How / Check / If it fails
2. `apply.sh` (for network devices: `apply-<device>.txt` paste blocks) — ready to run or paste
3. `verify.sh` — one check per marking item, prints PASS/FAIL
4. Notion page (if a Notion connector is available) — the same write-up as collapsible toggles; see `references/notion-publish.md`

Write all prose in the user's language (match the language of the request or the task sheet). Keep commands, keywords and values verbatim.

## Writing style (files, Notion and replies)

- No emojis or decorative symbols. Write states as text: `[CONFLICT]`, `[CHECK]`, PASS/FAIL.
- One action per step. "Why" in two sentences or fewer (three only when a concept appears for the first time).
- Do not repeat in prose what a code block already says. Prefer tables and code blocks over paragraphs.
- Use bold sparingly (at most once per step).

## Step 0 — Check inputs (never skip)

- Require **both** the task sheet and the marking sheet. If one is missing, say which and ask for it. Never invent marking items.
- Read attachments fully with the right tool (PDF, DOCX/HWP, images), including tables, diagrams, footnotes and appendices (topology, IP tables, account tables). If a value is unreadable in a scan, mark it and ask the user.
- Extract the environment verbatim: OS/version, device types (IOS, VyOS, k3s ...), hostnames, IPs/subnets, accounts, provided file paths.

## Step 1 — Build the requirement matrix

Read `references/requirement-matrix.md` and follow its format. Key rules:

- **The marking sheet is the source of truth.** One marking item = one matrix row, using the sheet's own IDs.
- Attach the task-sheet sentence that creates each requirement, **verbatim**, with its location.
- Record how the marker checks it (command, vantage point, expected output). If not stated, assume the strictest reasonable check.
- Conflicts:
  - On the marking sheet but missing or different on the task sheet → `[CONFLICT]`. **Follow the marking sheet** and list it under Notes at the top.
  - On the task sheet but not on the marking sheet → still implement it (`[NOT MARKED]`); hidden or detailed marking is common.
  - Items that affect each other (e.g. default-deny breaks later connectivity checks) → note the ordering dependency.

## Step 2 — Fix the parameter table

Collect **every unique value** from the task sheet (names, IPs, ports, accounts, passwords, namespaces, VLAN IDs, ACL numbers) into one table.

- Copy spelling, case, hyphens/underscores and trailing dots from the sheet. Never retype.
- In scripts, declare each value once as a variable at the top and use only the variable below.
- Where the sheet does not fix a value (e.g. a policy name), choose a descriptive one and mark it "chosen".

## Step 3 — Order the steps

- Dependency order: base (network/install) → services → access control/security policy → logging/monitoring → persistence.
- Apply deny policies last, after all allow rules. When working over SSH, make sure your own session survives.
- **Always include persistence**: `copy running-config startup-config`, `netfilter-persistent save`, `systemctl enable`, survive-reboot checks. Assume marking happens after a reboot.
- Read the domain reference:
  - Kubernetes / k3s / Cilium / containers → `references/domain-k8s-cilium.md`
  - Routers / switches / firewalls / PNETLab → `references/domain-network.md`
  - Linux server hardening / services / logs → `references/domain-linux.md`
  - Other areas (web, forensics, Windows): apply the same principles — exact values, verify the way the marker does, persist.

## Step 4 — Write the solution

Follow `templates/solution-template.md`. Each step has:

- **Target**: the marking ID(s) it passes
- **Why**: what the setting does and why this way; one common mistake if relevant
- **How**: commands/config, with the host and mode shown as a prompt (`router(config)#`, `root@master:~#`)
- **Check**: the same check the marker will use, with expected output
- **If it fails**: at least two symptoms that actually happen at this step. For each: the exact string on screen → cause in one line → diagnostic command → fix command. Start from `references/troubleshooting.md`, then make the commands concrete (real paths, service names, namespaces).

## Step 5 — Write the apply script

Read and follow `references/script-style.md`. In short:

- Linux: start from `templates/apply-template.sh` — `set -Eeuo pipefail`, line number on failure, variable block at the top, `step "<ID> ..."` per step, backup before editing config files.
- **Idempotent**: running twice gives the same result (`kubectl apply`, `grep -q || echo >>`, `mkdir -p`). Re-runs during the competition are common.
- Network devices: per-device paste blocks instead of shell scripts, including mode entry/exit and save.
- Put YAML manifests inside the script as heredocs so it is one file (nothing to forget to copy). Split out only if very long.
- No destructive commands (reset, reinstall, node delete, `write erase`). If unavoidable, comment them out and explain why in the write-up.

## Step 6 — Write the verify script

Start from `templates/verify-template.sh`.

- One marking item = one `check` line. First argument is the marking ID verbatim.
- Check **the same way the marker does**: "curl from the external PC" means a check that runs from there; "inspect the config file" means a config check. Split by vantage point if needed (`verify-client.sh`).
- Things that must be blocked use `check_fail` (PASS when the command fails). Check both allow and deny sides.
- Network devices: a table of `show` commands and expected output per device (scripts cannot run on the device).

## Step 7 — Self-review (required before delivery)

1. Run `bash -n` and `shellcheck` on every shell script (install with `pip install shellcheck-py --break-system-packages` if missing). Fix warnings.
2. Parse YAML with Python `yaml.safe_load_all`. Check Kubernetes field names (`matchLabels`, `toPorts`, `endpointSelector`) against the reference.
3. Coverage: the marking ID list, the write-up steps and the `verify.sh` check IDs must **all match**. Fill any gap.
4. Re-compare every value in the parameter table with the task sheet, character by character.
5. If an Agent tool is available, give the `solution-auditor` agent the paths to the task sheet, marking sheet and outputs. Fix its findings, or record why not.

## Step 8 — Publish to Notion (optional)

If a Notion connector is available, follow `references/notion-publish.md`. If it is not, or publishing fails, deliver the files and say in one line why Notion was skipped.

## Step 9 — Deliver

- Send the files. Use simple names: `solution.md`, `apply.sh`, `verify.sh`.
- Keep the reply short: Notion link (if any), what was produced, `[CONFLICT]`/`[CHECK]` items, run order in one line.
- Nothing was executed on the real environment. When the user pastes `verify.sh` output, continue fixing FAIL items with the `check` skill.

## Do not

- Invent marking items, or change task-sheet values to ones that "look better".
- Claim something will pass without evidence. Separate checked items from unchecked ones.
- Depend on internet installs or external tools the rules may forbid. Use the provided packages/images, and flag anything external.
