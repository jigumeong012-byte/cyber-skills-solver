# Kubernetes / k3s / Cilium reference

Check versions first: `k3s --version`, `kubectl version`, `cilium version`. Option names can change between versions, so the versions and files provided by the task sheet win.

## k3s basics

- kubeconfig: `/etc/rancher/k3s/k3s.yaml` (for a normal user, `export KUBECONFIG=...` or copy to `~/.kube/config` with mode 600).
- To use Cilium as the CNI, disable k3s's default CNI (flannel) and built-in network policy:
  `--flannel-backend=none --disable-network-policy` (via `INSTALL_K3S_EXEC` or `/etc/rancher/k3s/config.yaml`).
  ```yaml
  flannel-backend: none
  disable-network-policy: true
  # if the task asks: disable: [traefik], cluster-cidr: "10.42.0.0/16"
  ```
- After changes: `systemctl restart k3s` (workers: `k3s-agent`).
- Common mistake: installing Cilium without disabling flannel → broken pod IPs/policies. Without a CNI the node stays `NotReady`.

## Cilium install and status

- `cilium status --wait` — every component OK.
- `cilium install --version <ver> --set <key>=<value>` or Helm. Pass the task's values (IPAM mode, pod CIDR, kubeProxyReplacement, Hubble) exactly via `--set`.
- `cilium config view` shows what is actually applied.
- Hubble: `cilium hubble enable`, `hubble observe --namespace <ns> --verdict DROPPED` — the first tool for policy debugging.
- `cilium connectivity test` is slow and creates test namespaces. Do not run it right before marking; clean up `cilium-test*` namespaces afterwards.

## Network policy — the most common source of lost points

### NetworkPolicy vs CiliumNetworkPolicy (CNP)

| | NetworkPolicy | CiliumNetworkPolicy |
|---|---|---|
| Selector | `podSelector` | `endpointSelector` |
| Ingress source | `from: - podSelector / namespaceSelector` | `ingress: - fromEndpoints:` |
| Ports | `ports: - port: 80, protocol: TCP` | `toPorts: - ports: - port: "80"  protocol: TCP` (port is a string) |
| L7 (HTTP path/method) | no | `toPorts[].rules.http: - method: GET  path: "/api/.*"` |
| FQDN | no | `toFQDNs: - matchName: ...` (needs a DNS rule) |
| Cluster-wide | no | `CiliumClusterwideNetworkPolicy` (CCNP) |

If the marking sheet names a kind ("using a CiliumNetworkPolicy"), use exactly that kind. Otherwise use CNP only when L7/FQDN is needed.

### Rules

- Once **any** policy selects an endpoint, that direction (ingress/egress) becomes allow-list only.
- When you restrict egress, **allow DNS explicitly**, or name resolution fails and every connection looks broken.
  ```yaml
  egress:
  - toEndpoints:
    - matchLabels:
        k8s:io.kubernetes.pod.namespace: kube-system
        k8s-app: kube-dns
    toPorts:
    - ports:
      - port: "53"
        protocol: ANY
      rules:
        dns:
        - matchPattern: "*"   # required when using toFQDNs
  ```
- To select pods in another namespace in a CNP, add `k8s:io.kubernetes.pod.namespace: <ns>` to `matchLabels`. Without it, only the policy's own namespace matches.
- In a NetworkPolicy, `namespaceSelector` and `podSelector` in **one** list item mean AND; in **two** items (two dashes) they mean OR. One indent changes the meaning.
- Default deny example:
  ```yaml
  apiVersion: cilium.io/v2
  kind: CiliumNetworkPolicy
  metadata: {name: default-deny, namespace: web}
  spec:
    endpointSelector: {}
    ingress: [{}]   # an empty rule enables enforcement with nothing allowed
    egress: [{}]
  ```
  Behaviour can vary by version, so always verify both allowed and denied traffic with real curl. For the standard form use NetworkPolicy with `podSelector: {}` and `policyTypes: [Ingress, Egress]`.
- Confirm with `kubectl get cnp -A`, `kubectl describe cnp <name> -n <ns>`, and the POLICY column in `cilium endpoint list`.

## Connectivity checks

```bash
# temporary client pod (only images provided by the task)
kubectl -n "$SRC_NS" run tmp-client --image="$CLIENT_IMAGE" --restart=Never --command -- sleep 3600
kubectl -n "$SRC_NS" wait --for=condition=Ready pod/tmp-client --timeout=60s
# allowed
kubectl -n "$SRC_NS" exec tmp-client -- curl -s -o /dev/null -w '%{http_code}' -m 3 http://svc.ns.svc.cluster.local
# blocked: must time out
kubectl -n "$OTHER_NS" exec tmp-client -- curl -s -m 3 http://svc.ns.svc.cluster.local
```
- Always pass a timeout (`-m 3`), or deny checks never finish.
- L7 denials connect and return **HTTP 403** (not a drop). Match what the marking sheet expects (403 vs timeout).
- Delete test pods afterwards (`kubectl delete pod tmp-client --now`). Do not leave them in marked namespaces.

## Other common security items

| Topic | Key point / check |
|---|---|
| RBAC | Role/RoleBinding (namespaced) vs ClusterRole/ClusterRoleBinding. Check: `kubectl auth can-i get pods -n web --as=system:serviceaccount:web:sa1` |
| ServiceAccount token | `automountServiceAccountToken: false` |
| Pod Security Admission | namespace label `pod-security.kubernetes.io/enforce=restricted` (+ `enforce-version`). Check: a violating pod is rejected |
| securityContext | `runAsNonRoot: true`, `allowPrivilegeEscalation: false`, `readOnlyRootFilesystem: true`, `capabilities.drop: ["ALL"]`, `seccompProfile.type: RuntimeDefault` |
| Secret | `kubectl create secret generic ... --from-literal`, env or volume mount. base64 is not encryption |
| Resource limits | `resources.requests/limits`, `LimitRange`, `ResourceQuota` |
| Audit log | k3s: `kube-apiserver-arg: [audit-log-path=..., audit-policy-file=...]` in config.yaml, then restart |
| Images | local images: `imagePullPolicy: IfNotPresent` / `Never`; k3s import: `k3s ctr images import <tar>` |

## Traps confirmed on a real VM

| Trap | Result | Prevention |
|---|---|---|
| No `gateway` in the interfaces file | k3s does not start | add `gateway <IP>`; check `ip route \| grep default` |
| Empty `/etc/resolv.conf` | CoreDNS fails | write a resolv file and set k3s `resolv-conf: <file>` |
| New hostname missing from `/etc/hosts` | sudo is slow | update the `127.0.1.1` line |
| IPv6 left on `lo` | IP item scores 0 (inet6 remains) | sysctl `disable_ipv6=1` for `all`, `default`, `lo` and the interface |
| Secrets created before encryption is on | "no plaintext" item scores 0 | start k3s with `secrets-encryption: true`, then create Secrets |
| swap returns after reboot | host item scores 0 | `swapoff -a` + comment out in fstab + `systemctl daemon-reload` |
| Overwriting k3s config.yaml | existing settings lost | append with `cat >> config.yaml` |
| Missing `--dry-run=client -o yaml` on imperative generation | "YAML file generated" item scores 0 | `D='--dry-run=client -o yaml'` and add `$D` to every generate line |
| Ingress via defaultBackend | unreliable | use `rules` |
| runAsUser only at Pod level | security item at risk | set it in both Pod and container securityContext |
| ingress-nginx default ssl-redirect | HTTP returns 308 → HTTP item scores 0 | annotation `nginx.ingress.kubernetes.io/ssl-redirect: "false"` (quoted) |
| readOnlyRootFilesystem without /tmp | CrashLoopBackOff | emptyDir at `/tmp` |
| Space after the colon in an image tag (`mariadb: 10.11`) | YAML error | no space inside names |
| Only `--dry-run=server`, never applied | resources missing, several items lost | run the real `apply` after the check passes |
| Working as root in `~/project` | wrong location | `su - <user>` first when the task names a user |
| alias `k` after reboot | command not found | use `kubectl` |
| Restart limits | penalty | `reload` often does not count; restart once at the end |

## Useful checks and patterns

- Ingress controller on node ports 80/443: `kubectl -n ingress-nginx patch deploy ingress-nginx-controller -p '{"spec":{"template":{"spec":{"hostNetwork":true,"dnsPolicy":"ClusterFirstWithHostNet"}}}}'`
- Secret stored in plaintext? `grep -a '<password>' /var/lib/rancher/k3s/server/db/state.db; echo $?` → `1` means no plaintext
- Encryption status: `k3s secrets-encrypt status | head -2` → `Enabled`
- Secret values: `kubectl get secret <s> -n <ns> -o go-template='{{range $k,$v := .data}}{{$k}}={{$v|base64decode}}{{"\n"}}{{end}}'`
- Deny check from a pod: `kubectl exec -n <ns> <pod> -- sh -c 'timeout 5 nc <svc>.<ns> <port> </dev/null; echo EXIT=$?'` → non-zero `EXIT` means blocked
- Hubble drops: `kubectl -n kube-system exec ds/cilium -- hubble observe --verdict DROPPED --namespace <ns> --last 5`
- `field is immutable` → `kubectl delete -f <file>` then apply again

## Reading error messages

| Message | Meaning |
|---|---|
| `unknown field "X"` | misspelled key (`sepc`, `prots`, `fromEndPoints`) |
| `mapping values are not allowed` | a colon where none is allowed (`mariadb: 10.11`) |
| `did not find expected ',' or '}'` | broken `{ }` |
| `no matches for kind "X"` | kind case (`CiliumNetWorkPolicy`) |
| `namespaces "X" not found` | namespace typo or not created |
| `line N` | the real mistake is on that line or one or two lines above |
