# Network infrastructure security reference (PNETLab / Cisco IOS family)

The device OS is given by the task sheet (IOS, IOS-XE, IOU/IOL, vIOS, VyOS, FortiGate, pfSense ...). This page uses Cisco IOS. For another OS, translate the same concepts into its syntax and state the OS in the write-up.

## PNETLab tips

- Use the web console or telnet. If pasted lines shift, paste in short sections.
- **Save in two places**: (1) on the device, `copy running-config startup-config` (or `write memory`); (2) if needed, export the node config in PNETLab. **Wipe** erases the config — never press it.
- Stopping and starting a node boots from startup-config. Assume marking happens after a reboot and confirm the save.

## Paste block skeleton

```
enable
configure terminal
hostname R1
no ip domain-lookup
!
interface GigabitEthernet0/0
 description TO-SW1
 ip address 192.168.10.1 255.255.255.0
 no shutdown
 exit
!
end
copy running-config startup-config
```
- `no ip domain-lookup` stops a typo from hanging on a DNS lookup.
- Use interface names exactly as `show ip interface brief` shows them (Gi0/0, e0/0, ...).

## Topics, key config and checks

| Topic | Key config | Check |
|---|---|---|
| VLAN | `vlan 10` / `name SALES`; access: `switchport mode access`, `switchport access vlan 10` | `show vlan brief` |
| Trunk | `switchport trunk encapsulation dot1q` (only where required), `switchport mode trunk`, `switchport trunk allowed vlan 10,20`, `switchport trunk native vlan 999` | `show interfaces trunk` |
| Disable DTP | `switchport nonegotiate` | `show interfaces <if> switchport` |
| Unused ports | `shutdown` + unused VLAN | `show interfaces status` |
| Port security | `switchport port-security`, `maximum 2`, `violation restrict`, `mac-address sticky` (access mode only) | `show port-security interface <if>` |
| DHCP snooping | `ip dhcp snooping`, `ip dhcp snooping vlan 10`, `ip dhcp snooping trust` on uplinks | `show ip dhcp snooping` |
| DAI | `ip arp inspection vlan 10`, trust ports (needs snooping bindings) | `show ip arp inspection` |
| STP protection | `spanning-tree portfast`, `spanning-tree bpduguard enable` (access ports) | `show spanning-tree summary` |
| SSH | `ip domain-name x.local` → `crypto key generate rsa modulus 2048` → `ip ssh version 2` → `username admin privilege 15 secret <pw>` → `line vty 0 4`, `transport input ssh`, `login local` | `show ip ssh`; from another device `ssh -l admin <ip>` |
| Passwords | `enable secret`, `service password-encryption`, `security passwords min-length 8` | `show run \| include secret\|password` |
| Banner | `banner motd ^ text ^` (delimiter must not appear in the text) | `show banner motd` |
| Standard ACL | source only → apply near the destination | `show access-lists` (hit counters) |
| Extended ACL | source, destination, port → apply near the source | `show ip interface <if>` (direction) |
| VTY restriction | `access-class <ACL> in` under line vty | SSH from allowed and denied hosts |
| Static route | `ip route <net> <mask> <next-hop>` | `show ip route static` |
| OSPF | `router ospf 1`, `router-id x.x.x.x`, `network <net> <wildcard> area 0`, `passive-interface <if>` | `show ip ospf neighbor`, `show ip route ospf` |
| OSPF auth | per interface `ip ospf authentication message-digest`, `ip ospf message-digest-key 1 md5 <key>` | `show ip ospf interface <if>` |
| NAT/PAT | `ip nat inside/outside` on interfaces, `access-list 1 permit <inside net> <wc>`, `ip nat inside source list 1 interface <out-if> overload` | `show ip nat translations` (after traffic) |
| DHCP server | `ip dhcp excluded-address`, `ip dhcp pool`, `network`, `default-router`, `dns-server` | `show ip dhcp binding` |
| Logging/time | `logging host <ip>`, `logging trap informational`, `service timestamps log datetime msec`, `ntp server <ip>` | `show logging`, `show ntp status` |
| AAA | `aaa new-model` → `aaa authentication login default local` (create the user first; login changes immediately) | log in again to test |

## ACL mistakes

1. **Implicit deny any** at the end. Forgetting an allow also blocks routing protocols (OSPF), DHCP and management. Add `permit ospf any any` etc. first when needed.
2. **Wildcard mask** is the inverse of the subnet mask: /24 → `0.0.0.255`, /26 → `0.0.0.63`, single host → `host x.x.x.x`.
3. **Direction (in/out)** is relative to the interface. `in` on the source-side interface is usually clearest.
4. Order matters: first match wins. Specific rules first.
5. Named ACLs (`ip access-list extended WEB-ONLY`) are easier to edit by sequence number. To rewrite fully: `no ip access-list extended NAME`, then re-enter.
6. Applying the ACL (`ip access-group NAME in`) is often forgotten — an unapplied ACL does nothing.

## Verification format (per device)

Scripts cannot run on the device, so write `verify-<device>.md`:

| Mark ID | Device | Command | PASS when this appears |
|---|---|---|---|
| 2-1 | SW1 | `show vlan brief` | `10 SALES active Et0/1` |
| 2-4 | PC1 | `ping 192.168.20.10` | success (!!!!!) |
| 2-5 | PC2 | `ping 192.168.20.10` | failure (U.U.U or .....) — must be blocked |

Whatever can be checked from a Linux host (ping, ssh, curl) also goes into `verify.sh` as `check` / `check_fail`.
