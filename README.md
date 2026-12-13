# cyber-skills-solver

A Claude plugin for solving cyber security skills-competition tasks (built for the Korea National Skills Competition, Cyber Security; works for similar WorldSkills-style events) **strictly against the task sheet and the marking sheet**.

## What it does

One command: `/skills:solve`

| Do this | You get |
|---|---|
| Give the problem number, attach the task sheet and marking sheet, run `/skills:solve` | The shortest solution that passes every marking item, as a Notion page (or in chat without Notion) |
| Say it doesn't work and paste the error, run `/skills:solve` | The cause and fix commands, also logged in a "Troubleshooting log" toggle at the bottom of the Notion page |

Prose follows your language; commands and values stay verbatim.

## How it keeps things short and correct

- Only the commands the marking items need, using the fewest possible.
- Config files written in one go; installs and restarts grouped in one line per host.
- Grouped by host, so you switch consoles as little as possible.
- Every marking ID is checked for coverage; where the sheets disagree, the marking sheet wins and the item is flagged `[CONFLICT]`.
- Each step has a collapsed "If it fails" toggle with the one or two most common symptoms and their fixes.
- Errors you report are resolved and logged at the bottom of the page, one collapsed toggle per error.
- Script files and self-grading scripts are available on request.

## Domains covered

- Kubernetes / k3s / Cilium (network policies, Ingress, Secret encryption, RBAC, Pod Security, Hubble), with traps confirmed on a real VM
- Network infrastructure on PNETLab (Cisco IOS: VLAN, trunk, port security, ACL, OSPF, NAT, SSH, AAA)
- Linux security (SSH, accounts, firewalls, logging, auditd, Suricata)
- Linux network services (netplan/interfaces, DHCP and relay, ufw NAT, bind9, nginx with TLS and basic auth, FreeRADIUS + pam_radius, SFTP chroot)
- Windows Server (AD DS, GPO, DNS, DHCP, firewall, auditing) via PowerShell
- Anything else is solved with the same rules; uncertain commands are flagged `[CHECK]` with a check command.

## Install (auto-updating)

Add this repository as a plugin marketplace, then install. New versions pushed here arrive as updates and replace the installed copy.

Claude Code:

```
/plugin marketplace add jigumeong012-byte/cyber-skills-solver
/plugin install skills@cyber-skills-solver
```

Update later with `/plugin marketplace update cyber-skills-solver` (or enable auto-update for this marketplace in `/plugin`).

Claude app: add `jigumeong012-byte/cyber-skills-solver` as a marketplace in the plugin settings, then install `skills`.

Manual install: download [`dist/cyber-skills-solver.plugin`](dist/cyber-skills-solver.plugin) and open it in Claude. Opening a newer file replaces the old one (same plugin name).

## Notion (optional)

With a Notion connector, the solution is also written to Notion:

```
<your competition database> → new row titled with your problem number (e.g. 26_National_000007)
```

The page is a stack of collapsible toggles (host → marking item → If it fails), so you open only what you need.

The plugin finds your competition database by searching Notion (names like `Skills Competition` or `기능경기대회`). If there are several, it asks once.

## Usage


1. Run `/skills:solve <problem number>` with the task sheet and marking sheet attached (PDF, DOCX/HWP or images).
2. Follow the Notion page host by host.
3. If something fails, paste the output and run `/skills:solve` again.

## Disclaimer

Practice tool. Check the competition rules before using any AI assistance during an actual event. Solutions are generated without access to your environment; always run the check command for each item.

## License

MIT
