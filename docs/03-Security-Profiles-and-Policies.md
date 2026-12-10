# 03 — Security Profiles & Firewall Policies

## 1. Zero-Trust Segmentation & Policy Matrix

### HQ FortiGate (`FW1` / `FW2` HA Cluster)
| ID | Policy Name | Source Interface(s) | Destination Interface(s) | Services | UTM Profiles (Flow-Based) | Action |
|---|---|---|---|---|---|---|
| **1** | `VPN-HealthCheck-In` | `Overlay-VPN` | `Lo-HQ` | `PING` | — | Accept |
| **2** | `IT-to-All-LAN` | `VLAN20-IT` | `VLAN10/30/40/50` | `ALL` | `IPS-Corp`, `certificate-inspection` | Accept |
| **3** | `Users-to-Servers` | `VLAN10/30/40` | `VLAN50-SRV` | `ALL` | `AV-Corp`, `IPS-Corp`, `certificate-inspection` | Accept |
| **4** | `HQ-to-Branch-VPN` | `VLAN10/20/30/40/50` | `Overlay-VPN` | `ALL` | `AV-Corp`, `IPS-Corp`, `certificate-inspection` | Accept |
| **5** | `Branch-to-HQ-VPN` | `Overlay-VPN` | `VLAN10/20/30/40/50` | `ALL` | `AV-Corp`, `IPS-Corp`, `certificate-inspection` | Accept |
| **6** | `IT-Internet` | `VLAN20-IT` | `Underlay-WAN` | `ALL` | `AV-Corp`, `DNS-Corp`, `IPS-Corp`, `certificate-inspection` (NAT, MSS 1360) | Accept |
| **7** | `Users-Internet` | `VLAN10/30/40` | `Underlay-WAN` | `HTTP`, `HTTPS`, `DNS`, `PING` | `WF-Corp`, `AV-Corp`, `DNS-Corp`, `IPS-Corp`, `AppCtrl-Corp`, `certificate-inspection` (NAT, MSS 1360) | Accept |
| **8** | `Servers-Internet` | `VLAN50-SRV` | `Underlay-WAN` | `HTTP`, `HTTPS`, `DNS`, `NTP`, `PING` | `AV-Corp`, `DNS-Corp`, `IPS-Corp`, `certificate-inspection` (NAT, MSS 1360) | Accept |
| **9** | `VIP-Corp-Portal-In` | `port1` | `VLAN50-SRV` (`VIP-Corp-Portal`) | `HTTP` | `AV-Corp`, `IPS-Corp`, `certificate-inspection` | Accept |

### Branch FortiGate (`FW3-BR`)
| ID | Policy Name | Source Interface(s) | Destination Interface(s) | Services | UTM Profiles (Flow-Based) | Action |
|---|---|---|---|---|---|---|
| **1** | `VPN-HealthCheck-In` | `Overlay-VPN` | `Lo-BR` | `PING` | — | Accept |
| **2** | `Branch-to-HQ-VPN` | `VLAN10/30` | `Overlay-VPN` | `ALL` | `AV-Corp`, `IPS-Corp`, `certificate-inspection` | Accept |
| **3** | `HQ-to-Branch-VPN` | `Overlay-VPN` | `VLAN10/30` | `ALL` | `AV-Corp`, `IPS-Corp`, `certificate-inspection` | Accept |
| **4** | `Branch-Internet` | `VLAN10/30` | `Underlay-WAN` | `HTTP`, `HTTPS`, `DNS`, `PING` | `WF-Corp`, `AV-Corp`, `DNS-Corp`, `IPS-Corp`, `AppCtrl-Corp`, `certificate-inspection` (NAT, MSS 1360) | Accept |

> **Role-Based Access Demo:** Notice that **IT Admins (`VLAN20-IT`, Policy 6)** intentionally have unrestricted internet access without `WF-Corp`, whereas **HR, Sales, Finance, and Branch Users** are enforced by `WF-Corp` and restricted to `HTTP/HTTPS/DNS/PING` only (blocking QUIC/UDP 443 bypasses automatically).

---

## 2. Security Profiles (Aligned to Flow-Based Inspection)
All policies and security profiles (`AV-Corp`, `WF-Corp`, `DNS-Corp`, `IPS-Corp`, `AppCtrl-Corp`) are consistently aligned to **`flow-based` inspection mode** to eliminate GUI proxy/flow mismatch warnings and ensure full TLS 1.3 compatibility on FortiOS Evaluation VMs.

### Web Filter (`WF-Corp` + Static URL Filter Table 10 `Blocked-Websites`)
To operate reliably without an active FortiGuard cloud license while still demonstrating real Web Filter enforcement and logging:
- `ftgd-wf` has `set options error-allow` and cloud category filters purged (avoiding 6–10s FortiGuard cloud timeouts).
- **Local Static URL Filter Table 10 (`Blocked-Websites`)** is synchronized identically across both `FW1` and `FW3-BR` with 16 entries:
  - Social Media: `facebook.com`, `*.facebook.com`, `fb.com`, `*.fb.com`, `tiktok.com`, `*.tiktok.com`, `instagram.com`, `*.instagram.com`, `twitter.com`, `*.twitter.com`, `^x\.com$` (regex, preventing false-positive matches on `firefox.com`), `*.x.com`
  - Streaming: `netflix.com`, `*.netflix.com`
  - Plain-HTTP Demo Target: `httpforever.com`, `*.httpforever.com`

### External Web Publishing (VIP / DNAT)
- **`VIP-Corp-Portal`:** Maps `192.168.204.201:8080` (`port1`) → `10.1.50.10:80` (Windows Server IIS Intranet Portal), inspected inbound by `IPS-Corp` and `AV-Corp` (Policy 9).
