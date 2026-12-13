# cyber-skills-solver

A Claude plugin for solving cyber security skills-competition tasks (built for the Korea National Skills Competition, Cyber Security; works for similar WorldSkills-style events) **strictly against the task sheet and the marking sheet**.

## What it does

| Component | Ask something like | You get |
|---|---|---|
| `/skills:solve` | "Here are the task sheet and marking sheet. Write a solution." | `solution.md` (steps with Why / How / Check / If it fails), `apply.sh` (or per-device paste blocks), `verify.sh` (self-grading), and optionally a Notion page |
| `/skills:check` | "Compare my config and verify output with the marking sheet." | A PASS / FAIL / PARTIAL / UNKNOWN table per marking item, with exact fixes |
| `solution-auditor` (agent) | used automatically before delivery | An independent review: missing items, value typos, missing persistence, script errors |

Prose is written in the language you use; commands and values stay verbatim.

## How it keeps errors down

- One marking item = one matrix row = one solution step = one verify check. The three ID lists are compared before delivery.
- Every name, IP and port from the task sheet goes into a single parameter table; scripts use variables only.
- Where the task sheet and marking sheet disagree, the item is marked `[CONFLICT]` and the marking sheet wins.
- Scripts are idempotent, print the failing line number, and back up config files before editing.
- `bash -n`, `shellcheck` and YAML parsing run before delivery.
- Every step includes "If it fails": the exact error string, its cause, and diagnostic and fix commands.

## Domains covered

- Kubernetes / k3s / Cilium (network policies, RBAC, Pod Security, Hubble debugging)
- Network infrastructure on PNETLab (Cisco IOS: VLAN, trunk, port security, ACL, OSPF, NAT, SSH, AAA)
- Linux server hardening (SSH, accounts, firewalls, services, logging, auditd)
- Other areas follow the same rules: exact values, verify the way the marker does, persist everything.

## Install

Download [`dist/cyber-skills-solver.plugin`](dist/cyber-skills-solver.plugin) (click it, then "Download raw file") and open it in Claude.

Or build it yourself:

```bash
git clone https://github.com/jigumeong012-byte/cyber-skills-solver.git
cd cyber-skills-solver
./build.sh            # creates dist/cyber-skills-solver.plugin
```

## Notion (optional)

With a Notion connector, the solution is also written to Notion:

```
<your competition database> → <task number row> → "Solution v1 (date)" page
```

The page is a stack of collapsible toggles (area → host → step → If it fails → symptom), so you open only what you need.

To set your database, edit the "Configured default" block in `skills/solve/references/notion-publish.md`. If it is not set, the plugin searches your workspace and asks which database to use.

## Usage

Commands: `/skills:solve` (write a solution), `/skills:check` (judge your work against the marking sheet). You can also just ask in plain words.


1. Attach the task sheet and the marking sheet (PDF, DOCX/HWP or images) and ask for a solution.
2. Run `apply.sh`, then `verify.sh`.
3. Paste any FAIL output back and ask for fixes.

## Disclaimer

Practice tool. Check the competition rules before using any AI assistance during an actual event. Solutions are generated without access to your environment; always run `verify.sh`.

## License

MIT
