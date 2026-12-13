# Linux network services reference (IP · DHCP · NAT · DNS · web · RADIUS · SFTP)

Built from real competition practice notes and the errors actually hit. File locations depend on the distribution (`cat /etc/os-release`).

## Common traps (seen in practice)

| Trap | Fix |
|---|---|
| Curly quotes `‘ ’ “ ”` in commands copied from a document | use straight quotes `' "` only; copy from code blocks |
| `sysctl restart x` | services use `systemctl restart x`; `sysctl` is for kernel parameters |
| Path typos `sites-enable`, `sites-enabledd` | `/etc/nginx/sites-enabled/` |
| FreeRADIUS `client.conf` | the file is `clients.conf` |
| Editing `/etc/pam_radius_auth.so` | the config is `/etc/pam_radius_auth.conf` (`.so` is the module) |
| bind `listen-on-v6 { none };` | semicolon inside too: `{ none; };` |
| Zone file path typo | `named-checkconf -z` catches it |

## IP and interfaces

Ubuntu (netplan) — IP, gateway, DNS and interface name in one file:

```bash
cat > /etc/netplan/00-installer-config.yaml <<'EOF'
network:
  version: 2
  ethernets:
    eth0:
      match: {macaddress: "<MAC>"}
      set-name: eth0
      addresses: [<IP>/<prefix>]
      routes: [{to: default, via: <GW>}]
      nameservers: {addresses: [<DNS>]}
EOF
chmod 600 /etc/netplan/*.yaml && netplan apply
```

Debian (`/etc/network/interfaces`):

```bash
cat > /etc/network/interfaces <<'EOF'
auto lo
iface lo inet loopback
auto <if>
iface <if> inet static
    address <IP>/<prefix>
    gateway <GW>
EOF
ifdown --force <if>; ifup <if>
```

- `eth0`-style names for all interfaces: `GRUB_CMDLINE_LINUX="net.ifnames=0 biosdevname=0"` in `/etc/default/grub` → `update-grub` → reboot
- Disable IPv6: add `ipv6.disable=1` to the same line (reboot), or sysctl `disable_ipv6=1` (all, default, lo)
- Check: `ip -br a`, `ip route | grep default`

## DHCP (isc-dhcp-server)

```bash
apt install -y isc-dhcp-server
cat > /etc/dhcp/dhcpd.conf <<'EOF'
authoritative;
default-lease-time 600;
max-lease-time 7200;
subnet <net> netmask <mask> {
    range <start> <end>;
    option routers <GW>;
    option domain-name-servers <DNS>;
    option domain-name "<domain>";
}
host <name> { hardware ethernet <MAC>; fixed-address <IP>; }
EOF
sed -i 's/^INTERFACESv4=.*/INTERFACESv4="<if1> <if2>"/' /etc/default/isc-dhcp-server
dhcpd -t -cf /etc/dhcp/dhcpd.conf && systemctl restart isc-dhcp-server
```

- Every listening interface's network needs a `subnet` declaration. For networks that get no leases use an empty one: `subnet <net> netmask <mask> { }`
- Firewall: `ufw allow in on <if> proto udp from any port 68 to any port 67`
- Relay (router): `apt install -y isc-dhcp-relay` → in `/etc/default/isc-dhcp-relay` set `SERVERS="<dhcp server>"`, `INTERFACES="<client side> <server side>"` → `systemctl restart isc-dhcp-relay`
- Client check: Windows `ipconfig /release` → `ipconfig /renew`; Linux `dhclient -v <if>`

| Symptom | Fix |
|---|---|
| `No subnet declaration for <if>` | add an empty `subnet { }` for that network |
| `Not configured to listen on any interfaces!` | check `INTERFACESv4` |

## NAT and forwarding (ufw)

```bash
echo 'net.ipv4.ip_forward=1' > /etc/sysctl.d/99-forward.conf && sysctl --system
sed -i '1i *nat\n:POSTROUTING ACCEPT [0:0]\n-A POSTROUTING -s <inside net>/<prefix> -o <outside if> -j MASQUERADE\nCOMMIT\n' /etc/ufw/before.rules
ufw route allow in on <inside if> out on <outside if>
ufw reload
```

- Keep the `*nat … COMMIT` block at the top of `before.rules` (before `*filter`). One `-A POSTROUTING` line per inside network.
- Check: `iptables -t nat -L POSTROUTING -n -v` (pkts grow after traffic)
- If ufw is off: `ufw enable` (allow SSH first)

## DNS (bind9)

```bash
apt install -y bind9
cat > /etc/bind/named.conf.options <<'EOF'
options {
    directory "/var/cache/bind";
    listen-on port 53 { 127.0.0.1; <server IP>; };
    listen-on-v6 { none; };
    allow-query { localhost; <allowed net>; };
    recursion yes;
    allow-recursion { localhost; <allowed net>; };
};
EOF
cat > /etc/bind/named.conf.local <<'EOF'
zone "<domain>" { type master; file "/etc/bind/db.<domain>"; };
zone "<reverse>.in-addr.arpa" { type master; file "/etc/bind/db.<reverse>"; };
EOF
cat > /etc/bind/db.<domain> <<'EOF'
$TTL 86400
@   IN SOA ns.<domain>. admin.<domain>. ( 2026010101 3600 1800 604800 86400 )
@   IN NS  ns.<domain>.
ns  IN A   <IP>
www IN A   <IP>
EOF
named-checkconf -z && systemctl restart named
```

- Reverse zone: `1 IN PTR ns.<domain>.`
- Trailing dot on FQDNs is required. Increase the SOA serial on every edit.
- Service name: `named` on Debian 12 / Ubuntu 22+ (`bind9` works as an alias)
- Firewall: `ufw allow 53` (UDP and TCP)
- Check: `dig @127.0.0.1 www.<domain> +short`, `dig @<IP> -x <IP> +short`

## Web (nginx)

```bash
apt install -y nginx
mkdir -p /etc/nginx/ssl /var/www/html/main
openssl req -x509 -nodes -newkey rsa:2048 -days 365 -subj "/CN=<domain>" -keyout /etc/nginx/ssl/site.key -out /etc/nginx/ssl/site.crt
cat > /etc/nginx/sites-available/site.conf <<'EOF'
server { listen 80; server_name <domain>; return 301 https://$host$request_uri; }
server {
    listen 443 ssl;
    server_name <domain>;
    root /var/www/html/main;
    index index.html;
    ssl_certificate     /etc/nginx/ssl/site.crt;
    ssl_certificate_key /etc/nginx/ssl/site.key;
    location / { try_files $uri $uri/ =404; }
}
EOF
ln -sf /etc/nginx/sites-available/site.conf /etc/nginx/sites-enabled/
nginx -t && systemctl reload nginx
```

Basic auth (no `htpasswd` needed):

```bash
printf 'admin:%s\n' "$(openssl passwd -apr1 '<password>')" > /etc/nginx/.htpasswd
chown root:www-data /etc/nginx/.htpasswd && chmod 640 /etc/nginx/.htpasswd
# inside the server block
location = /secure { auth_basic "<realm>"; auth_basic_user_file /etc/nginx/.htpasswd; try_files /secure.html =404; }
```

| Symptom | Fix |
|---|---|
| `Active: failed` | fix the line `nginx -t` reports; typos like `server index.html;` (→ `server_name`) |
| `/secure` returns 404 | `location = /secure` + `try_files /secure.html =404`; file must be under root |
| 401, error.log `user "admin" was not found` / `password mismatch` | regenerate `.htpasswd`; owner `root:www-data`, mode 640 |
| Only the default page | check links in `/etc/nginx/sites-enabled/`; remove `default` if needed |

- Check: `curl -I http://<domain>` (301), `curl -k https://<domain>`, `curl -u admin:<pw> http://<IP>:<port>/secure`

## SSH login via RADIUS (FreeRADIUS + pam_radius)

RADIUS server:

```bash
apt install -y freeradius
cat >> /etc/freeradius/3.0/clients.conf <<'EOF'
client <name> { ipaddr = <client IP>; secret = <secret>; }
EOF
echo '<user> Cleartext-Password := "<pw>"' >> /etc/freeradius/3.0/mods-config/files/authorize
freeradius -XC && systemctl restart freeradius
```

SSH server (RADIUS client):

```bash
apt install -y libpam-radius-auth
echo '<RADIUS server IP> <secret> 3' >> /etc/pam_radius_auth.conf
sed -i '1i auth sufficient pam_radius_auth.so' /etc/pam.d/sshd
id <user> &>/dev/null || adduser --disabled-password --gecos "" <user>
```

- A local account must exist (RADIUS checks the password).
- `sshd_config`: `UsePAM yes`, `KbdInteractiveAuthentication yes` (or `PasswordAuthentication yes`)
- Firewall on the RADIUS server: `ufw allow 1812/udp`
- Check: `radtest <user> <pw> 127.0.0.1 0 testing123` → `Access-Accept` (default localhost client secret is `testing123`)

## SFTP-only accounts (chroot)

```bash
groupadd -f sftpusers; useradd -m -G sftpusers -s /usr/sbin/nologin <user>
mkdir -p /sftp/<user>/upload && chown root:root /sftp/<user> && chmod 755 /sftp/<user> && chown <user>: /sftp/<user>/upload
sed -i 's|^Subsystem.*sftp.*|Subsystem sftp internal-sftp|' /etc/ssh/sshd_config
cat >> /etc/ssh/sshd_config <<'EOF'
Match Group sftpusers
    ChrootDirectory /sftp/%u
    ForceCommand internal-sftp
    AllowTcpForwarding no
    X11Forwarding no
EOF
sshd -t && systemctl restart ssh
```

- The chroot directory must be **root-owned, mode 755** (otherwise `bad ownership or modes for chroot directory`). Write into a subfolder.
- Keep the `Match` block at the end of the file.
- Check: `sftp <user>@<IP>` works; `ssh <user>@<IP>` gets no shell
