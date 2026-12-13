# Linux server security reference

Check the distribution: `cat /etc/os-release`. Package and service names differ (ssh/sshd, apache2/httpd, ufw/firewalld).

## Topics, key points and checks

| Topic | Key point | Check |
|---|---|---|
| SSH | `/etc/ssh/sshd_config` (files in `sshd_config.d/*.conf` are read first and can win): `PermitRootLogin no`, `PasswordAuthentication no`, `Port`, `AllowUsers`, `MaxAuthTries` | `sshd -t` → `systemctl restart ssh(d)`; effective values: `sshd -T \| grep -i permitrootlogin` |
| Accounts | `useradd -m -s /bin/bash`, `passwd -l`, `usermod -aG`, `chage -M 90` | `id user`, `chage -l user`, `getent passwd` |
| sudo | file in `/etc/sudoers.d/`, mode 440, `visudo -cf <file>` | `sudo -l -U user` |
| Password policy | `/etc/security/pwquality.conf` (minlen ...), `/etc/login.defs` (PASS_MAX_DAYS — new accounts only) | grep the values |
| Lockout | `pam_faillock` (`/etc/security/faillock.conf`) | `faillock --user u` |
| File permissions | `chmod 600`, `chown root:root`; find SUID: `find / -perm -4000 -type f 2>/dev/null` | `stat -c '%a %U %G' <file>` |
| Firewall (nftables) | policy in `/etc/nftables.conf` → `nft -c -f` → `systemctl enable --now nftables` | `nft list ruleset` |
| Firewall (iptables) | allow `ESTABLISHED,RELATED` and SSH **before** `-P INPUT DROP`; save with `netfilter-persistent save` | `iptables -S`, `iptables -L -n -v` |
| ufw | `ufw default deny incoming`, `ufw allow from <ip> to any port 22 proto tcp`, `ufw enable` | `ufw status numbered` |
| Services | `systemctl enable --now`; unneeded: `disable --now` / `mask` | `systemctl is-enabled x`, `ss -tlnup` |
| Web server | hide version (`server_tokens off;` / `ServerTokens Prod`), no directory listing, TLS | `nginx -t`, `curl -I` |
| Logging | rsyslog rules in `/etc/rsyslog.d/*.conf`; remote: `*.* @@<ip>:514` | `logger test`, then check the target file |
| Audit | auditd rules in `/etc/audit/rules.d/*.rules` → `augenrules --load` | `auditctl -l`, `ausearch -k <key>` |
| fail2ban | `/etc/fail2ban/jail.local` (never edit jail.conf) | `fail2ban-client status sshd` |
| Kernel params | `/etc/sysctl.d/99-x.conf` → `sysctl --system` | `sysctl <key>` |
| cron | files in `/etc/cron.d/` include a user field, mode 644 | cron logs via `journalctl -u cron` |

## Common mistakes

1. Setting the firewall default to DROP over SSH and losing the session → add allow rules first, or work from the console.
2. Settings in `sshd_config.d/` (e.g. a cloud image's `PasswordAuthentication yes`) override your change → confirm with `sshd -T`.
3. Editing a config file without restarting the service.
4. Settings that vanish on reboot (iptables, `sysctl -w`, `ip addr add`) → persist them.
5. Fixing permission digits (e.g. 640) but missing a required owner/group.

## IDS (Suricata)

```bash
cp /etc/suricata/suricata.yaml /etc/suricata/suricata.yaml.bak
sed -i -e 's/interface: eth0/interface: <iface>/' -e 's/- suricata\.rules/- local.rules/' /etc/suricata/suricata.yaml
echo 'alert icmp any any -> any any (msg:"ICMP"; sid:1000001;)' > /var/lib/suricata/rules/local.rules
suricata -T -c /etc/suricata/suricata.yaml && systemctl enable --now suricata
```
- Check: `systemctl is-active suricata` → `active`. Alerts: `/var/log/suricata/fast.log`
- After changing only rules: `systemctl reload suricata` (usually not counted as a restart)
- `sid` must be unique, 1000000 or higher
