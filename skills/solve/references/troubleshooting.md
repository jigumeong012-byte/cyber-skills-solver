# "If it fails" sections and extra commands by area

Every step gets an "If it fails" section. Format: **symptom → cause → diagnostic command → fix command**.
Write the symptom as the exact string the user will see (error message, status), so it is easy to find.

```
Symptom: `Active: failed (Result: exit-code)`
Cause:   syntax error in the config file
Check:   sudo nginx -t ; sudo journalctl -u nginx -n 30 --no-pager
Fix:     correct the reported line → sudo nginx -t → sudo systemctl restart nginx
```

Give at least two symptoms per step, chosen from what actually goes wrong at that step. The tables below are a starting point.

## Common (Linux services)

| Symptom | Check | Fix direction |
|---|---|---|
| `Active: failed` | `systemctl status <svc> -l --no-pager`, `journalctl -u <svc> -n 50 --no-pager` | fix the line the log points to → syntax check → restart |
| Port not listening | `ss -tulnp \| grep <port>` | listen address/port of the service, firewall |
| Unreachable from outside | `ufw status numbered` / `nft list ruleset` / `iptables -L -n -v` | add allow rule, check rule order |
| Name resolution fails | `dig @<dns> <name> +short`, `resolvectl status`, `cat /etc/resolv.conf` | DNS server/zone file, client DNS settings |
| Settings gone after reboot | `systemctl is-enabled <svc>`, `sysctl <key>` | `enable`, write to a persistent file |
| Permission denied | `ls -l`, `namei -l <path>`, "denied" in `journalctl` | owner/permissions, AppArmor logs |
| No network | `ip a`, `ip r`, `ping -c2 <gateway>`, `netplan try` | netplan config / interface names, routes |

## Kubernetes / k3s / Cilium

| Symptom | Check | Fix direction |
|---|---|---|
| Node `NotReady` | `kubectl describe node <n>`, `journalctl -u k3s -n 50` | CNI missing / flannel not disabled, Cilium status |
| Pod `Pending` | Events in `kubectl describe pod <p> -n <ns>` | resources, node selector, PVC, taints |
| `ImagePullBackOff` | `kubectl describe pod`, `k3s ctr images ls \| grep <image>` | image name typo; offline: `k3s ctr images import`, `imagePullPolicy` |
| `CrashLoopBackOff` | `kubectl logs <p> -n <ns> --previous` | app config, securityContext permissions |
| `cilium status` errors | `cilium status --verbose`, `kubectl -n kube-system logs ds/cilium` | install values, `cilium-operator` state |
| Traffic that should pass is blocked | `hubble observe -n <ns> --verdict DROPPED`, `cilium endpoint list` | label typo, namespace label, missing DNS egress |
| Traffic that should be blocked passes | `kubectl get cnp,netpol -A`, `kubectl describe cnp <n> -n <ns>` | selector misses the pod, policy in the wrong namespace |
| Service name does not work | `kubectl get svc,endpoints -n <ns>`, `nslookup <svc>` inside a pod | selector vs pod labels, CoreDNS state |
| `Forbidden` (RBAC) | `kubectl auth can-i <verb> <resource> --as=... -n <ns>` | namespace, subject and apiGroups in Role/Binding |

## Network devices (Cisco IOS)

| Symptom | Check | Fix direction |
|---|---|---|
| `% Invalid input` | look at the prompt mode | enter the right mode and retype; check OS syntax |
| Interface down | `show ip interface brief`, `show interfaces <if>` | `no shutdown`, PNETLab link |
| ping fails | `show ip route`, `show arp`, path on the far device | gateway, static route, routing protocol |
| No OSPF neighbor | `show ip ospf interface`, `debug ip ospf adj` (then `undebug all`) | area, network statements, auth key, hello mismatch, passive |
| ACL has no effect / blocks too much | `show access-lists` (counters), `show ip interface <if> \| include access list` | direction, interface, rule order, implicit deny |
| SSH refused | `show ip ssh`, `show run \| section line vty` | domain name, RSA key, `transport input ssh`, `login local` |
| Trunk not up | `show interfaces trunk`, `show interfaces <if> switchport` | mode, encapsulation, allowed and native VLAN on both ends |
| NAT not working | `show ip nat translations`, `show ip nat statistics` | inside/outside, ACL range, default route |
| Config gone after reboot | `show startup-config` | `copy running-config startup-config` |
