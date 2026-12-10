# 02 — FortiGate HA, Dual-ISP IPsec VPN & Two-Tier SD-WAN

## 1. Active-Passive High Availability (`HQ-HA`)
The HQ perimeter is protected by an Active-Passive FortiGate cluster (`FW1` + `FW2`):
- **Cluster Name:** `HQ-HA` (`mode a-p`)
- **Primary / Secondary Election:** `FW1` Priority `200`, `FW2` Priority `100`, with `override enable` so `FW1` automatically reclaims Primary role once recovered.
- **Stateful Failover:** `session-pickup enable` synchronizes active TCP/UDP/IPsec sessions in real time so failovers do not drop user traffic.
- **Dual Heartbeat Links:** `port3` (priority `200`) and `port4` (priority `100`) prevent split-brain if a single heartbeat cable fails.
- **Monitored Interfaces:** `port1`, `port2`, `port5`, `port6` — any monitored link failure triggers immediate failover.

---

## 2. Dual-ISP Route-Based IPsec VPN (IKEv2)
Two independent route-based IPsec tunnels interconnect HQ and Branch across separate ISP underlays:

| Tunnel | Local Gateway (HQ) | Remote Gateway (Branch) | Tunnel IPs | IKE / Phase 1 & 2 |
|---|---|---|---|---|
| **`VPN-WE`** (Primary) | `192.168.204.201` (`port1`) | `192.168.204.203` (`port1`) | `10.254.1.1 ↔ 10.254.1.2/30` | IKEv2, `des-sha256`, DH Group 14, wildcard `0.0.0.0/0` |
| **`VPN-VDF`** (Backup) | `172.16.100.2` (`port2`) | `172.16.100.3` (`port2`) | `10.254.2.1 ↔ 10.254.2.2/30` | IKEv2, `des-sha256`, DH Group 14, wildcard `0.0.0.0/0` |

> **Evaluation VM Note:** FortiOS 7.0.10 Evaluation VMs operate in low-encryption mode, so `des-sha256` with DH Group 14 is used instead of AES-256. In licensed production deployments, replace with `aes256gcm-prfsha384` or `aes256-sha256`.

### Blackhole Routes (Anti-Leak Protection)
Both `FW1` (`dst 10.2.0.0/16`) and `FW3-BR` (`dst 10.1.0.0/16`) include a static **blackhole route** with administrative distance `254`. If both IPsec tunnels ever go down simultaneously, private corporate packets are silently dropped instead of leaking out the default internet route.

---

## 3. Two-Tier SD-WAN (Strict Primary/Backup + Auto-Failback)
SD-WAN is organized into two logical zones on both `FW1` and `FW3-BR`:

1. **`Underlay-WAN` Zone (Internet Breakout):**
   - Member 1: `port1` (WE) — `cost 10`, `priority 1` (**Primary**)
   - Member 2: `port2` (VDF) — `cost 20`, `priority 10` (**Backup**)
2. **`Overlay-VPN` Zone (Site-to-Site Corporate Traffic):**
   - Member 3: `VPN-WE` — `cost 10`, `priority 1` (**Primary**)
   - Member 4: `VPN-VDF` — `cost 20`, `priority 10` (**Backup**)

### Performance SLA Health Checks
| Health Check | Target | Members | Thresholds | Fail / Recovery |
|---|---|---|---|---|
| **`Internet_SLA`** | `192.168.204.2` | `port1`, `port2` | Latency ≤ `150 ms`, Jitter ≤ `50 ms`, Loss ≤ `5%` | `failtime 3`, `recoverytime 3` |
| **`VPN_SLA`** | `10.2.255.1` (HQ→BR) / `10.1.255.1` (BR→HQ) | `VPN-WE`, `VPN-VDF` | Latency ≤ `150 ms`, Jitter ≤ `50 ms`, Loss ≤ `5%` | `failtime 3`, `recoverytime 3` |

### Steering Rules & Automatic Failback
- **Rule 1 (`VPN-Primary-Backup`):** `mode manual`, `priority-members 3 4` — forces all HQ ↔ Branch traffic over `VPN-WE` whenever healthy, seamlessly failing over to `VPN-VDF` within ~3 seconds on outage, and **automatically failing back** to `VPN-WE` within 3–5 seconds upon recovery.
- **Rule 2 (`Internet-SLA-Rule`):** `mode manual`, `priority-members 1 2` — forces all Internet traffic over `port1` (WE) with automatic failover to `port2` (VDF) and automatic failback.
- **`snat-route-change enable`:** Ensures existing NAT sessions re-evaluate routes immediately on failover/failback.

---

## 4. MTU & TCP MSS Engineering (Cisco IOL 802.1Q Trunk Fix)
During HTTPS verification, `tcpdump` revealed that Cisco IOL L2 switches dropped 1518-byte 802.1Q tagged frames (`1500` IP + `14` Ethernet + `4` VLAN tag) during TLS certificate exchange while smaller HTTP requests passed cleanly.
- **Fix Applied:**
  - `set mtu-override enable` + `set mtu 1440` on all FortiGate WAN and VLAN trunk interfaces (`FW1` & `FW3-BR`).
  - `set tcp-mss-sender 1360` and `set tcp-mss-receiver 1360` on Internet firewall policies.
- **Result:** All allowed HTTPS sites (`google.com`, `wikipedia.org`, `example.com`) immediately returned `HTTP/2 200` across every HQ and Branch VLAN.
