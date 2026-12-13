#!/usr/bin/env bash
# =====================================================================
#  Apply script — <task name>
#  Run on: <e.g. master node, as root>
#  Idempotent: safe to run more than once.
#  Usage: bash apply.sh
# =====================================================================
set -Eeuo pipefail
trap 'echo "[FAILED] line ${LINENO}: ${BASH_COMMAND}" >&2' ERR

# ----- Parameters (copied from the task sheet; edit only here) ------------------------
NS="web"
APP="web"
IMAGE="nginx:1.27"        # image name exactly as provided
# ---------------------------------------------------------------------

STEP_NO=0
step() {  # step "<mark ID> <description>"
  STEP_NO=$((STEP_NO + 1))
  printf '\n\e[1m==> [%02d] %s\e[0m\n' "$STEP_NO" "$1"
}

backup() {  # backup <file>  — keep the original once as <file>.orig
  [[ -f "$1" && ! -f "$1.orig" ]] && cp -a "$1" "$1.orig"
  return 0
}

ensure_line() {  # ensure_line <file> <exact line>  — append only if missing
  grep -qxF -- "$2" "$1" 2>/dev/null || echo "$2" >> "$1"
}

need_root() { [[ $EUID -eq 0 ]] || { echo "run as root" >&2; exit 1; }; }

# =====================================================================
need_root

step "1-1 create namespace $NS"
# apply instead of create: no error if it already exists.
kubectl create namespace "$NS" --dry-run=client -o yaml | kubectl apply -f -

step "1-2 deploy $APP"
kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: ${APP}
  namespace: ${NS}
spec:
  replicas: 1
  selector:
    matchLabels: {app: ${APP}}
  template:
    metadata:
      labels: {app: ${APP}}
    spec:
      containers:
      - name: ${APP}
        image: ${IMAGE}
        imagePullPolicy: IfNotPresent
        ports:
        - containerPort: 80
EOF
kubectl -n "$NS" rollout status deploy/"$APP" --timeout=120s

echo
echo "Done. Now run verify.sh."
