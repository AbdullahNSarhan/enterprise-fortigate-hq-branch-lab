# 05 — Live Verification & Real-World Troubleshooting Log

## 1. Live Verification Commands & Observed Results

### High Availability (`FW1` & `FW2`)
```text
FW1 # get system ha status
HA Health Status: OK
Mode: HA A-P
FGVMEVUK4KCNH3CB (FW1, Primary): in-sync
FGVMEVGHUQMME62B (FW2, Secondary): in-sync
```

### Dual-Site LDAP Authentication (HQ & Branch over IPsec VPN)
```text
FW3-BR # execute ping-options source 10.2.10.1
FW3-BR # execute ping 10.1.50.10
2 packets transmitted, 2 packets received, 0% packet loss (avg 3.4 ms)

FW3-BR # diagnose test authserver ldap CORP-LDAP ahmed.hr <DOMAIN_USER_PASSWORD>
authenticate 'ahmed.hr' against 'CORP-LDAP' succeeded!
Group membership(s) - CN=HR-Users,OU=CorpUsers,DC=corp,DC=local
                      CN=Domain Users,CN=Users,DC=corp,DC=local

FW3-BR # diagnose test authserver ldap CORP-LDAP admin.it <DOMAIN_USER_PASSWORD>
authenticate 'admin.it' against 'CORP-LDAP' succeeded!
Group membership(s) - CN=IT-Admins,OU=CorpUsers,DC=corp,DC=local
                      CN=Domain Users,CN=Users,DC=corp,DC=local
```

### End-to-End Multi-VLAN Web & Security Matrix
| Endpoint | IP | `google.com` | `wikipedia.org` | HQ IIS (`10.1.50.10`) | `facebook.com` / `instagram.com` / `tiktok.com` / `x.com` |
|---|---|---|---|---|---|
| `Win-HR-VLAN10` (Win10 + Chrome) | `10.1.10.101` | `200 OK` | `200 OK` | `200 OK` | **BLOCKED** |
| `Webterm-IT-VLAN20` | `10.1.20.100` | `200 OK` | `200 OK` | `200 OK` | **ALLOWED** (IT Admin Policy 6) |
| `Webterm-Sales-VLAN30` | `10.1.30.100` | `200 OK` | `200 OK` | `200 OK` | **BLOCKED** |
| `Webterm-Finance-VLAN40` | `10.1.40.100` | `200 OK` | `200 OK` | `200 OK` | **BLOCKED** |
| `Webterm-BR-HR` | `10.2.10.102` | `200 OK` | `200 OK` | `200 OK` (VPN) | **BLOCKED** |
| `Webterm-BR-Sales` | `10.2.30.100` | `200 OK` | `200 OK` | `200 OK` (VPN) | **BLOCKED** |

---

## 2. Engineering Troubleshooting Case Studies

| # | Symptom | Root Cause | Permanent Fix |
|---|---|---|---|
| **1** | Allowed HTTPS sites timed out after TLS Client Hello while plain HTTP worked | `tcpdump` on `pnet0` showed `1460`-byte TCP segments (`1500` IP + `14` Eth + `4` 802.1Q tag = `1518` bytes) were dropped on Cisco IOL L2 trunks (`R6`/`R13`). | Enforced `MTU 1440` on all FortiGate WAN/VLAN interfaces and `TCP MSS 1360` clamping on Internet policies. |
| **2** | WebTerm VNC timed out completely in PNETLab | `docker0` bridge on the PNETLab host lost its `10.177.0.1/16` IP, breaking `docker-proxy` forwarding to container port `5900`. | Restored `10.177.0.1/16`, added persistent `pnetlab-docker0-fix.service`, and added `192.168.204.0/24 via 10.177.0.1 dev eth0` return route. |
| **3** | `CORP-LDAP` bind timed out (`__ldap_timeout`) | FortiGate sourced LDAP packets from an unrouted/unpermitted interface IP. | Configured `set source-ip 10.1.50.1` on `FW1` and `set source-ip 10.2.10.1` on `FW3-BR`. |
| **4** | FortiGate GUI showed Proxy vs. Flow warnings on Policies | `AV-Corp` remained in `feature-set proxy` while policies used `inspection-mode flow`. | Switched `AV-Corp` and `WF-Corp` to `flow` mode across `FW1`/`FW2` and `FW3-BR`. |
| **5** | False-positive Web Filter blocks on `detectportal.firefox.com` | Simple URL filter `"x.com"` performed a substring match on `firefo`**`x.com`**. | Converted entry 11 to regex `^x\.com$` + wildcard `*.x.com`. |
| **6** | FortiGate Eval VM OOM / `Too many open files` | Default `1024 MB` RAM was insufficient for IPS + AV + HA + SD-WAN. | Upgraded all 3 FortiGate VMs to `2048 MB` RAM in `PROJECT.unl`. |
| **7** | `VPN_SLA` health check stayed dead | FortiOS 7.0 sources tunnel probes from tunnel IPs (`10.254.x.x`), which didn't match narrow LAN source addresses. | Updated Policy 1 (`VPN-HealthCheck-In`) to `set srcaddr all` (restricted to `PING` to Loopback only). |
