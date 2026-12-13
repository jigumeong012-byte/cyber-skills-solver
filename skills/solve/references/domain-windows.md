# Windows Server reference (PowerShell, as Administrator)

One PowerShell line beats GUI clicks for command count and accuracy. Run in an elevated PowerShell.

## Basics

```powershell
Rename-Computer -NewName <name> -Restart
New-NetIPAddress -InterfaceAlias "<Ethernet>" -IPAddress <IP> -PrefixLength <24> -DefaultGateway <GW>
Set-DnsClientServerAddress -InterfaceAlias "<Ethernet>" -ServerAddresses <DNS>
```
- Interface names: `Get-NetAdapter`
- If an IP already exists: `Remove-NetIPAddress -InterfaceAlias "<Ethernet>" -Confirm:$false`, then retry

## AD DS (domain)

```powershell
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
Install-ADDSForest -DomainName <domain> -DomainNetbiosName <NETBIOS> -InstallDns -SafeModeAdministratorPassword (ConvertTo-SecureString '<pw>' -AsPlainText -Force) -Force
```
- Reboots automatically. Check: `Get-ADDomain`
- OUs, users, groups:
```powershell
New-ADOrganizationalUnit -Name <OU> -Path "DC=<a>,DC=<b>"
New-ADUser -Name <user> -SamAccountName <user> -Path "OU=<OU>,DC=<a>,DC=<b>" -AccountPassword (ConvertTo-SecureString '<pw>' -AsPlainText -Force) -Enabled $true
New-ADGroup -Name <group> -GroupScope Global -Path "OU=<OU>,DC=<a>,DC=<b>"
Add-ADGroupMember -Identity <group> -Members <user>
```
- Join a client: `Add-Computer -DomainName <domain> -Credential <domain>\Administrator -Restart`

## Account policy and auditing

```powershell
Set-ADDefaultDomainPasswordPolicy -Identity <domain> -MinPasswordLength 8 -ComplexityEnabled $true -MaxPasswordAge 90.00:00:00 -LockoutThreshold 5
auditpol /set /category:"Logon/Logoff" /success:enable /failure:enable
```
- Check: `Get-ADDefaultDomainPasswordPolicy`, `auditpol /get /category:*`

## GPO

```powershell
New-GPO -Name <GPO> | New-GPLink -Target "OU=<OU>,DC=<a>,DC=<b>"
Set-GPRegistryValue -Name <GPO> -Key "<HKLM\...>" -ValueName <name> -Type DWord -Value <value>
gpupdate /force
```
- Check on the client: `gpresult /r`

## DNS and DHCP servers

```powershell
Add-DnsServerPrimaryZone -Name <domain> -ZoneFile "<domain>.dns"
Add-DnsServerResourceRecordA -ZoneName <domain> -Name www -IPv4Address <IP>
Install-WindowsFeature DHCP -IncludeManagementTools
Add-DhcpServerv4Scope -Name <name> -StartRange <start> -EndRange <end> -SubnetMask <mask>
Set-DhcpServerv4OptionValue -ScopeId <net> -Router <GW> -DnsServer <DNS> -DnsDomain <domain>
Add-DhcpServerInDC -DnsName <FQDN> -IPAddress <IP>
```
- Check: `Resolve-DnsName www.<domain>`, `Get-DhcpServerv4Scope`

## Firewall and remoting

```powershell
New-NetFirewallRule -DisplayName "<name>" -Direction Inbound -Protocol TCP -LocalPort <port> -RemoteAddress <allowed IP> -Action Allow
Set-NetFirewallProfile -Profile Domain,Private,Public -Enabled True
Enable-PSRemoting -Force
```
- Check: `Get-NetFirewallRule -DisplayName "<name>" | Get-NetFirewallPortFilter`

| Symptom | Fix |
|---|---|
| DNS warning during `Install-ADDSForest` | usually safe to ignore; on failure check static IP and DNS pointing to itself |
| Join fails: `domain could not be contacted` | set the client's DNS to the DC's IP |
| GPO not applied | check the OU link → `gpupdate /force` → `gpresult /r` |
