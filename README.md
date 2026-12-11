# Enterprise FortiGate HQ + Branch Network & Security Lab

![FortiOS](https://img.shields.io/badge/FortiOS-v7.0.10-EE3124?style=flat-square&logo=fortinet&logoColor=white)
![PNETLab](https://img.shields.io/badge/Platform-PNETLab-0A66C2?style=flat-square)
![Cisco IOS](https://img.shields.io/badge/Switching-Cisco%20IOL%20L2%2FL3-1BA0D7?style=flat-square&logo=cisco&logoColor=white)
![Active Directory](https://img.shields.io/badge/Identity-Windows%20Server%202016%20AD%20DS-0078D6?style=flat-square&logo=windows&logoColor=white)
![SD-WAN](https://img.shields.io/badge/WAN-Two--Tier%20SD--WAN%20%2B%20IPsec%20IKEv2-2EA043?style=flat-square)
![License](https://img.shields.io/badge/License-MIT-lightgrey?style=flat-square)

A production-style, end-to-end **Enterprise Network Security Architecture** built and live-verified in **PNETLab**, interconnecting a **Headquarters (HQ)** site protected by an **Active-Passive FortiGate HA Cluster** with a **Remote Branch** site over **Dual-ISP Route-Based IPsec VPN (IKEv2)** and **Two-Tier SD-WAN** (strict Primary/Backup with automatic failback), integrated with a live **Windows Server 2016 Active Directory (`corp.local`)**, **Windows 10 Enterprise LTSC** domain client, and **browser-equipped WebTerm endpoints** across every VLAN.

> **Security Note:** All passwords, pre-shared keys (PSKs), and bind secrets have been intentionally redacted (`<REDACTED_...>`) from all configuration files and documentation in this repository.

## Project Team

This lab is a collaborative project. The following GitHub accounts are part of the project team and have been identified as repository collaborators:

- [@AbdullahNSarhan](https://github.com/AbdullahNSarhan) — Repository Owner
- [@Amin573](https://github.com/Amin573) — Project Collaborator
- [@mostafa0badawy](https://github.com/mostafa0badawy) — Project Collaborator
- [@yousefmohamedmehrez-afk](https://github.com/yousefmohamedmehrez-afk) — Project Collaborator

> **Contributor graph note:** GitHub's Contributors graph is generated from commits attributed to each GitHub account. Listing a team member here identifies their project role; it does not manufacture or reassign commit history.


---
---
---


## Architecture Overview

### PNETLab Physical Topology

The following screenshot shows the lab topology as built in PNETLab, including the HQ FortiGate HA pair, the Branch FortiGate, both ISP paths, Cisco switching, and the connected test endpoints.

![Enterprise FortiGate HQ and Branch PNETLab topology](assets/enterprise-fortigate-hq-branch-topology.png)

*Figure 1 — PNETLab topology screenshot for the Enterprise FortiGate HQ + Branch lab.*

### Logical Architecture Overview

```mermaid
flowchart TB
    Internet["Internet / VMnet8 Gateway<br/>192.168.204.2"]

    subgraph ISPs["Dual-ISP Underlay"]
        R5["R5-WE (ISP-1 Primary)<br/>L2 Transparent Bridge<br/>192.168.204.0/24"]
        R4["R4-VDF (ISP-2 Backup)<br/>L3 + NAT Overload<br/>172.16.100.0/24"]
    end

    Internet --- R5
    Internet --- R4

    subgraph HQ["Headquarters (HQ) — 10.1.0.0/16"]
        FW1["FW1 (Primary, Prio 200)<br/>WAN1: 192.168.204.201<br/>WAN2: 172.16.100.2<br/>Lo-HQ: 10.1.255.1"]
        FW2["FW2 (Secondary, Prio 100)<br/>Active-Passive HA (HQ-HA)<br/>Session Pickup + Override"]
        FW1 <==>|"Dual Heartbeat<br/>port3 / port4"| FW2

        R6["R6 — HQ LAN Switch<br/>STP Root (Prio 4096)"]
        R7["R7 — HQ Server Switch<br/>STP Secondary (Prio 8192)"]

        FW1 --- R6
        FW2 --- R6
        FW1 --- R7
        FW2 --- R7
        R6 --- R7

        HR["Win-HR-VLAN10<br/>Windows 10 LTSC + Chrome<br/>10.1.10.101 (corp.local)"]
        IT["Webterm-IT-VLAN20<br/>Firefox (IT Admin Full Access)<br/>10.1.20.100"]
        SALES["Webterm-Sales-VLAN30<br/>Firefox (Web Filter Enforced)<br/>10.1.30.100"]
        FIN["Webterm-Finance-VLAN40<br/>Firefox (Web Filter Enforced)<br/>10.1.40.100"]
        SRV["WinServer (AD DS + DNS + IIS)<br/>corp.local + Chrome Enterprise<br/>10.1.50.10"]

        R6 --- HR
        R6 --- IT
        R6 --- SALES
        R6 --- FIN
        R7 --- SRV
    end

    subgraph BR["Branch Office — 10.2.0.0/16"]
        FW3["FW3-BR (Branch FortiGate)<br/>WAN1: 192.168.204.203<br/>WAN2: 172.16.100.3<br/>Lo-BR: 10.2.255.1"]
        R13["R13 — Branch LAN Switch<br/>VLAN 10 & VLAN 30"]
        BR_HR["Webterm-BR-HR<br/>10.2.10.102"]
        BR_SALES["Webterm-BR-Sales<br/>10.2.30.100"]

        FW3 --- R13
        R13 --- BR_HR
        R13 --- BR_SALES
    end

    R5 --- FW1
    R5 --- FW2
    R5 --- FW3
    R4 --- FW1
    R4 --- FW2
    R4 --- FW3

    FW1 -.->|"Overlay-VPN: VPN-WE (Primary) & VPN-VDF (Backup)<br/>IKEv2 + SD-WAN SLA + Branch LDAP over VPN"| FW3
```

---

## Key Features Implemented & Live-Verified

| Domain | Feature | Implementation Highlights |
|---|---|---|
| **High Availability** | Active-Passive FortiGate HA (`HQ-HA`) | `FW1` (Priority `200`) + `FW2` (Priority `100`), dual heartbeat (`port3`/`port4`), `session-pickup enable`, `override enable`, monitored WAN/LAN trunks (`port1`, `port2`, `port5`, `port6`). Verified `in-sync`. |
| **Dual-ISP SD-WAN** | Two-Tier Underlay + Overlay SD-WAN | `Underlay-WAN` (`port1` WE Primary / `port2` VDF Backup) & `Overlay-VPN` (`VPN-WE` Primary / `VPN-VDF` Backup) with strict Primary/Backup manual steering, `snat-route-change enable`, `Internet_SLA` & `VPN_SLA` health checks (`0%` loss, `~1.1 ms`), and automatic failback in 3–5 seconds. |
| **Site-to-Site VPN** | Dual Route-Based IPsec (IKEv2) | Redundant `VPN-WE` (`10.254.1.0/30`) & `VPN-VDF` (`10.254.2.0/30`) tunnels with DH Group 14, auto-negotiate, and distance-254 **blackhole routes** to prevent private subnet leakage if both tunnels drop. |
| **Segmentation & L2** | Multi-VLAN 802.1Q + Rapid-PVST | 5 HQ VLANs (`10` HR, `20` IT, `30` Sales, `40` Finance, `50` Servers) + 2 Branch VLANs (`10` BR-HR, `30` BR-Sales), STP Root (`R6`, prio `4096`) & Secondary (`R7`, prio `8192`), PortFast on access ports. |
| **Security & UTM** | Flow-Based NGFW Inspection | Role-based policies separating **IT Admins** (full internet/LAN access) from **Employees & Branch Users** (strict `HTTP/HTTPS/DNS/PING` + `WF-Corp` 16-entry Static URL Filter, `AV-Corp`, `IPS-Corp`, `AppCtrl-Corp`, `DNS-Corp`, `certificate-inspection`). |
| **Identity & AD** | Real Active Directory + Dual-Site LDAP | Windows Server 2016 Domain Controller (`corp.local`) with DNS + IIS (`Corp Enterprise Intranet Portal`), `OU=CorpUsers` (`IT-Admins`, `HR-Users`, `Sales-Users`), Windows 10 LTSC domain-joined client, and **both HQ (`FW1`) and Branch (`FW3-BR`) FortiGates authenticated live against `10.1.50.10:389`** (Branch over IPsec VPN!). |
| **External Publishing** | Inbound VIP (DNAT) + IPS/AV | `VIP-Corp-Portal` publishes internal HQ IIS (`10.1.50.10:80`) externally on `192.168.204.201:8080` protected by `IPS-Corp` and `AV-Corp`. |
| **Packet Engineering** | 802.1Q Baby-Giant MTU/MSS Fix | Diagnosed via `tcpdump` and resolved Cisco IOL 802.1Q 1518-byte TLS drop by enforcing `MTU 1440` on FortiGate trunks and `TCP MSS 1360` clamping on Internet policies — full `HTTP/2 200` on all allowed HTTPS sites. |

---

## Repository Structure

```text
enterprise-fortigate-hq-branch-lab/
├── README.md                                  # Project overview, topology, verification matrix & quick start
├── LICENSE                                    # MIT License
├── .gitignore                                 # Excludes VM disks, ISOs, logs & secret files
├── lab/
│   └── Enterprise_FortiGate.unl               # PNETLab topology file
├── configs/
│   ├── fortigate/
│   │   ├── FW1-HQ-Primary.conf                # Sanitized HQ Primary FortiGate configuration
│   │   ├── FW2-HQ-Secondary.conf              # Sanitized HQ Secondary HA bootstrap configuration
│   │   └── FW3-Branch.conf                    # Sanitized Branch FortiGate configuration
│   ├── switches/
│   │   ├── R4-VDF-ISP.cfg                     # ISP-2 L3 + NAT overload switch
│   │   ├── R5-WE-ISP.cfg                      # ISP-1 L2 transparent bridge switch
│   │   ├── R6-HQ-LAN.cfg                      # HQ LAN switch (STP Root)
│   │   ├── R7-HQ-Servers.cfg                  # HQ Server switch (STP Secondary)
│   │   └── R13-Branch-LAN.cfg                 # Branch LAN switch
│   └── pnetlab/
│       └── pnetlab-docker0-fix.service        # Systemd unit ensuring docker0 bridge IP on reboot
└── docs/
    ├── 01-Architecture-and-Topology.md        # Full L2/L3 design, VLANs, IP plan & STP
    ├── 02-FortiGate-HA-SDWAN-VPN.md           # HA cluster, Two-Tier SD-WAN, IKEv2 IPsec & MTU/MSS
    ├── 03-Security-Profiles-and-Policies.md   # Firewall policy matrix, UTM profiles & VIP
    ├── 04-Active-Directory-LDAP-Integration.md# AD DS, DNS, IIS, Win10 join & HQ/Branch LDAP
    └── 05-Verification-and-Troubleshooting.md # Live verification results & troubleshooting log
```

---

## Verification Summary (Live Lab Results)

| Endpoint / Test | VLAN / IP | `google.com` / `wikipedia.org` | HQ IIS (`10.1.50.10`) | Social Media (`facebook`, `tiktok`, `instagram`, `x`) |
|---|---|---|---|---|
| **`Win-HR-VLAN10`** (Win10 LTSC + Chrome) | HQ VLAN 10 (`10.1.10.101`) | `HTTP/2 200` | `200 OK` | **BLOCKED** (`WF-Corp` + FortiGate Log) |
| **`Webterm-IT-VLAN20`** (Firefox) | HQ VLAN 20 (`10.1.20.100`) | `HTTP/2 200` | `200 OK` | **ALLOWED** (IT Admin Policy 6) |
| **`Webterm-Sales-VLAN30`** (Firefox) | HQ VLAN 30 (`10.1.30.100`) | `HTTP/2 200` | `200 OK` | **BLOCKED** (`WF-Corp` + FortiGate Log) |
| **`Webterm-Finance-VLAN40`** (Firefox) | HQ VLAN 40 (`10.1.40.100`) | `HTTP/2 200` | `200 OK` | **BLOCKED** (`WF-Corp` + FortiGate Log) |
| **`Webterm-BR-HR`** (Firefox) | Branch VLAN 10 (`10.2.10.102`) | `HTTP/2 200` | `200 OK` (over IPsec VPN) | **BLOCKED** (`WF-Corp` on `FW3-BR`) |
| **`Webterm-BR-Sales`** (Firefox) | Branch VLAN 30 (`10.2.30.100`) | `HTTP/2 200` | `200 OK` (over IPsec VPN) | **BLOCKED** (`WF-Corp` on `FW3-BR`) |
| **HQ & Branch LDAP Auth** (`FW1` & `FW3-BR`) | `10.1.50.1` / `10.2.10.1` → `10.1.50.10:389` | N/A | N/A | **`succeeded!`** (Live AD group retrieval on both firewalls) |

---

## Quick Start (Deploying in PNETLab)

1. **Import the Lab:** Upload `lab/Enterprise_FortiGate.unl` into PNETLab (`/opt/unetlab/labs/`).
2. **Prepare Images:**
   - FortiGate VM (`fortinet-7.0.10`, allocate **2048 MB RAM** per firewall)
   - Cisco IOL L2 (`i86bi_linux-l2-ipbasek9-15.1g.bin`)
   - Windows Server 2016 (`winserver-2016`, 3072 MB RAM) & Windows 10 LTSC (`win-10`, 3072 MB RAM)
   - Docker `pnetlab/webterm:latest` for browser-based VLAN testing
3. **Install Persistent `docker0` Fix (Recommended for PNETLab WebTerms):**
   ```bash
   cp configs/pnetlab/pnetlab-docker0-fix.service /etc/systemd/system/
   systemctl daemon-reload && systemctl enable --now pnetlab-docker0-fix.service
   ```
4. **Apply Sanitized Configs:** Replace `<HA_CLUSTER_PASSWORD>`, `<IPSEC_PSK_WE>`, `<IPSEC_PSK_VDF>`, and `<AD_BIND_PASSWORD>` with your own lab secrets before applying the files under `configs/`.

---

## Documentation Index

- **[01 — Architecture & Topology](docs/01-Architecture-and-Topology.md)**: Full IP addressing plan, VLAN design, STP hierarchy, and Dual-ISP underlay.
- **[02 — FortiGate HA, SD-WAN & IPsec VPN](docs/02-FortiGate-HA-SDWAN-VPN.md)**: Active-Passive HA, Two-Tier SD-WAN, IKEv2 IPsec, blackhole routes, and MTU/MSS engineering.
- **[03 — Security Profiles & Firewall Policies](docs/03-Security-Profiles-and-Policies.md)**: Role-based segmentation, flow-based UTM, Web Filter URL lists, and external VIP publishing.
- **[04 — Active Directory & Dual-Site LDAP Integration](docs/04-Active-Directory-LDAP-Integration.md)**: Windows Server 2016 AD DS/DNS/IIS, Windows 10 LTSC join, and HQ + Branch FortiGate LDAP over VPN.
- **[05 — Verification & Real-World Troubleshooting](docs/05-Verification-and-Troubleshooting.md)**: Live verification commands and engineering root-cause analyses.
- **[06 — Lab Images & PNETLab Setup Guide](docs/06-Lab-Images-and-Setup-Guide.md)**: Official image sources, PNETLab directory paths, Docker WebTerm setup, and unattended Windows 10 LTSC QEMU build scripts (`scripts/windows-unattend/`).

---

## Author

**Abdullah Nasser Sarhan Hassan**  
GitHub: [@AbdullahNSarhan](https://github.com/AbdullahNSarhan)

## My Contributions

### 1. SD-WAN Configuration
- Worked on the Software-Defined WAN (SD-WAN) configuration.
- Contributed to configuring WAN connectivity and traffic management.
- Worked on understanding and testing WAN path selection and failover scenarios.

### 2. LDAP Integration
- Worked on LDAP Server integration with the FortiGate environment.
- Contributed to configuring centralized authentication.
- Worked on understanding user authentication between FortiGate and the LDAP Server.

### 3. Testing and Verification
- Participated in testing network connectivity and authentication.
- Verified the relevant configurations and documented the results.



## Author

**Yousef Mohamed Mehrez**  
GitHub: @yousef mehrez(yousefmohamedmehrez@gmail.com)
