# cyber-skills-solver

A Claude plugin for solving cyber security skills-competition tasks (built for the Korea National Skills Competition, Cyber Security; works for similar WorldSkills-style events) **strictly against the task sheet and the marking sheet**.

## What it does

One command: `/skills:solve`

| Do this | You get |
|---|---|
| Attach the task sheet and marking sheet, run `/skills:solve` | The shortest solution that passes every marking item, as a Notion page (or in chat without Notion) |
| Paste your command output or errors, run `/skills:solve` | A PASS / FAIL / UNKNOWN table per marking item with fix commands |

Prose follows your language; commands and values stay verbatim.

## How it keeps things short and correct

- Only the commands the marking items need, using the fewest possible.
- Config files written in one go; installs and restarts grouped in one line per host.
- Grouped by host, so you switch consoles as little as possible.
- Every marking ID is checked for coverage; where the sheets disagree, the marking sheet wins and the item is flagged `[CONFLICT]`.
- Each step has a collapsed "If it fails" toggle with the one or two most common symptoms and their fixes.
- Script files and self-grading scripts are available on request.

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

The page is a stack of collapsible toggles (host → marking item → If it fails), so you open only what you need.

To set your database, edit the `DATA_SOURCE` line in `skills/solve/references/notion-publish.md`. If it is not set, the plugin searches your workspace and asks which database to use.

## Usage


1. Attach the task sheet and the marking sheet (PDF, DOCX/HWP or images) and run `/skills:solve`.
2. Follow the Notion page host by host.
3. If something fails, paste the output and run `/skills:solve` again.

## Disclaimer

Practice tool. Check the competition rules before using any AI assistance during an actual event. Solutions are generated without access to your environment; always run the check command for each item.

## License

MIT
