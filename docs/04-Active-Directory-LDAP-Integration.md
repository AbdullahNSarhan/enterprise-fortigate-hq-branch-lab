# 04 — Active Directory, DNS, IIS & Dual-Site LDAP Integration

## 1. Windows Server 2016 Domain Controller (`WinServer` — `10.1.50.10`)
Instead of mock scripts, the lab runs a genuine **Windows Server 2016** Active Directory Domain Controller in `VLAN50-SRV`:
- **Static IP Configuration:** `10.1.50.10/24`, Gateway `10.1.50.1`, Primary DNS `127.0.0.1` (`DHCP Enabled: No`).
- **Active Directory Domain:** `corp.local` (NetBIOS: `CORP`).
- **Microsoft DNS:** Authoritative for `corp.local` with upstream forwarder `8.8.8.8` for external resolution.
- **Organizational Unit & Security Groups (`OU=CorpUsers,DC=corp,DC=local`):**
  - `CN=IT-Admins,OU=CorpUsers,DC=corp,DC=local` → member `admin.it`
  - `CN=HR-Users,OU=CorpUsers,DC=corp,DC=local` → member `ahmed.hr`
  - `CN=Sales-Users,OU=CorpUsers,DC=corp,DC=local` → member `sara.sales`
- **Windows IIS Web Server:** Hosts the **Corp Enterprise Intranet Portal** on TCP port `80` (reachable internally at `http://10.1.50.10` from both HQ & Branch over IPsec VPN, and externally via `VIP-Corp-Portal` at `http://192.168.204.201:8080`).
- **Browser:** Google Chrome Enterprise 64-bit installed via MSI.

---

## 2. Windows 10 Enterprise LTSC Domain Client (`Win-HR-VLAN10` — `10.1.10.101`)
- Built unattended from official **Windows 10 Enterprise LTSC 2021 Evaluation (64-bit)** (lightweight, zero bloatware, `3 GB RAM`, `2 vCPU`, KVM `-cpu host`).
- **Static IP:** `10.1.10.101/24`, Gateway `10.1.10.1`, DNS `10.1.50.10`.
- **Domain Membership:** Joined to `corp.local` as `WIN10-HR`; supports native domain sign-in (`CORP\ahmed.hr`, `CORP\admin.it`).
- **Browser:** Google Chrome preinstalled for live Web Filter & Intranet Portal testing.

---

## 3. Dual-Site FortiGate LDAP Integration (HQ + Branch over IPsec VPN)
Both **HQ (`FW1`/`FW2`)** and **Branch (`FW3-BR`)** FortiGates are bound directly to `WinServer` (`10.1.50.10:389`):

| Parameter | HQ (`FW1` / `FW2`) | Branch (`FW3-BR`) |
|---|---|---|
| **LDAP Server Object** | `CORP-LDAP` | `CORP-LDAP` |
| **Server IP / Port** | `10.1.50.10` / TCP `389` | `10.1.50.10` / TCP `389` (routed over `Overlay-VPN`) |
| **Source IP** | `10.1.50.1` (`VLAN50-SRV`) | `10.2.10.1` (`VLAN10-BR-HR`, permitted in `Branch-to-HQ-VPN`) |
| **CN Identifier** | `sAMAccountName` | `sAMAccountName` |
| **Distinguished Name** | `dc=corp,dc=local` | `dc=corp,dc=local` |
| **Bind Type / Account** | `regular` / `CORP\Administrator` (`<AD_BIND_PASSWORD>`) | `regular` / `CORP\Administrator` (`<AD_BIND_PASSWORD>`) |
| **Mapped AD Groups** | `LDAP-IT-Admins`, `LDAP-HR-Users`, `LDAP-Sales-Users` | `LDAP-IT-Admins`, `LDAP-HR-Users`, `LDAP-Sales-Users` |

> **Why `source-ip` Matters:** Without `set source-ip`, FortiGate originates local-out LDAP binds from the WAN or tunnel interface IP, which either fails firewall policy matching on `FW1` or lacks a return route. Pinning `10.1.50.1` (HQ) and `10.2.10.1` (Branch) ensures deterministic, sub-4 ms LDAP authentication across the IPsec tunnel.
