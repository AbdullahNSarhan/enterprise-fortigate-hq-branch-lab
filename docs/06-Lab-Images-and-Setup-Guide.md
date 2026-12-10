# 06 — Lab Images & PNETLab Setup Guide

> **Licensing Notice:** Proprietary vendor firmware images (FortiOS VM, Cisco IOS IOL) and Windows ISOs are **not redistributed** in this repository. Follow the official sources below to place each image into the exact PNETLab directory structure.

---

## 1. Required Images & PNETLab Paths

| Device Role | Template | PNETLab Image Folder / File | Recommended Resources | Official Source |
|---|---|---|---|---|
| **FortiGate HQ & Branch** (`FW1`, `FW2`, `FW3-BR`) | `fortinet` | `/opt/unetlab/addons/qemu/fortinet-7.0.10/virtioa.qcow2` | `2048 MB RAM`, `1 vCPU`, `virtio-net-pci` | [Fortinet Support Portal](https://support.fortinet.com/) (FortiGate VM64-KVM Evaluation) |
| **Cisco Switches** (`R4`, `R5`, `R6`, `R7`, `R13`) | `iol` | `/opt/unetlab/addons/iol/bin/i86bi_linux-l2-ipbasek9-15.1g.bin` | `1024 MB RAM`, `4 Ethernet` | Cisco Modeling Labs / Cisco IOS IOL |
| **Active Directory Server** (`WinServer`) | `winserver` | `/opt/unetlab/addons/qemu/winserver-2016/hda.qcow2` | `3072 MB RAM`, `2 vCPU`, `e1000`, OVMF BIOS | [Microsoft Evaluation Center](https://www.microsoft.com/en-us/evalcenter/) |
| **Domain Client** (`Win-HR-VLAN10`) | `win` | `/opt/unetlab/addons/qemu/win-10/hda.qcow2` | `3072 MB RAM`, `2 vCPU`, `e1000`, `-cpu host` | [Microsoft Windows 10 Enterprise LTSC Eval](https://www.microsoft.com/en-us/evalcenter/evaluate-windows-10-enterprise) |
| **Multi-VLAN Browser Endpoints** (5× WebTerm) | `webterm` (Docker) | `pnetlab/webterm:latest` | `768–1024 MB RAM`, `1 vCPU`, `--shm-size=256m` | `docker pull pnetlab/webterm:latest` |

---

## 2. Building the Unattended Windows 10 LTSC + Chrome QEMU Image
You can build the exact lightweight **Windows 10 Enterprise LTSC 2021 Evaluation** QEMU image used in this lab directly on PNETLab using the sanitized files in `scripts/windows-unattend/`:

1. **Edit `scripts/windows-unattend/autounattend.xml`:** Replace `<ADMIN_PASSWORD>` with your chosen lab administrator password.
2. **Download the Official Microsoft Evaluation ISO & Chrome Offline Installer** onto PNETLab (`/tmp/win10_ltsc_eval.iso` and `/tmp/chrome.exe`).
3. **Create the Secondary Unattended ISO:**
   ```bash
   mkdir -p /tmp/win10_unattend
   cp autounattend.xml setup_lab.cmd /tmp/chrome.exe /tmp/win10_unattend/
   genisoimage -J -r -V UNATTEND -o /tmp/unattend.iso /tmp/win10_unattend
   ```
4. **Create the 30 GB Thin-Provisioned QCOW2 Disk & Run Unattended KVM Install:**
   ```bash
   mkdir -p /opt/unetlab/addons/qemu/win-10
   qemu-img create -f qcow2 /opt/unetlab/addons/qemu/win-10/hda.qcow2 30G

   /opt/qemu-4.1.0/bin/qemu-system-x86_64 \
     -machine type=pc,accel=kvm -cpu host -smp 4 -m 4096 \
     -drive file=/opt/unetlab/addons/qemu/win-10/hda.qcow2,if=ide,index=0,media=disk,cache=unsafe \
     -drive file=/tmp/win10_ltsc_eval.iso,if=ide,index=1,media=cdrom \
     -drive file=/tmp/unattend.iso,if=ide,index=2,media=cdrom \
     -boot order=cd -vga std -usb -device usb-tablet -display none -net none
   ```
   Windows 10 will install automatically, configure `WIN10-HR`, enable ICMP/RDP, disable sleep, install Google Chrome silently, and power itself off cleanly (~15 minutes).
5. **Fix PNETLab Permissions:**
   ```bash
   /opt/unetlab/wrappers/unl_wrapper -a fixpermissions
   ```

---

## 3. Preparing Docker WebTerm Containers
1. Pull the official WebTerm image on PNETLab:
   ```bash
   docker pull pnetlab/webterm:latest
   ```
2. Install the persistent `docker0` systemd unit so WebTerm VNC always works across PNETLab reboots:
   ```bash
   cp configs/pnetlab/pnetlab-docker0-fix.service /etc/systemd/system/
   systemctl daemon-reload
   systemctl enable --now pnetlab-docker0-fix.service
   ```
3. In PNETLab, connect WebTerm's **`eth1`** interface (not `eth0`) to your switch VLAN port, set static `eth1_ip`, `default_route`, and `DNS` (`10.1.50.10`), and ensure the VNC return route (`192.168.204.0/24 via 10.177.0.1 dev eth0`) is present if accessing VNC directly from your host subnet.
