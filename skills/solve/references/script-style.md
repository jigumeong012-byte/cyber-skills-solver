# Script rules (readable, low error rate)

## Shell scripts

1. First line `#!/usr/bin/env bash`, then `set -Eeuo pipefail`.
   - Exception: `verify.sh` uses only `set -u`, so one failing check does not stop the rest.
2. Show where it failed: `trap 'echo "[FAILED] line ${LINENO}: ${BASH_COMMAND}" >&2' ERR`.
3. A **variable block** at the top holding every value from the parameter table. Use variables, never literals, below.
4. Call `step "<mark ID> <description>"` at each step so progress is visible.
5. Always quote variables: `"$NS"`, arrays `"${ARR[@]}"`.
6. If root is required, check first: `[[ $EUID -eq 0 ]] || { echo "run as root"; exit 1; }`.
7. One command per line. Break long commands with `\`, one option per line.
8. Comments explain why, not what.

## Idempotency (safe to run twice)

| Goal | Idempotent pattern |
|---|---|
| Create directory | `mkdir -p "$DIR"` |
| Add a config line | `grep -qxF "$LINE" "$FILE" \|\| echo "$LINE" >> "$FILE"` |
| Change a config value | `sed -i -E 's/^#?\s*PermitRootLogin\s+.*/PermitRootLogin no/' /etc/ssh/sshd_config`, append if absent |
| Create user | `id "$U" &>/dev/null \|\| useradd -m "$U"` |
| k8s resource | `kubectl apply -f -` (never `create`) |
| Namespace | `kubectl create ns "$NS" --dry-run=client -o yaml \| kubectl apply -f -` |
| iptables rule | `iptables -C ... 2>/dev/null \|\| iptables -A ...` |
| Service | `systemctl enable --now svc` |

## Editing config files

- Back up first: the template's `backup` function keeps the original as `<file>.orig`.
- After editing: **syntax check → restart**: `sshd -t && systemctl restart ssh`, `nginx -t && systemctl reload nginx`, `named-checkconf`, `apache2ctl configtest`, `visudo -c`.
- When overwriting with a heredoc, use `'EOF'` (quoted) so `$` is not expanded. Use unquoted `EOF` only when you need expansion.

## Kubernetes

- Manifests as heredocs: `kubectl apply -f - <<EOF`.
- Wait for readiness: `kubectl -n "$NS" rollout status deploy/"$D" --timeout=120s`, `kubectl wait --for=condition=Ready pod -l app=x -n "$NS" --timeout=120s`.
- `kubectl apply --dry-run=server -f -` catches field errors before applying.

## Network-device paste blocks

- One block (file) per device. Start with `enable`, `configure terminal`; end with `end`, `copy running-config startup-config` (press Enter at the prompt).
- Group interface config per interface and close with `exit`.
- If `% Invalid input` appears while pasting, later lines may run in the wrong mode. Keep sections short and reset the mode with `end` → `conf t` per section.
- Keep each paste under about 50 lines to avoid buffer overflow.

## Checks

```bash
bash -n script.sh
shellcheck -S warning script.sh
python3 -c 'import sys,yaml; list(yaml.safe_load_all(open(sys.argv[1])))' file.yaml
```
