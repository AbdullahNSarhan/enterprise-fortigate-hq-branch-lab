# 01 — Architecture, Topology & IP Addressing Plan

## 1. Design Goals
This enterprise lab models a resilient two-site corporate network (**Headquarters + Branch**) engineered around five core principles:
1. **Zero Single Point of Failure at HQ:** Active-Passive FortiGate HA cluster (`FW1` + `FW2`) with dual heartbeat links and redundant Layer-2 switching (`R6` + `R7`).
2. **Dual-ISP Redundancy:** Independent primary (**WE / ISP-1**) and backup (**Vodafone / ISP-2**) WAN underlays at both HQ and Branch.
3. **Strict Micro-Segmentation:** Isolated VLANs per business unit (HR, IT, Sales, Finance, Servers) with all inter-VLAN routing enforced by FortiGate stateful inspection.
4. **Centralized Identity & Services:** Real Active Directory (`corp.local`), Microsoft DNS, and Corporate Intranet IIS hosted in the HQ Server Farm (`VLAN 50`), accessible securely from both HQ and Branch over IPsec VPN.
5. **Browser-Verifiable Endpoints:** Every user VLAN hosts either a real Windows 10 Enterprise LTSC client or a lightweight Linux `webterm` container with Firefox so every firewall policy and Web Filter rule can be demonstrated live.

---

## 2. Complete IP Addressing & VLAN Plan

### WAN & Underlay Networks
| Segment | Subnet | Gateway | HQ (`FW1`/`FW2`) | Branch (`FW3-BR`) | Purpose |
|---|---|---|---|---|---|
| **ISP-1 (WE)** | `192.168.204.0/24` | `192.168.204.2` | `192.168.204.201` (`port1`) | `192.168.204.203` (`port1`) | Primary WAN, Direct GUI/SSH, Primary IPsec (`VPN-WE`), External VIP |
| **ISP-2 (VDF)** | `172.16.100.0/24` | `172.16.100.1` (`R4-VDF`) | `172.16.100.2` (`port2`) | `172.16.100.3` (`port2`) | Backup WAN (NAT overload via `R4-VDF`), Backup IPsec (`VPN-VDF`) |

### VPN Overlay & Loopback Networks
| Interface | Subnet / Mask | HQ (`FW1`) | Branch (`FW3-BR`) | Purpose |
|---|---|---|---|---|
| **`VPN-WE`** | `10.254.1.0/30` | `10.254.1.1` | `10.254.1.2` | Primary IKEv2 IPsec route-based tunnel over ISP-1 |
| **`VPN-VDF`** | `10.254.2.0/30` | `10.254.2.1` | `10.254.2.2` | Backup IKEv2 IPsec route-based tunnel over ISP-2 |
| **`Lo-HQ`** | `10.1.255.1/32` | `10.1.255.1` | — | HQ SD-WAN `VPN_SLA` health-check target |
| **`Lo-BR`** | `10.2.255.1/32` | — | `10.2.255.1` | Branch SD-WAN `VPN_SLA` health-check target |

> **Engineering Note:** FortiOS reserves `10.255.1.0/24` internally for `fortilink`, so tunnel point-to-point addressing intentionally uses `10.254.1.0/30` and `10.254.2.0/30`.

### HQ Internal VLANs (`10.1.0.0/16`)
| VLAN ID | Interface | Subnet | Gateway | DHCP Range | Endpoint(s) |
|---|---|---|---|---|---|
| **10** | `VLAN10-HR` (`port5.10`) | `10.1.10.0/24` | `10.1.10.1` | `.100 – .200` | `Win-HR-VLAN10` (`10.1.10.101`, Windows 10 LTSC + Chrome, `corp.local`) |
| **20** | `VLAN20-IT` (`port5.20`) | `10.1.20.0/24` | `10.1.20.1` | `.100 – .200` | `Webterm-IT-VLAN20` (`10.1.20.100`, Firefox — IT Admin) |
| **30** | `VLAN30-SALES` (`port5.30`) | `10.1.30.0/24` | `10.1.30.1` | `.100 – .200` | `Webterm-Sales-VLAN30` (`10.1.30.100`, Firefox) |
| **40** | `VLAN40-FIN` (`port5.40`) | `10.1.40.0/24` | `10.1.40.1` | `.100 – .200` | `Webterm-Finance-VLAN40` (`10.1.40.100`, Firefox) |
| **50** | `VLAN50-SRV` (`port6.50`) | `10.1.50.0/24` | `10.1.50.1` | Static | `WinServer` (`10.1.50.10`, AD DS/DNS/IIS + Chrome), Staging Web (`10.1.50.11`) |

### Branch Internal VLANs (`10.2.0.0/16`)
| VLAN ID | Interface | Subnet | Gateway | Endpoint(s) |
|---|---|---|---|---|
| **10** | `VLAN10-BR-HR` (`port3.10`) | `10.2.10.0/24` | `10.2.10.1` | `Webterm-BR-HR` (`10.2.10.102`, Firefox) |
| **30** | `VLAN30-BR-SALES` (`port3.30`) | `10.2.30.0/24` | `10.2.30.1` | `Webterm-BR-Sales` (`10.2.30.100`, Firefox) |

---

## 3. Layer-2 Switching & Spanning Tree Design
- **Mode:** Rapid-PVST (`spanning-tree mode rapid-pvst`) across all 5 Cisco IOL switches for sub-second convergence.
- **STP Root Election:**
  - `R6` (HQ LAN Switch): Root Bridge (`priority 4096`) for VLANs `10, 20, 30, 40, 50`.
  - `R7` (HQ Server Switch): Secondary Root (`priority 8192`).
- **Trunk Isolation:**
  - `FW1`/`FW2 port5` ↔ `R6`: 802.1Q trunk carrying User VLANs `10, 20, 30, 40`.
  - `FW1`/`FW2 port6` ↔ `R7`: 802.1Q trunk carrying Server VLAN `50`.
  - `FW3-BR port3` ↔ `R13`: 802.1Q trunk carrying Branch VLANs `10, 30`.
- **Edge Ports:** `spanning-tree portfast` enabled on all host-facing access ports.
