# Final Practicum Guidebook — Computer Network (`192.198.0.0/22`, Group C06)

Complete step-by-step guidebook for **Part A (GNS3 Simulation)** and **Part B (Physical Lab Implementation)**, based on [Praktikum_Final.md](./Praktikum_Final.md), [subnet-allocation.md](./subnet-allocation.md), and [index.html](./index.html).

> **Role of This Machine (Arch Linux):** In **Part A**, `SRV-Yan` is an Alpine `netics-pc` node inside GNS3. In **Part B**, **this Arch Linux machine acts directly as `SRV-Yan`** (connected to `R3 ether1` via Ethernet). Every host-side step below provides copyable commands for **Alpine (`netics-pc`)**, **Arch Linux (This Machine)**, **Ubuntu / Debian**, **Windows**, and **macOS**.

---

## Pre-Lab Preparation (Run Online Before Entering Part B)

Part B is **offline** (2 hours + 30 minutes assessment). Prepare **this Arch Linux machine** before leaving internet access:

1. Install required server and testing packages (`bind` provides `named`, `named-checkconf`, `named-checkzone`, `nslookup`, and `dig`):

```bash
sudo pacman -Syu --needed bind nginx tmux openbsd-netcat openssh curl
```

2. Verify the tools and the team `index.html` (`C06`) exist locally:

```bash
which named named-checkconf named-checkzone nginx tmux nc sshd curl
```

```bash
cat ~/fpjarkom/index.html
```

3. Verify `systemd-resolved` is stopped/disabled so port `53` stays free for `named`:

```bash
systemctl status systemd-resolved
```

> **Quick Troubleshoot (Pre-Lab):**
> - If `systemd-resolved` is `active (running)`, stop it before starting `named` in Part B:
>   ```bash
>   sudo systemctl disable --now systemd-resolved
>   ```
> - If `pacman -S` reports mirror errors, refresh mirrors/keyring while still online before the offline session.

---

## Reference: Topology, Cabling & Subnet Table

### Subnet Allocation (`192.198.0.0/22`)

| Segment | Host Requirement | Prefix | Network Address | Broadcast Address | DHCP Pool | Gateway / Router IP |
|---|---:|---:|---|---|---|---|
| **RhodesIsland** | 220 | `/24` | `192.198.0.0` | `192.198.0.255` | `192.198.0.6 – 192.198.0.254` | `192.198.0.1` (`R1 ether1`) |
| **Ursus** | 150 | `/24` | `192.198.1.0` | `192.198.1.255` | `192.198.1.6 – 192.198.1.254` | `192.198.1.1` (`R2 ether4`) |
| **Laterano** | 75 | `/25` | `192.198.2.0` | `192.198.2.127` | `192.198.2.6 – 192.198.2.126` | `192.198.2.1` (`R3 ether4`) |
| **Yan** | 20 | `/27` | `192.198.2.128` | `192.198.2.159` | `192.198.2.134 – 192.198.2.158` | `192.198.2.129` (`R3 ether1`) |
| **Backbone** | ≥ 16 | `/27` | `192.198.2.160` | `192.198.2.191` | — | `R1: .161`, `R2: .162`, `R3: .163` (`ether5`) |
| **Link R1–R3** | 2 | `/30` | `192.198.2.192` | `192.198.2.195` | — | `R1 ether3: .193` / `R3 ether3: .194` |
| **Link R2–R3** | 2 | `/30` | `192.198.2.196` | `192.198.2.199` | — | `R2 ether3: .197` / `R3 ether2: .198` |
| **Link R1–R2** | 2 | `/30` | `192.198.2.200` | `192.198.2.203` | — | `R1 ether2: .201` / `R2 ether2: .202` |

- **SRV-Yan Static Lease:** `192.198.2.130` (outside Yan DHCP pool `192.198.2.134–158`).
- **Part B Management Laptop (on `SW-Backbone`):** `192.198.2.164/27` (no gateway needed to manage R1–R3 on `192.198.2.161–163`).

### Connection & Port Mapping

| Link | Endpoint A | Endpoint B | Part A (GNS3) | Part B (Physical Lab) |
|---|---|---|---|---|
| LAN RhodesIsland | `R1 ether1` | `RhodesIsland` | `netics-pc` (`eth0`) | Test PC LP |
| Link R1–R2 | `R1 ether2` | `R2 ether2` | Direct link | UTP patch cable |
| Link R1–R3 | `R1 ether3` | `R3 ether3` | Direct link | UTP patch cable |
| Link R2–R3 | `R2 ether3` | `R3 ether2` | Direct link | UTP patch cable |
| WAN / Uplink | `R1 ether4` | `NAT1` / WAN ITS | GNS3 `NAT1` | Room LP2 WAN Ethernet cable |
| LAN Ursus | `R2 ether4` | `Ursus` | `netics-pc` (`eth0`) | Test PC LP |
| LAN SRV-Yan | `R3 ether1` | `SRV-Yan` | `netics-pc` (`eth0`) | **This Arch Linux machine** |
| LAN Laterano | `R3 ether4` | `Laterano` | `netics-pc` (`eth0`) | Test PC LP |
| Backbone | `R1/R2/R3 ether5` | `SW-Backbone` | GNS3 `Switch` | Mercusys switch (+ Management Laptop) |

> **Watch Out:** Link R2–R3 is **crossed port numbering**: **`R2 ether3` ↔ `R3 ether2`**. Do not plug `ether2 ↔ ether2` or `ether3 ↔ ether3` between R2 and R3.

---

## Step 1: Topology, Reset, Identity & Backbone Management Setup

### 1A. Build / Cable the Topology

- **Part A (GNS3):** Add `3 × MikroTik-CHR` (`R1`, `R2`, `R3`, each with at least **5 adapters**), `4 × netics-pc` (`RhodesIsland`, `Ursus`, `Laterano`, `SRV-Yan`), `1 × Switch` (`SW-Backbone`), and `1 × NAT` (`NAT1`). Wire per the Connection Table above and start all nodes.
- **Part B (Physical):** Cable all 3 RouterBOARDs, the Mercusys switch (`SW-Backbone`), the 3 test PCs, **this Arch Linux laptop** on `R3 ether1`, a **separate management laptop** on a free port of `SW-Backbone`, and the **WAN ITS** cable into `R1 ether4`.

### 1B. Reset Configuration & Set Identity

Log in to each router console (`admin` / empty password) and reset without defaults:

**R1**

```routeros
/system reset-configuration no-defaults=yes skip-backup=yes
```

After reboot, log in (`admin` / empty password):

```routeros
/system identity set name=R1
```

**R2**

```routeros
/system reset-configuration no-defaults=yes skip-backup=yes
```

After reboot:

```routeros
/system identity set name=R2
```

**R3**

```routeros
/system reset-configuration no-defaults=yes skip-backup=yes
```

After reboot:

```routeros
/system identity set name=R3
```

Verify RouterOS version (**must be v7** for the OSPF syntax in Step 5) and interfaces (`ether1`–`ether5`) on each router:

```routeros
/system resource print
```

```routeros
/interface print
```

### 1C. (Part B Only) Bootstrap Backbone Management Access

In Part B, assign `ether5` on all 3 routers via console/serial first, then manage all 3 routers from the **Management Laptop** plugged into `SW-Backbone` (via WinBox or SSH):

**R1 (console)**

```routeros
/ip address add address=192.198.2.161/27 interface=ether5
```

**R2 (console)**

```routeros
/ip address add address=192.198.2.162/27 interface=ether5
```

**R3 (console)**

```routeros
/ip address add address=192.198.2.163/27 interface=ether5
```

Set a static IP (`192.198.2.164/27`) on the **Management Laptop** plugged into `SW-Backbone`:

<details>
<summary><b>Management Laptop Static IP Commands (Windows / Arch Linux / Ubuntu / macOS)</b></summary>

- **Windows (PowerShell as Administrator)** — check adapter name first, then set static IP:
  ```powershell
  Get-NetAdapter
  ```
  ```powershell
  New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 192.198.2.164 -PrefixLength 27
  ```
- **Arch Linux (NetworkManager / `nmcli`)** — find wired connection name, then assign IP:
  ```bash
  nmcli device status
  ```
  ```bash
  sudo ip addr add 192.198.2.164/27 dev <IFACE>
  ```
- **Ubuntu / Debian (`iproute2`)**:
  ```bash
  ip -br link
  ```
  ```bash
  sudo ip addr add 192.198.2.164/27 dev <IFACE>
  ```
- **macOS** — list hardware ports, then set manual IP:
  ```bash
  networksetup -listallhardwareports
  ```
  ```bash
  sudo networksetup -setmanual "Ethernet" 192.198.2.164 255.255.255.224
  ```

</details>

Test reaching all 3 routers from the Management Laptop (or connect with WinBox / SSH):

```bash
ssh admin@192.198.2.161
```

```bash
ssh admin@192.198.2.162
```

```bash
ssh admin@192.198.2.163
```

> **Quick Troubleshoot (Step 1):**
> - **RouterOS v6 detected (`/system resource print` shows `6.x`):** Step 5 OSPF commands are for **v7** and will error on v6 (`/routing ospf instance` syntax differs). Either upgrade/use v7 CHR/RouterBOARD or check v6 `/routing ospf network` syntax.
> - **Fewer than 5 interfaces in `/interface print`:** In GNS3, power off the CHR, edit **Configure → Network → Adapters**, set to `5` (or more), and restart.
> - **Still seeing `defconf` bridge/IPs/firewall:** You skipped `no-defaults=yes` or answered `n` at confirmation. Re-run:
>   ```routeros
>   /system reset-configuration no-defaults=yes skip-backup=yes
>   ```
>   and confirm with `y`.
> - **Cannot reach `192.198.2.161–163` over Backbone in Part B:** Turn off Wi-Fi on the Management Laptop:
>   ```bash
>   nmcli radio wifi off
>   ```
>   (or disable Wi-Fi in Windows/macOS settings), and verify `ether5` cables are lit on both RouterBOARD and Mercusys switch.

---

## Step 2: Prepare `SRV-Yan` Host Interface (Part B Only — This Arch Linux Machine)

Skip to **Step 3** if you are doing **Part A (GNS3)** right now.

If you are implementing **Part B** using **this Arch Linux machine as `SRV-Yan`**:

1. Turn **off Wi-Fi** so `wlo1` never steals DNS or default routing:

```bash
nmcli radio wifi off
```

2. Plug the Ethernet cable (or USB-to-Ethernet adapter) from `R3 ether1` into this laptop and identify the wired interface name (`<IFACE>`, e.g., `enp...` or `eth0`):

```bash
ip -br link
```

3. Check NetworkManager connection name for `<IFACE>`:

```bash
nmcli device status
```

4. Make sure the wired interface is up and ready (you will request DHCP in Step 4 after R3's static lease is added):

```bash
sudo ip link set <IFACE> up
```

> **Quick Troubleshoot (Step 2 / Arch SRV-Yan):**
> - **No wired interface appears in `ip -br link`:** If using a USB-to-Ethernet dongle, unplug and replug it, then inspect kernel/USB detection:
>   ```bash
>   dmesg | tail -n 20
>   ```
>   ```bash
>   lsusb
>   ```
> - **Old IP or static config stuck on `<IFACE>`:** Flush old addresses or delete any stale NetworkManager static profile before Step 4:
>   ```bash
>   sudo ip addr flush dev <IFACE>
>   ```

---

## Step 3: Router IP Addresses & Backbone Ping

*(If you already added `ether5` IPs during Part B Step 1C, skip the `ether5` commands below.)*

**R1**

```routeros
/ip address add address=192.198.0.1/24 interface=ether1
```

```routeros
/ip address add address=192.198.2.201/30 interface=ether2
```

```routeros
/ip address add address=192.198.2.193/30 interface=ether3
```

```routeros
/ip address add address=192.198.2.161/27 interface=ether5
```

**R2**

```routeros
/ip address add address=192.198.2.202/30 interface=ether2
```

```routeros
/ip address add address=192.198.2.197/30 interface=ether3
```

```routeros
/ip address add address=192.198.1.1/24 interface=ether4
```

```routeros
/ip address add address=192.198.2.162/27 interface=ether5
```

**R3**

```routeros
/ip address add address=192.198.2.129/27 interface=ether1
```

```routeros
/ip address add address=192.198.2.198/30 interface=ether2
```

```routeros
/ip address add address=192.198.2.194/30 interface=ether3
```

```routeros
/ip address add address=192.198.2.1/25 interface=ether4
```

```routeros
/ip address add address=192.198.2.163/27 interface=ether5
```

**Verify on each router:**

```routeros
/ip address print
```

**Backbone ping from R1:**

```routeros
/ping 192.198.2.162 count=3
```

```routeros
/ping 192.198.2.163 count=3
```

**Backbone ping from R2:**

```routeros
/ping 192.198.2.161 count=3
```

```routeros
/ping 192.198.2.163 count=3
```

**Backbone ping from R3:**

```routeros
/ping 192.198.2.161 count=3
```

```routeros
/ping 192.198.2.162 count=3
```

> **Quick Troubleshoot (Step 3):**
> - **Backbone ping fails (`timeout`):** Check `/interface print` for the `R` (running) flag on `ether5`. If missing, re-seat the cable / GNS3 link to `SW-Backbone`. Also verify all three `ether5` addresses end in `/27` (not `/24`).
> - **Duplicate or mistyped IP on an interface:** List with `/ip address print`, find the entry number, and remove it before re-adding:
>   ```routeros
>   /ip address remove <NUMBER>
>   ```

---

## Steps 4 & 9: DHCP Server, Static Lease & DNS Distribution

All DHCP networks distribute `192.198.2.130` (`SRV-Yan`) as their DNS server upfront.

### 4A. Configure Pools, Networks & DHCP Servers on Routers

**R1**

```routeros
/ip pool add name=pool-rhodes ranges=192.198.0.6-192.198.0.254
```

```routeros
/ip dhcp-server network add address=192.198.0.0/24 gateway=192.198.0.1 dns-server=192.198.2.130
```

```routeros
/ip dhcp-server add name=dhcp-rhodes interface=ether1 address-pool=pool-rhodes disabled=no
```

**R2**

```routeros
/ip pool add name=pool-ursus ranges=192.198.1.6-192.198.1.254
```

```routeros
/ip dhcp-server network add address=192.198.1.0/24 gateway=192.198.1.1 dns-server=192.198.2.130
```

```routeros
/ip dhcp-server add name=dhcp-ursus interface=ether4 address-pool=pool-ursus disabled=no
```

**R3**

```routeros
/ip pool add name=pool-laterano ranges=192.198.2.6-192.198.2.126
```

```routeros
/ip pool add name=pool-yan ranges=192.198.2.134-192.198.2.158
```

```routeros
/ip dhcp-server network add address=192.198.2.0/25 gateway=192.198.2.1 dns-server=192.198.2.130
```

```routeros
/ip dhcp-server network add address=192.198.2.128/27 gateway=192.198.2.129 dns-server=192.198.2.130
```

```routeros
/ip dhcp-server add name=dhcp-laterano interface=ether4 address-pool=pool-laterano disabled=no
```

```routeros
/ip dhcp-server add name=dhcp-yan interface=ether1 address-pool=pool-yan disabled=no
```

### 4B. Add Static Lease for `SRV-Yan` on R3

Read the MAC address (`link/ether`) on `SRV-Yan`:

- **Part A (`netics-pc` Alpine):**
  ```bash
  ip link show eth0
  ```
- **Part B (This Arch Linux Machine):** replace `<IFACE>` with your Ethernet interface name from `ip -br link`:
  ```bash
  ip link show <IFACE>
  ```

On **R3**, add the static lease using that MAC address:

```routeros
/ip dhcp-server lease add address=192.198.2.130 mac-address=<MAC-SRV-YAN> server=dhcp-yan
```

### 4C. Obtain DHCP Address on `SRV-Yan`

**Option A — Part A (`netics-pc` Alpine in GNS3):**

```bash
ip link set eth0 up
```

```bash
ip addr flush dev eth0
```

```bash
udhcpc -i eth0 -q
```

```bash
ip -br addr
```

```bash
ip route
```

**Option B — Part B (This Arch Linux Machine using NetworkManager):**

Bring the wired connection up via `nmcli` (ensuring Wi-Fi is off and the wired profile uses DHCP/Auto):

```bash
nmcli radio wifi off
```

```bash
nmcli device disconnect <IFACE>
```

```bash
nmcli device connect <IFACE>
```

Verify `192.198.2.130/27` and default route via `192.198.2.129`:

```bash
ip -br addr
```

```bash
ip route
```

```bash
cat /etc/resolv.conf
```

### 4D. Obtain DHCP Addresses on Clients (`RhodesIsland`, `Ursus`, `Laterano`)

Run the matching commands on each client OS:

**Alpine (`netics-pc` in Part A)**

```bash
ip link set eth0 up
```

```bash
ip addr flush dev eth0
```

```bash
udhcpc -i eth0 -q
```

```bash
ip -br addr
```

```bash
ip route
```

```bash
cat /etc/resolv.conf
```

**Arch Linux (Client / NetworkManager)**

```bash
nmcli radio wifi off
```

```bash
nmcli device disconnect <IFACE> && nmcli device connect <IFACE>
```

```bash
ip -br addr
```

```bash
ip route
```

```bash
cat /etc/resolv.conf
```

**Ubuntu / Debian (Other Linux Distro)**

If using NetworkManager (Desktop):

```bash
nmcli device disconnect <IFACE> && nmcli device connect <IFACE>
```

If using `dhclient` / headless server:

```bash
sudo ip link set <IFACE> up && sudo dhclient -r <IFACE> && sudo dhclient <IFACE>
```

Check IP, route, and DNS (note: Ubuntu with `systemd-resolved` shows `127.0.0.53` in `/etc/resolv.conf`; check upstream DNS with `resolvectl status`):

```bash
ip -br addr
```

```bash
ip route
```

```bash
resolvectl status <IFACE> || cat /etc/resolv.conf
```

**Windows (PowerShell / CMD)**

```powershell
ipconfig /release
```

```powershell
ipconfig /renew
```

```powershell
ipconfig /all
```

*(If Wi-Fi is also connected on a Windows test laptop, disable Wi-Fi in Network Connections or via PowerShell Admin:)*

```powershell
Disable-NetAdapter -Name "Wi-Fi" -Confirm:$false
```

**macOS (Terminal)**

```bash
ipconfig set <IFACE> DHCP
```

*(Usually `en0` or `en1`; check hardware ports and current IP:)*

```bash
networksetup -listallhardwareports
```

```bash
ipconfig getifaddr en0
```

```bash
ifconfig <IFACE>
```

```bash
netstat -rn -f inet
```

```bash
scutil --dns | grep nameserver
```

### 4E. Verify DHCP on Routers

```routeros
/ip dhcp-server print
```

```routeros
/ip pool print
```

```routeros
/ip dhcp-server network print
```

```routeros
/ip dhcp-server lease print
```

> **Quick Troubleshoot (Steps 4 & 9):**
> - **SRV-Yan gets an IP in `192.198.2.134–158` instead of `192.198.2.130`:** SRV-Yan requested DHCP *before* the static lease existed on R3, or the MAC address didn't match (e.g., copied `wlo1` MAC instead of Ethernet MAC, or VM bridged MAC vs host MAC). Fix on R3:
>   ```routeros
>   /ip dhcp-server lease print
>   ```
>   Remove the dynamic lease, verify the static lease MAC matches `ip link show <IFACE>`, then re-request DHCP:
>   ```routeros
>   /ip dhcp-server lease remove <NUMBER>
>   ```
>   ```bash
>   udhcpc -i eth0 -q
>   ```
>   *(Part B Arch Linux:)*
>   ```bash
>   nmcli device disconnect <IFACE> && nmcli device connect <IFACE>
>   ```
> - **DHCP server stays red / invalid (`I` flag in `/ip dhcp-server print`):** The interface has no IP address yet, or the wrong `interface=` was chosen (e.g., `ether1` instead of `ether4` on R2).
> - **Client gets `169.254.x.x` (Windows) or no IP:** Cable is unplugged, client is plugged into the wrong router port, or Wi-Fi is interfering.

---

## Step 5: OSPF Dynamic Routing (RouterOS v7)

> **Important:** No static routes between routers are allowed. P2P links use `type=ptp`, LAN and Backbone interfaces are `passive`, and `ether4` on R1 (NAT1 / WAN) is **excluded** from OSPF.

**R1**

```routeros
/routing ospf instance add name=ospf1 version=2 router-id=1.1.1.1
```

```routeros
/routing ospf area add name=area0 area-id=0.0.0.0 instance=ospf1
```

```routeros
/routing ospf interface-template add area=area0 networks=192.198.2.200/30 type=ptp
```

```routeros
/routing ospf interface-template add area=area0 networks=192.198.2.192/30 type=ptp
```

```routeros
/routing ospf interface-template add area=area0 networks=192.198.0.0/24 passive
```

```routeros
/routing ospf interface-template add area=area0 networks=192.198.2.160/27 passive
```

**R2**

```routeros
/routing ospf instance add name=ospf1 version=2 router-id=2.2.2.2
```

```routeros
/routing ospf area add name=area0 area-id=0.0.0.0 instance=ospf1
```

```routeros
/routing ospf interface-template add area=area0 networks=192.198.2.200/30 type=ptp
```

```routeros
/routing ospf interface-template add area=area0 networks=192.198.2.196/30 type=ptp
```

```routeros
/routing ospf interface-template add area=area0 networks=192.198.1.0/24 passive
```

```routeros
/routing ospf interface-template add area=area0 networks=192.198.2.160/27 passive
```

**R3**

```routeros
/routing ospf instance add name=ospf1 version=2 router-id=3.3.3.3
```

```routeros
/routing ospf area add name=area0 area-id=0.0.0.0 instance=ospf1
```

```routeros
/routing ospf interface-template add area=area0 networks=192.198.2.192/30 type=ptp
```

```routeros
/routing ospf interface-template add area=area0 networks=192.198.2.196/30 type=ptp
```

```routeros
/routing ospf interface-template add area=area0 networks=192.198.2.128/27 passive
```

```routeros
/routing ospf interface-template add area=area0 networks=192.198.2.0/25 passive
```

```routeros
/routing ospf interface-template add area=area0 networks=192.198.2.160/27 passive
```

**Verify on each router:** Each router should show **2 neighbors in `Full` state** and OSPF routes (`DAo`) to all other subnets:

```routeros
/routing ospf neighbor print
```

```routeros
/ip route print
```

> **Quick Troubleshoot (Step 5):**
> - **0 neighbors or stuck in `Init` / `ExStart`:**
>   1. Check that both ends of the `/30` link have matching subnet masks and are physically connected (`R2 ether3 ↔ R3 ether2` is the most common swap!).
>   2. Check `router-id` uniqueness (`1.1.1.1`, `2.2.2.2`, `3.3.3.3`).
>   3. Confirm `type=ptp` is set on all `/30` templates and `passive` is set on LAN & Backbone templates.
> - **RouterOS v6 syntax error (`bad command name interface-template`):** You are running RouterOS v6 instead of v7. Check `/system resource print`.

---

## Step 6: Client-to-Client Ping Verification

Verify full end-to-end routing **before** applying any firewall rules. Look up each client's IP from Step 4D and ping every other node from each client:

**Linux / Alpine / macOS:**

```bash
ping -c 3 <IP-RhodesIsland>
```

```bash
ping -c 3 <IP-Ursus>
```

```bash
ping -c 3 <IP-Laterano>
```

```bash
ping -c 3 192.198.2.130
```

**Windows (PowerShell / CMD):**

```powershell
ping -n 3 <IP-RhodesIsland>
```

```powershell
ping -n 3 <IP-Ursus>
```

```powershell
ping -n 3 <IP-Laterano>
```

```powershell
ping -n 3 192.198.2.130
```

> **Quick Troubleshoot (Step 6):**
> - **One-way ping fails to a Windows or Ubuntu client:** Windows Defender Firewall blocks incoming ICMP Echo Requests by default! Temporarily allow ICMP or disable firewall profile during testing (Windows Admin PowerShell):
>   ```powershell
>   New-NetFirewallRule -DisplayName "Allow ICMPv4" -Protocol ICMPv4 -IcmpType 8 -Action Allow
>   ```
>   On Ubuntu if `ufw` is active:
>   ```bash
>   sudo ufw allow proto icmp
>   ```
> - **Ping fails with `Network is unreachable`:** Client lost its DHCP IP or doesn't have a default gateway (`ip route` / `route print`). Re-run Step 4D.

---

## Step 7: NAT, DHCP Client & Default Route (R1)

**R1**

```routeros
/ip dhcp-client add interface=ether4 disabled=no use-peer-dns=no add-default-route=yes comment="uplink to NAT"
```

```routeros
/ip firewall nat add chain=srcnat out-interface=ether4 action=masquerade comment="NAT internet via ether4"
```

```routeros
/routing ospf instance set [find name=ospf1] originate-default=if-installed
```

**Verify on R1:**

```routeros
/ip dhcp-client print
```

```routeros
/ip route print where dst-address=0.0.0.0/0
```

```routeros
/tool fetch url="http://google.com" mode=http
```

*(Note: In Part B if the ITS lab network is offline / blocked to external `google.com`, check `/ip dhcp-client print` shows `bound` and test ping to the WAN ITS gateway shown in `/ip route print`.)*

**Verify on R2 and R3** (wait 10–15 seconds for OSPF LSA propagation):

```routeros
/ip route print where dst-address=0.0.0.0/0
```

**Verify from clients and SRV-Yan:**

- **Linux / Alpine / macOS:**
  ```bash
  ping -c 3 8.8.8.8
  ```
- **Windows:**
  ```powershell
  ping -n 3 8.8.8.8
  ```

> **Quick Troubleshoot (Step 7):**
> - **`/ip dhcp-client print` stuck in `searching...`:** `R1 ether4` is not connected to `NAT1` (Part A) or the room WAN ITS cable is unplugged / dead port (Part B). Check `/interface print` for `R` flag on `ether4`.
> - **R1 can reach `8.8.8.8`, but clients / R2 / R3 cannot:**
>   1. Check `/ip firewall nat print` on R1 — verify `out-interface=ether4` and `action=masquerade`.
>   2. Check `/ip route print` on R2 and R3 for `0.0.0.0/0` (`DAo`). If missing, re-run `/routing ospf instance set [find name=ospf1] originate-default=if-installed` on R1.
> - **DNS breaks later because of ISP DNS:** Ensure `use-peer-dns=no` is set on R1's DHCP client.

---

## Step 8: DNS (`named`) & HTTP (`nginx`) on `SRV-Yan`

Choose **Section 8A** for **Part A (Alpine `netics-pc`)** OR **Section 8B** for **Part B (This Arch Linux Machine)**.

---

### Option 8A: Part A — `SRV-Yan` on Alpine Linux (`netics-pc` in GNS3)

Run all commands in 8A on **SRV-Yan** (`netics-pc`).

#### 8A.1 Temporary Resolver & Install Packages

```bash
echo "nameserver 8.8.8.8" > /etc/resolv.conf
```

```bash
apk update
```

```bash
apk add nginx bind tmux curl
```

Confirm IP, route, and gateway reachability:

```bash
ip -br addr
```

```bash
ip route
```

```bash
ping -c 3 192.198.2.129
```

#### 8A.2 Create `/root/named.conf` and `/root/db.netics.org`

```bash
cat > /root/named.conf << 'EOF'
options {
      directory "/root";
      pid-file "/root/named.pid";
      listen-on { any; };
      listen-on-v6 { none; };
      allow-query { any; };
      allow-recursion { any; };
      allow-transfer { none; };
      forwarders { 1.1.1.1; 8.8.8.8; };
      recursion yes;
      dnssec-validation no;
};

zone "netics.org" {
      type master;
      file "/root/db.netics.org";
};
EOF
```

*(Keep the leading spaces on the `IN NS` line!)*

```bash
cat > /root/db.netics.org << 'EOF'
$TTL 86400
@ IN SOA ns1.netics.org. admin.netics.org. (
  1           ; serial
  3600        ; refresh
  1800        ; retry
  604800      ; expire
  86400 )     ; minimum
  IN NS ns1.netics.org.
ns1 IN A 192.198.2.130
www IN A 192.198.2.130
EOF
```

```bash
cat /root/named.conf /root/db.netics.org
```

#### 8A.3 Syntax Checks

```bash
named-checkconf /root/named.conf
```

```bash
named-checkzone netics.org /root/db.netics.org
```

#### 8A.4 Start `named` Inside `tmux`

```bash
tmux
```

Split horizontally inside `tmux` (`Ctrl-B` then `%`), then in the new pane run:

```bash
named -c /root/named.conf
```

```bash
ps | grep named
```

#### 8A.5 Create `/root/index.html` (Team `C06` Template)

Switch to the other pane (`Ctrl-B` then `o`) and create `/root/index.html` matching the repository's [index.html](./index.html):

```bash
cat > /root/index.html << 'EOF'
<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>www.netics.org</title>
    <style>
        * { box-sizing: border-box; }
        body {
            margin: 0; min-height: 100vh; display: flex;
            align-items: center; justify-content: center;
            font-family: Arial, sans-serif; background: #f1f5f9; color: #1e293b;
        }
        .container {
            max-width: 600px; margin: 20px; padding: 45px 35px; text-align: center;
            background: white; border-radius: 12px; box-shadow: 0 4px 15px rgba(0, 0, 0, 0.08);
        }
        h1 { margin-bottom: 15px; color: #2563eb; font-size: 2rem; }
        p { color: #64748b; line-height: 1.7; }
        .message { margin: 25px 0; font-size: 1.1rem; color: #334155; }
        .footer { margin-top: 30px; padding-top: 20px; border-top: 1px solid #e2e8f0; font-size: 0.9rem; }
        .highlight { font-weight: bold; color: #2563eb; }
    </style>
</head>
<body>
    <div class="container">
        <h1>Selamat! 🎉🎉</h1>
        <p class="message">
            Sudah berhasil menamatkan
            <span class="highlight">Praktikum Jarkom</span>!
        </p>
        <div class="footer">
            <p>
                Hosted on <span class="highlight">SRV-Yan</span><br>
                <span class="highlight">C06</span>
            </p>
        </div>
    </div>
</body>
</html>
EOF
```

#### 8A.6 Create `/root/nginx.conf` and Start `nginx`

```bash
cat > /root/nginx.conf << 'EOF'
worker_processes 1;
pid /root/nginx.pid;
error_log /root/error.log;

events {
    worker_connections 1024;
}

http {
    default_type text/html;
    access_log /root/access.log;

    server {
        listen 80;
        server_name www.netics.org;
        root /root;
        index index.html;
    }
}
EOF
```

```bash
nginx -c /root/nginx.conf -g "daemon off;"
```

*(Detach from `tmux` with `Ctrl-B` then `d`, or open a third pane with `Ctrl-B` then `%`. Reattach later with `tmux attach`.)*

#### 8A.7 Self-Test on Alpine `SRV-Yan`

```bash
nslookup www.netics.org 127.0.0.1
```

```bash
nslookup ns1.netics.org 127.0.0.1
```

```bash
curl http://127.0.0.1
```

Switch SRV-Yan's resolver back to itself and test internal + external forwarding:

```bash
echo "nameserver 192.198.2.130" > /etc/resolv.conf
```

```bash
nslookup www.netics.org
```

```bash
curl http://www.netics.org
```

```bash
nslookup google.com
```

---

### Option 8B: Part B — `SRV-Yan` on **This Arch Linux Machine**

Run all commands in 8B on **this Arch Linux machine** (offline in the lab, using the packages installed in Pre-Lab Preparation).

> **Why `/srv/srv-yan` instead of `/root`?** On Arch Linux, `/root` (`0700`) and `/home/melontree` can cause `403 Forbidden` or `Permission denied` when `nginx` workers (`http`) or `named` access files. Using `/srv/srv-yan` with `chmod 755` and `user root;` avoids all permission failures cleanly.

#### 8B.1 Confirm IP, Stop Any Conflicting Services, Create Workspace

```bash
ip -br addr
```

```bash
ip route
```

```bash
ping -c 3 192.198.2.129
```

Make sure no system `named` or `nginx` service is already occupying port `53` or `80`:

```bash
sudo systemctl stop named nginx systemd-resolved 2>/dev/null || true
```

Create `/srv/srv-yan` and copy the repository's [index.html](./index.html) there:

```bash
sudo mkdir -p /srv/srv-yan
```

```bash
sudo cp ~/fpjarkom/index.html /srv/srv-yan/index.html
```

```bash
sudo chmod 755 /srv/srv-yan && sudo chmod 644 /srv/srv-yan/index.html
```

#### 8B.2 Create `/srv/srv-yan/named.conf` and `/srv/srv-yan/db.netics.org`

```bash
sudo tee /srv/srv-yan/named.conf > /dev/null << 'EOF'
options {
      directory "/srv/srv-yan";
      pid-file "/srv/srv-yan/named.pid";
      listen-on { any; };
      listen-on-v6 { none; };
      allow-query { any; };
      allow-recursion { any; };
      allow-transfer { none; };
      forwarders { 1.1.1.1; 8.8.8.8; };
      recursion yes;
      dnssec-validation no;
};

zone "netics.org" {
      type master;
      file "/srv/srv-yan/db.netics.org";
};
EOF
```

```bash
sudo tee /srv/srv-yan/db.netics.org > /dev/null << 'EOF'
$TTL 86400
@ IN SOA ns1.netics.org. admin.netics.org. (
  1           ; serial
  3600        ; refresh
  1800        ; retry
  604800      ; expire
  86400 )     ; minimum
  IN NS ns1.netics.org.
ns1 IN A 192.198.2.130
www IN A 192.198.2.130
EOF
```

#### 8B.3 Syntax Checks

```bash
sudo named-checkconf /srv/srv-yan/named.conf
```

```bash
sudo named-checkzone netics.org /srv/srv-yan/db.netics.org
```

#### 8B.4 Create `/srv/srv-yan/nginx.conf`

```bash
sudo tee /srv/srv-yan/nginx.conf > /dev/null << 'EOF'
user root;
worker_processes 1;
pid /srv/srv-yan/nginx.pid;
error_log /srv/srv-yan/error.log;

events {
    worker_connections 1024;
}

http {
    default_type text/html;
    access_log /srv/srv-yan/access.log;

    server {
        listen 80;
        server_name www.netics.org;
        root /srv/srv-yan;
        index index.html;
    }
}
EOF
```

#### 8B.5 Run `named` and `nginx` in `tmux`

Start `tmux`:

```bash
tmux
```

In **Pane 1**, run `named` in the foreground (`-g`) so you can immediately see queries/errors:

```bash
sudo named -g -c /srv/srv-yan/named.conf
```

Split with `Ctrl-B` then `%`. In **Pane 2**, run `nginx` in the foreground:

```bash
sudo nginx -c /srv/srv-yan/nginx.conf -g "daemon off;"
```

Open **Pane 3** (`Ctrl-B` then `"`) or detach (`Ctrl-B` then `d`) for testing.

#### 8B.6 Self-Test on Arch `SRV-Yan`

```bash
nslookup www.netics.org 127.0.0.1
```

```bash
nslookup ns1.netics.org 127.0.0.1
```

```bash
curl http://127.0.0.1
```

Verify NetworkManager's `/etc/resolv.conf` points to `192.198.2.130` (if not, re-connect `<IFACE>` via `nmcli`), then test by domain name:

```bash
cat /etc/resolv.conf
```

```bash
nslookup www.netics.org
```

```bash
curl http://www.netics.org
```

```bash
nslookup google.com
```

---

### 8C. Test DNS & HTTP from All Clients (`RhodesIsland`, `Ursus`, `Laterano`)

Renew DHCP on each client (if not already pointing to `192.198.2.130`) and test both `nslookup` and `curl`:

**Alpine (`netics-pc` in Part A)**

```bash
udhcpc -i eth0 -q
```

```bash
cat /etc/resolv.conf
```

```bash
nslookup www.netics.org
```

```bash
nslookup www.netics.org 192.198.2.130
```

```bash
curl http://www.netics.org
```

*(If `curl` is missing on an Alpine client, install it while DNS works:)*

```bash
apk add curl
```

**Arch Linux (Client)**

```bash
nmcli device disconnect <IFACE> && nmcli device connect <IFACE>
```

```bash
nslookup www.netics.org
```

```bash
curl http://www.netics.org
```

**Ubuntu / Debian (Client)**

```bash
nmcli device disconnect <IFACE> && nmcli device connect <IFACE>
```

```bash
nslookup www.netics.org
```

```bash
nslookup www.netics.org 192.198.2.130
```

```bash
curl http://www.netics.org
```

**Windows (PowerShell)**

```powershell
ipconfig /renew
```

```powershell
ipconfig /flushdns
```

```powershell
nslookup www.netics.org
```

```powershell
nslookup www.netics.org 192.198.2.130
```

```powershell
curl.exe http://www.netics.org
```

*(Note: in PowerShell, `curl` is an alias for `Invoke-WebRequest`; use `curl.exe` for standard curl output or `Invoke-WebRequest http://www.netics.org`.)*

**macOS (Terminal)**

```bash
ipconfig set <IFACE> DHCP
```

```bash
nslookup www.netics.org
```

```bash
nslookup www.netics.org 192.198.2.130
```

```bash
curl http://www.netics.org
```

> **Quick Troubleshoot (Step 8):**
> - **`named-checkzone` fails on line 7 (`unexpected token` or `ignoring out-of-zone data`):** Missing leading spaces before `IN NS ns1.netics.org.`, or missing trailing dot `.` on `ns1.netics.org.` / `admin.netics.org.`.
> - **`named` fails to bind port `53` (`address in use`):** Another `named` or `systemd-resolved` is running. Check with:
>   ```bash
>   sudo ss -tulnp | grep :53
>   ```
>   Kill/stop the conflicting process, then start `named` again.
> - **`nginx` returns `403 Forbidden`:** Directory permissions block traversal. Fix permissions:
>   ```bash
>   chmod 755 /root
>   ```
>   *(Part B Arch Linux:)*
>   ```bash
>   sudo chmod 755 /srv/srv-yan && sudo chmod 644 /srv/srv-yan/index.html
>   ```
> - **`curl http://www.netics.org` works with `192.198.2.130` IP in `nslookup`, but `nslookup www.netics.org` without server fails:** Client `/etc/resolv.conf` or Windows DNS cache still has an old DNS server. Re-run DHCP renew + DNS flush, and turn off Wi-Fi!
> - **Clients can resolve `www.netics.org` but not `google.com`:** `recursion yes;` or `forwarders { 1.1.1.1; 8.8.8.8; };` is missing in `named.conf` (or Part B WAN ITS is offline).

---

## Step 10: Firewall & SSH Testing

> **Wait:** Apply these firewall rules **only after Steps 6, 7, and 8 pass**. Add rules in the **exact order below** (first match wins!).

### 10A. Apply Firewall Rules on R1, R2, R3

**R1**

```routeros
/ip firewall filter add chain=forward connection-state=established,related action=accept comment="stateful"
```

```routeros
/ip firewall filter add chain=forward connection-state=invalid action=drop comment="invalid"
```

**R2**

```routeros
/ip firewall filter add chain=forward connection-state=established,related action=accept comment="stateful"
```

```routeros
/ip firewall filter add chain=forward connection-state=invalid action=drop comment="invalid"
```

```routeros
/ip firewall filter add chain=forward src-address=192.198.1.0/24 dst-address=192.198.2.130 action=accept comment="Ursus to SRV-Yan, services filtered on R3"
```

```routeros
/ip firewall filter add chain=forward src-address=192.198.0.0/24 dst-address=192.198.1.0/24 action=accept comment="Rhodes to Ursus"
```

```routeros
/ip firewall filter add chain=forward src-address=192.198.2.0/25 dst-address=192.198.1.0/24 action=accept comment="Laterano to Ursus"
```

```routeros
/ip firewall filter add chain=forward src-address=192.198.1.0/24 action=drop log=yes log-prefix="URSUS-DROP:" comment="Ursus to everything else"
```

**R3**

```routeros
/ip firewall filter add chain=forward connection-state=established,related action=accept comment="stateful"
```

```routeros
/ip firewall filter add chain=forward connection-state=invalid action=drop comment="invalid"
```

```routeros
/ip firewall filter add chain=forward dst-address=192.198.2.130 protocol=udp dst-port=53 action=accept comment="DNS udp"
```

```routeros
/ip firewall filter add chain=forward dst-address=192.198.2.130 protocol=tcp dst-port=53 action=accept comment="DNS tcp"
```

```routeros
/ip firewall filter add chain=forward dst-address=192.198.2.130 protocol=tcp dst-port=80 action=accept comment="HTTP"
```

```routeros
/ip firewall filter add chain=forward dst-address=192.198.2.130 protocol=icmp action=accept comment="ICMP"
```

```routeros
/ip firewall filter add chain=forward src-address=192.198.0.0/24 dst-address=192.198.2.130 protocol=tcp dst-port=22 action=accept comment="SSH from Rhodes only"
```

```routeros
/ip firewall filter add chain=forward dst-address=192.198.2.130 action=drop log=yes log-prefix="SRV-DROP:" comment="everything else to SRV-Yan"
```

Verify exact rule order on each router:

```routeros
/ip firewall filter print
```

### 10B. Prepare `sshd` on `SRV-Yan` and Test Tools on Clients

**On `SRV-Yan` — Part A (Alpine `netics-pc`):**

```bash
apk add openssh
```

```bash
ssh-keygen -A
```

```bash
passwd
```

```bash
echo "PermitRootLogin yes" >> /etc/ssh/sshd_config
```

```bash
/usr/sbin/sshd
```

**On `SRV-Yan` — Part B (This Arch Linux Machine):**

`openssh` is already installed. Enable root password login temporarily via a clean drop-in file (or test with `ssh melontree@192.198.2.130`), generate host keys if needed, and start `sshd`:

```bash
sudo ssh-keygen -A
```

```bash
echo "PermitRootLogin yes" | sudo tee /etc/ssh/sshd_config.d/99-lab.conf
```

```bash
sudo systemctl restart sshd
```

*(Note: After the practicum ends, clean up the temporary root-login override and stop `sshd`:)*

```bash
sudo rm -f /etc/ssh/sshd_config.d/99-lab.conf && sudo systemctl stop sshd
```

**On Alpine Clients (`netics-pc` in Part A)** — BusyBox `nc` lacks `-z`, so install `netcat-openbsd` and `curl`:

```bash
apk add netcat-openbsd curl
```

**On Ubuntu Clients (`nc` missing):**

```bash
sudo apt update && sudo apt install -y netcat-openbsd curl
```

*(On **Arch Linux**, `openbsd-netcat` was installed in Pre-Lab. **macOS** has `nc` built in. **Windows** uses `Test-NetConnection`.)*

### 10C. Run the Access Policy Test Matrix

| Test | Expected Result |
|---|---|
| Any room → `SRV-Yan`: `ping`, `nslookup`, `curl` | **Works** |
| `RhodesIsland` → `SRV-Yan` port `22` | **Allowed** |
| `Laterano` or `Ursus` → `SRV-Yan` port `22` | **Times out (dropped)** |
| `RhodesIsland` → `Ursus`, `Laterano` → `Ursus` | **Works** |
| `Ursus` → `RhodesIsland`, `Laterano`, or `8.8.8.8` | **Dropped** |
| `RhodesIsland` ↔ `Laterano` | **Works** |

**1. Any room → SRV-Yan (should work):**

- **Linux / Alpine / macOS:**
  ```bash
  ping -c 3 192.198.2.130
  ```
  ```bash
  nslookup www.netics.org 192.198.2.130
  ```
  ```bash
  curl http://www.netics.org
  ```
- **Windows:**
  ```powershell
  ping -n 3 192.198.2.130
  ```
  ```powershell
  nslookup www.netics.org 192.198.2.130
  ```
  ```powershell
  curl.exe http://www.netics.org
  ```

**2. SSH Test from `RhodesIsland` (allowed):**

- **Linux / Alpine / macOS:**
  ```bash
  nc -zv -w 3 192.198.2.130 22
  ```
  ```bash
  ssh melontree@192.198.2.130
  ```
  *(Use `ssh root@192.198.2.130` for Part A Alpine, or for Part B if `99-lab.conf` was applied.)*
- **Windows (PowerShell):**
  ```powershell
  Test-NetConnection 192.198.2.130 -Port 22
  ```
  ```powershell
  ssh melontree@192.198.2.130
  ```

**3. SSH Test from `Laterano` and `Ursus` (should time out / fail):**

- **Linux / Alpine / macOS:**
  ```bash
  nc -zv -w 3 192.198.2.130 22
  ```
- **Windows (PowerShell):**
  ```powershell
  Test-NetConnection 192.198.2.130 -Port 22
  ```

**4. Room-to-Room & Internet Isolation Tests:**

From `RhodesIsland` and `Laterano` → `Ursus` (should **work**):

```bash
ping -c 3 <IP-Ursus>
```

*(Windows:)*

```powershell
ping -n 3 <IP-Ursus>
```

From `Ursus` → `RhodesIsland`, `Laterano`, and `8.8.8.8` (all should **fail / drop**):

```bash
ping -c 3 <IP-RhodesIsland>
```

```bash
ping -c 3 <IP-Laterano>
```

```bash
ping -c 3 8.8.8.8
```

*(Windows:)*

```powershell
ping -n 3 <IP-RhodesIsland>
```

```powershell
ping -n 3 <IP-Laterano>
```

```powershell
ping -n 3 8.8.8.8
```

**5. Verify Drop Logs on R2 and R3:**

```routeros
/log print where message~"DROP"
```

> **Quick Troubleshoot (Step 10):**
> - **Rule added out of order:** In `/ip firewall filter print`, check rule index numbers (`0`, `1`, `2`...). Move a misplaced rule with:
>   ```routeros
>   /ip firewall filter move <FROM-NUMBER> destination=<TO-NUMBER>
>   ```
> - **RhodesIsland → Ursus pings fail after firewall added:** Either R2 is missing `established,related` at the top, or `RhodesIsland`→`Ursus` was put *after* `Ursus to everything else` drop, or the Windows client in Ursus is blocking incoming ICMP.
> - **SSH from RhodesIsland connects to port 22 (`nc` succeeds) but `ssh` fails `Permission denied`:** On Arch Part B, either use your Arch username (`ssh melontree@192.198.2.130`) or make sure `/etc/ssh/sshd_config.d/99-lab.conf` exists and `sudo systemctl restart sshd` was run.
> - **`nc -zv` fails with invalid option `-z`:** You are running BusyBox `nc` (Alpine) instead of `netcat-openbsd`. Install `netcat-openbsd` (`apk add netcat-openbsd`) or test directly with `ssh -o ConnectTimeout=3 ...`.

---

## Step 11: Save, Export & Back Up Router Configurations

Run on each router:

**R1**

```routeros
/system backup save name=R1-final
```

```routeros
/export file=R1-final
```

**R2**

```routeros
/system backup save name=R2-final
```

```routeros
/export file=R2-final
```

**R3**

```routeros
/system backup save name=R3-final
```

```routeros
/export file=R3-final
```

Confirm files exist on each router:

```routeros
/file print
```

### Copy Backup & `.rsc` Files Off the Routers

Use any reachable router IP (e.g., `192.198.2.129` for R3 from `SRV-Yan`, or `192.198.2.161–163` from the Part B Management Laptop). Adjust router IP and filenames (`R1-final`, `R2-final`, `R3-final`):

**Linux / Alpine / macOS / Windows (OpenSSH):**

```bash
scp admin@<ROUTER-IP>:R3-final.backup .
```

```bash
scp admin@<ROUTER-IP>:R3-final.rsc .
```

*(If `scp` fails on older RouterOS with `subsystem request failed` or protocol error, add `-O` for legacy SCP:)*

```bash
scp -O admin@<ROUTER-IP>:R3-final.rsc .
```

*(On **Windows**, you can also open **WinBox → Files** and drag-and-drop the `.backup` and `.rsc` files directly to your desktop.)*

> **Part B Re-use Warning:** Keep **both** `.backup` and `.rsc`, **never** restore a GNS3 `.backup` onto a physical RouterBOARD (it breaks hardware interfaces/MACs). In Part B, if you import your Part A config, inspect the **`.rsc`** text export first so interface names match, upload via WinBox/SCP, then import it:
> ```routeros
> /import file-name=R1-final.rsc
> ```

---

## Troubleshooting Guide (Common Lab & Implementation Mistakes)

### 1. Cable Unplugged / Loose RJ45 / Wrong Port Plugged In
- **Symptoms:** Ping fails between directly connected routers; `/ip dhcp-client print` stays in `searching...`; client gets `169.254.x.x` or no IP.
- **Check on RouterOS:**
  ```routeros
  /interface ethernet print
  ```
  Look for the **`R` (Running)** flag on every active port (`ether1`–`ether5`). An interface without `R` has no physical/virtual link.
- **Fix:**
  1. Re-seat the RJ45 cable until it clicks and check link LEDs on both the RouterBOARD and the Mercusys switch / laptop NIC.
  2. Double-check the **Port Mapping Table**: especially **`R2 ether3 ↔ R3 ether2`**, **`R1 ether4 → WAN/NAT1`**, and **`R3 ether1 → SRV-Yan`**.
  3. On a laptop without built-in Ethernet using a USB-C/USB-A dongle, check `ip -br link` / `Get-NetAdapter` to confirm the dongle didn't disconnect or sleep.

### 2. Wi-Fi or Secondary Network Adapter Hijacking Traffic (Part B)
- **Symptoms:** `SRV-Yan` or a client laptop gets the right IP via Ethernet, but `curl http://www.netics.org` fails, `nslookup` queries the campus/home router, or `ping` routes out Wi-Fi (`wlo1`).
- **Fix:** Always disable Wi-Fi on laptops acting as `SRV-Yan`, clients, or Backbone management:
  - **Arch / Ubuntu:**
    ```bash
    nmcli radio wifi off
    ```
  - **Windows (Admin PowerShell):**
    ```powershell
    Disable-NetAdapter -Name "Wi-Fi" -Confirm:$false
    ```
  - **macOS:**
    ```bash
    networksetup -setairportpower en0 off
    ```

### 3. Cannot Reach RouterBOARDs via Backbone (`192.198.2.161–163`) in Part B
- **Symptoms:** Management laptop cannot `ssh` or connect via WinBox IP to R1/R2/R3.
- **Fix:**
  1. Verify Management Laptop has static IP `192.198.2.164/27` (`255.255.255.224`) on the wired port connected to `SW-Backbone`.
  2. Verify `ether5` on R1, R2, R3 has `192.198.2.161/27`, `.162/27`, `.163/27` and `R` flag.
  3. In WinBox, use the **Neighbors** tab and connect via **MAC Address** (Layer 2) if Layer 3 IP isn't responding yet.

### 4. Client Still Uses Old DNS / Stale Negative DNS Cache
- **Symptoms:** `nslookup www.netics.org 192.198.2.130` succeeds, but `nslookup www.netics.org` or `curl http://www.netics.org` fails or resolves to an old IP.
- **Fix:** Renew DHCP **and** flush the OS DNS cache:
  - **Arch / Ubuntu:**
    ```bash
    nmcli device disconnect <IFACE> && nmcli device connect <IFACE>
    ```
    ```bash
    sudo resolvectl flush-caches 2>/dev/null || true
    ```
  - **Windows:**
    ```powershell
    ipconfig /renew && ipconfig /flushdns
    ```
  - **macOS:**
    ```bash
    ipconfig set <IFACE> DHCP && sudo dscacheutil -flushcache && sudo killall -HUP mDNSResponder
    ```

### 5. `NetworkManager` Overwrites `/etc/resolv.conf` on Arch / Ubuntu
- **Symptoms:** You edit `/etc/resolv.conf` manually on `SRV-Yan`, and moments later NetworkManager overwrites it.
- **Fix:** Let DHCP set `192.198.2.130` automatically via `nmcli device disconnect <IFACE> && nmcli device connect <IFACE>`, or force it on the NetworkManager profile:
  ```bash
  nmcli connection modify "<CON-NAME>" ipv4.dns "192.198.2.130" ipv4.ignore-auto-dns yes && nmcli connection up "<CON-NAME>"
  ```

### 6. `named` or `nginx` Stopped After Reboot / GNS3 Restart / Closed Terminal
- **Symptoms:** DNS lookups time out (`connection timed out; no servers could be reached`) or `curl http://www.netics.org` returns `Connection refused`.
- **Fix:** Because `named` and `nginx` run inside `tmux` rather than background system daemons, any node reboot stops them (config files stay on disk). Re-launch inside `tmux`:
  - **Part A (Alpine):**
    ```bash
    tmux
    ```
    ```bash
    named -c /root/named.conf
    ```
    ```bash
    nginx -c /root/nginx.conf -g "daemon off;"
    ```
  - **Part B (This Arch Linux Machine):**
    ```bash
    tmux
    ```
    ```bash
    sudo named -g -c /srv/srv-yan/named.conf
    ```
    ```bash
    sudo nginx -c /srv/srv-yan/nginx.conf -g "daemon off;"
    ```

### 7. `nginx` Shows Wrong Page or `403 Forbidden`
- **Symptoms:** `curl http://www.netics.org` shows default Nginx welcome page or `403 Forbidden`.
- **Fix:**
  1. Ensure no system default `nginx` is running on port 80:
     ```bash
     sudo ss -tulnp | grep :80
     ```
     Stop it before starting your custom config:
     - **Arch / Ubuntu:**
       ```bash
       sudo systemctl stop nginx
       ```
     - **Alpine:**
       ```bash
       rc-service nginx stop
       ```
  2. Fix permissions and verify `index.html` shows `SRV-Yan` and `C06`:
     - **Alpine:**
       ```bash
       chmod 755 /root
       ```
     - **Arch Linux:**
       ```bash
       sudo chmod 755 /srv/srv-yan && sudo chmod 644 /srv/srv-yan/index.html
       ```

### 8. Firewall Tests Fail Unexpectedly (Everything Blocked or Nothing Blocked)
- **Symptoms:** Permitted traffic drops, or blocked traffic (e.g., `Ursus → 8.8.8.8` or `Laterano → SRV-Yan:22`) still succeeds.
- **Fix:**
  1. Run `/ip firewall filter print` on R1, R2, R3 and check **rule order**: `established,related` must be `#0`, `invalid` `#1`, specific `accept` rules next, and the `drop` rule **last**.
  2. Check `/log print where message~"DROP"` on R2 and R3 — if you see `URSUS-DROP:` or `SRV-DROP:` when testing valid traffic, a rule above the `drop` is missing or has a typo in `src-address` / `dst-address` / `dst-port` / `protocol`.
  3. On Windows/Ubuntu clients, temporarily disable the local host firewall (`ufw` / Windows Defender Firewall) so you are testing **MikroTik's** firewall, not the laptop's.

### 9. Forgot Which Physical Router Is R1, R2, or R3
- **Fix:** Check identity or Backbone IP on `ether5`:
  ```routeros
  /system identity print
  ```
  ```routeros
  /ip address print
  ```
  Always set the identity immediately after reset so the prompt shows `[admin@R1] >`:
  ```routeros
  /system identity set name=R1
  ```
