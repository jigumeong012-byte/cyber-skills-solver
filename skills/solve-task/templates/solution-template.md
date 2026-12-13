# <Task name> solution

> Based on: task sheet <file/version>, marking sheet <file/version>
> Environment: <OS/version, devices, nodes>

## 0. Notes

- [CONFLICT] task sheet vs marking sheet: <mark ID — how it was handled> (or "none")
- [CHECK] values to confirm: <unreadable values etc.> (or "none")
- Run order: `apply.sh` → `verify.sh` (network devices: paste `apply-<device>.txt` → check `verify-<device>.md`)

## 1. Parameters

| Item | Value | Source |
|---|---|---|
| Namespace | `web` | task sheet p.3 |
| Policy name | `allow-web-to-db` | chosen |

## 2. Requirement matrix

| Mark ID | Points | Marking item | Task-sheet source | How it is marked | Step | verify check | State |
|---|---|---|---|---|---|---|---|

## 3. Steps

### 1-1 Create namespace web

Why: a namespace isolates resources; the marker checks that it exists.

```bash
root@master:~# kubectl create namespace web
```

Check:

```bash
root@master:~# kubectl get ns web
NAME   STATUS   AGE
web    Active   5s        # PASS when STATUS is Active
```

If it fails:

| Symptom | Cause | Check | Fix |
|---|---|---|---|
| `The connection to the server localhost:8080 was refused` | kubeconfig not set | `echo $KUBECONFIG` | `export KUBECONFIG=/etc/rancher/k3s/k3s.yaml` |
| `Error from server (AlreadyExists)` | already created (harmless) | `kubectl get ns web` | continue; the script uses `apply`, so this does not occur |

### 1-2 ...

## 4. Persistence (survives reboot)

| Target | How it is saved | Check |
|---|---|---|

## 5. Self-grading

Run `bash verify.sh` and confirm every item is PASS. For a FAIL, read the five lines printed under it and return to that step.
