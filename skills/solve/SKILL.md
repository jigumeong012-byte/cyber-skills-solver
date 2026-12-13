---
name: solve
description: >
  This skill should be used when the user attaches a skills-competition (cyber security) task sheet and
  marking sheet and asks to "solve this", "write a solution", "문제 풀어줘", "풀이 만들어줘", or pastes
  command output / config and asks "is this right?", "it doesn't work", "I got an error", "안 돼", "fix the FAIL", "채점지랑 비교해줘". It writes the
  shortest solution that passes every marking item (to Notion as collapsible toggles when available),
  or checks the user's results against the marking sheet.
argument-hint: "[problem number + task sheet and marking sheet, or paste your output]"
metadata:
  version: "0.7.0"
---

# Skills-competition solver (simple)

Principle: **the shortest solution that passes every marking item.** Finish fast; one output.

Write prose in the user's language. Keep commands and values verbatim.

## Pick the mode

- Task sheet and marking sheet attached → **solve mode**
- Output, config or errors pasted → **check mode** (use the marking sheet already given in this conversation)
- Neither → ask in one line for the task sheet and marking sheet, then stop

## Solve mode

1. **Read** both sheets fully (tables, topology, IP/account tables). Note the marking IDs and the values (names, IPs, ports, accounts). Copy values from the sheet; never retype.
2. **Reference**: read only the references the task needs.

   | Area | Reference |
   |---|---|
   | k8s / k3s / Cilium / Ingress / Secret encryption | `references/domain-k8s-cilium.md` |
   | Routers / switches / PNETLab (Cisco IOS) | `references/domain-network.md` |
   | Linux security (SSH, accounts, firewall, logging, auditd, Suricata) | `references/domain-linux.md` |
   | Linux services (IP, DHCP, NAT, DNS, nginx, RADIUS, SFTP) | `references/domain-linux-services.md` |
   | Windows Server (AD, GPO, DNS, DHCP, firewall) | `references/domain-windows.md` |

   **Areas not listed** (VyOS, FortiGate, web hacking, forensics ...): solve without a reference using the same rules. Mark any command you are not sure of with `[CHECK]` and always include that step's check command.
   **Earlier solutions on the same topic** in the user's competition database: if any exist, search them and prefer the methods that worked on a real VM and the errors already met. Skip this when a reference already covers the topic.
3. **Write** the solution following the minimum-command rules below.
4. **Coverage**: check once that every marking ID appears. Where the sheets disagree, follow the marking sheet and note `[CONFLICT]` at the top.
5. **Publish**: if a Notion connector is available, add a **new row** to the competition database in one go per `references/notion-publish.md`, titled with the problem number the user gave (no date; ask first if not given). Never write into existing rows. Without Notion, reply with the solution in the same format.
6. **Reply**: the Notion link plus any `[CONFLICT]`/`[CHECK]` items. Nothing else.

Do not by default: create script files, self-grading scripts or matrix documents, call review agents, or write long explanations. Make them only if asked.

## Minimum-command rules

Of the ways to reach the same result, use **the one with the fewest commands**.

- Only what the marking items need. Skip settings equal to defaults and unmarked "extra hardening".
- Write config files in one go instead of an editor: `cat > /etc/file <<'EOF' … EOF`. For one-line changes, a single `sed -i`.
- One install line: `apt install -y a b c`.
- Restart/save once at the end of each host: `systemctl enable --now x`, `systemctl restart x y`.
- **One** check command per marking item, the same one the marker would use.
- Group by host (device) to minimize console switching. Order by dependency (network → services → deny policies → save).
- Network devices: one `conf t` … `end` block plus `wr`. Keep each interface's config in one place.
- Kubernetes: put all resources in one YAML with `---` and run `kubectl apply -f - <<'EOF'` once.
- Persistence (enable, save) goes inside the relevant commands, not as a separate step.
- Respect any restart/reboot limits in the task sheet. Prefer `reload` to apply changes; restart once at the end.
- Use straight quotes (`' "`) only. Curly quotes (`‘ ’ “ ”`) copied from documents break commands.

## Writing rules

- No emojis or decorative symbols. States as text: `[CONFLICT]`, `[CHECK]`.
- Step title: `<mark ID> <action>`. Explanation: one sentence of why. Do not repeat what the code says.
- "If it fails": only the one or two most common symptoms for that step: `symptom string` → fix command. Pick from `references/troubleshooting.md`.

## Check mode (when something fails)

1. Find the cause from the pasted error or output. If you need to compare against marking items, use one table:

   | Mark ID | Result | Evidence | Fix command |
   |---|---|---|---|

   Result is PASS / FAIL / UNKNOWN. For UNKNOWN, name the command output needed. Never award PASS on a guess.
2. Fix commands follow the minimum-command rules and are ready to paste. Reply with one line of cause + commands + one line of check.
3. If a Notion solution row exists (created in this conversation, or named by the user's problem number):
   - If the solution itself was wrong, fix that step's commands.
   - Add this error to the **"Troubleshooting log" toggle at the very bottom** of the page, using the format in `references/notion-publish.md`.
   - If the user reports the same error again, update that entry instead of adding a new one.
