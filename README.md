# Final Practicum Guidebook — Computer Network (`192.198.0.0/22`, Group C06)

Modular, high-efficiency guidebook for **Part A (GNS3 Simulation)** and **Part B (Physical Lab Implementation)**, paired with pre-built configuration scripts [R1.rsc](./R1.rsc), [R2.rsc](./R2.rsc), and [R3.rsc](./R3.rsc), [Praktikum_Final.md](./Praktikum_Final.md), [subnet-allocation.md](./subnet-allocation.md), and [index.html](./index.html).

> **Role of This Machine (Arch Linux):** In **Part A**, `SRV-Yan` is an Alpine `netics-pc` node in GNS3. In **Part B**, **this Arch Linux machine acts directly as `SRV-Yan`** on its wired Ethernet port (`enp3s0`, MAC `34:5a:60:81:ef:ea`). All host-side tasks include copyable commands for **Arch Linux (This Machine)**, **Ubuntu / Debian**, **Windows**, **macOS**, and **Alpine (`netics-pc`)**.

---

## 1. High-Efficiency Execution Flow (Parallel vs. Sequential & Branches)

Do **not** configure one device from start to finish while teammates wait. Split the work into **parallel tracks** and **sequential gates**:

```mermaid
flowchart TD
    P0["Phase 0 (Online Pre-Lab): Prepare Arch SRV-Yan + R1/R2/R3 .rsc"] --> P1A
    P0 --> P1B

    subgraph PARALLEL_1 ["Parallel Track 1 (Start Immediately in Lab)"]
        P1A["Track A: Cable Topology + Reset R1/R2/R3 + Set Identity & ether5"]
        P1B["Track B (This Machine): Wi-Fi Off + Prepare /srv/srv-yan & sshd"]
    end

    P1A --> BR1{"Branch: MikroTik Setup"}
    BR1 -->|"Branch A (Fastest)"| IMP["Upload & /import R1.rsc, R2.rsc, R3.rsc (WinBox or SCP/SSH)"]
    BR1 -->|"Branch B (Manual)"| MAN["Run Divisions 3 -> 4 -> 5 -> 7 via CLI/WinBox"]

    IMP --> G1
    MAN --> G1
    P1B --> G1

    G1["Sequential Gate 1: DHCP Leases + OSPF 2 Full Neighbors + Ping + WAN 8.8.8.8"] --> G2["Sequential Gate 2: Start named & nginx in tmux -> Verify Client nslookup & curl"]
    G2 --> G3["Sequential Gate 3: Verify/Apply Firewall + Start sshd -> Run Full Access Matrix & Drop Logs"]
    G3 --> FIN["Final Step: /system backup save + /export file= + Copy Off Routers"]
```

### Parallel vs. Sequential Breakdown

| Phase | Mode | Who Does What | Dependency / Gate |
|---|---|---|---|
| **0. Pre-Lab (Online)** | Sequential (Before Lab) | Run **Section 2** on this Arch Linux laptop (`bind`, `nginx`, `tmux`, `openbsd-netcat`, SSH keys, `/srv/srv-yan`) | Must finish **before** entering offline Part B |
| **1. Hardware & Server Prep** | **Parallel** | **Person 1:** Wire cables + Reset R1, R2, R3 + Set Identities & `ether5` Backbone.<br>**Person 2 (This Laptop):** Turn off Wi-Fi, verify `enp3s0`, stage `/srv/srv-yan` configs, run `named-checkconf` & `named-checkzone`.<br>**Person 3:** Connect client PCs (`RhodesIsland`, `Ursus`, `Laterano`) & Management Laptop (`192.198.2.164/27` on `SW-Backbone`). | None — start all three at `t = 0` |
| **2. Router Config** | **Branch + Parallel** | Import [R1.rsc](./R1.rsc), [R2.rsc](./R2.rsc), [R3.rsc](./R3.rsc) simultaneously on R1–R3 (via **WinBox** or **SSH/SCP**), or run Divisions 3–5 manually. | Requires Phase 1 routers reset & cabled |
| **3. Core Verification** | **Sequential Gate** | Renew DHCP on `SRV-Yan` (`192.198.2.130`) + 3 clients → Check OSPF (`Full` × 2) → Ping client-to-client & `8.8.8.8` → Start `named` + `nginx` → Verify `nslookup` & `curl`. | **Must pass before Firewall testing** (if manual branch, apply Firewall only after this passes!) |
| **4. Firewall & Matrix** | **Sequential Gate** | Start `sshd` on `SRV-Yan` → Verify firewall rule order → Test all 6 rows of Access Policy Matrix → Check `/log` drop entries. | Requires Gate 3 passing |
| **5. Backup & Export** | **Parallel** | Save `.backup` and `.rsc` on R1, R2, R3 and copy off routers. | Final sign-off |

---

## 2. `SRV-Yan` Readiness Audit (This Arch Linux Machine)

Current status checked directly on this machine:

| Component | Current Status | Action Required |
|---|---|---|
| Wired NIC (`enp3s0`) | **Present** (`MAC: 34:5a:60:81:ef:ea`) | Plug into `R3 ether1`; disable Wi-Fi (`wlo1`) during lab |
| `openssh`, `curl`, `networkmanager` | **Installed** | Ready (`systemd-resolved` is `disabled`) |
| `bind` (`9.20.31-1`) | **Installed** | Ready (`named`, `named-checkconf`, `named-checkzone`, `nslookup`) |
| `nginx` (`1.30.9-1`), `tmux` (`3.8_a-1`), `openbsd-netcat` (`1.239_1-1`) | **Installed** | Ready |
| `/etc/ssh/ssh_host_*` keys | **Present** (`sshd` disabled) | Ready (`sshd` started in Division 6B / 7) |
| Staged configs in [srv-yan/](./srv-yan) | **Ready** | Copy to `/srv/srv-yan` with `sudo` below |

### Copy Staged Configs to `/srv/srv-yan` & Validate

All configs are pre-staged in [srv-yan/](./srv-yan) (`named.conf`, `db.netics.org`, `nginx.conf`). Copy them + [index.html](./index.html) to `/srv/srv-yan` and validate:

```bash
sudo mkdir -p /srv/srv-yan && sudo cp ~/fpjarkom/index.html ~/fpjarkom/srv-yan/named.conf ~/fpjarkom/srv-yan/db.netics.org ~/fpjarkom/srv-yan/nginx.conf /srv/srv-yan/ && sudo chmod 755 /srv/srv-yan && sudo chmod 644 /srv/srv-yan/index.html /srv/srv-yan/named.conf /srv/srv-yan/db.netics.org /srv/srv-yan/nginx.conf
```

```bash
sudo named-checkconf /srv/srv-yan/named.conf && sudo named-checkzone netics.org /srv/srv-yan/db.netics.org && sudo nginx -t -c /srv/srv-yan/nginx.conf
```

> **Quick Troubleshoot (Readiness Check):**
> - **Using a USB-to-Ethernet adapter instead of built-in `enp3s0`?** Its MAC address will differ from `34:5a:60:81:ef:ea`. Check its MAC in Division 4 and update R3's static lease.
> - **WinBox on Arch Linux?** WinBox is not installed on this machine (`winbox` package not found). Use **SSH/SCP** from this machine, or run **WinBox** from a Windows teammate's laptop on `SW-Backbone`.

---

## 3. Reference Tables (Subnetting & Cabling)

### Subnet Allocation (`192.198.0.0/22`)

| Segment | Hosts | Prefix | Network | Broadcast | DHCP Pool | Router Interface & IP |
|---|---:|---:|---|---|---|---|
| **RhodesIsland** | 220 | `/24` | `192.198.0.0` | `192.198.0.255` | `192.198.0.6 – 192.198.0.254` | `R1 ether1`: `192.198.0.1/24` |
| **Ursus** | 150 | `/24` | `192.198.1.0` | `192.198.1.255` | `192.198.1.6 – 192.198.1.254` | `R2 ether4`: `192.198.1.1/24` |
| **Laterano** | 75 | `/25` | `192.198.2.0` | `192.198.2.127` | `192.198.2.6 – 192.198.2.126` | `R3 ether4`: `192.198.2.1/25` |
| **Yan** | 20 | `/27` | `192.198.2.128` | `192.198.2.159` | `192.198.2.134 – 192.198.2.158` | `R3 ether1`: `192.198.2.129/27` |
| **Backbone** | ≥ 16 | `/27` | `192.198.2.160` | `192.198.2.191` | — | `R1/R2/R3 ether5`: `.161` / `.162` / `.163` |
| **Link R1–R3** | 2 | `/30` | `192.198.2.192` | `192.198.2.195` | — | `R1 ether3`: `.193` / `R3 ether3`: `.194` |
| **Link R2–R3** | 2 | `/30` | `192.198.2.196` | `192.198.2.199` | — | `R2 ether3`: `.197` / `R3 ether2`: `.198` |
| **Link R1–R2** | 2 | `/30` | `192.198.2.200` | `192.198.2.203` | — | `R1 ether2`: `.201` / `R2 ether2`: `.202` |

- **`SRV-Yan` Static Lease:** `192.198.2.130` (outside Yan DHCP pool).
- **Part B Management Laptop (on `SW-Backbone`):** `192.198.2.164/27`.

### Physical / GNS3 Port Mapping

| Link | Endpoint A | Endpoint B | Notes |
|---|---|---|---|
| LAN RhodesIsland | `R1 ether1` | `RhodesIsland` | `netics-pc` (`eth0`) / Physical PC LP |
| Link R1–R2 | `R1 ether2` | `R2 ether2` | Same port numbers |
| Link R1–R3 | `R1 ether3` | `R3 ether3` | Same port numbers |
| Link R2–R3 | `R2 ether3` | `R3 ether2` | **CROSSED PORTS (`ether3 ↔ ether2`)** |
| WAN Uplink | `R1 ether4` | `NAT1` / WAN ITS | GNS3 `NAT1` / Room LP2 WAN cable |
| LAN Ursus | `R2 ether4` | `Ursus` | `netics-pc` (`eth0`) / Physical PC LP |
| LAN SRV-Yan | `R3 ether1` | `SRV-Yan` | `netics-pc` (`eth0`) / **This Arch laptop (`enp3s0`)** |
| LAN Laterano | `R3 ether4` | `Laterano` | `netics-pc` (`eth0`) / Physical PC LP |
| Backbone | `R1/R2/R3 ether5` | `SW-Backbone` | Any free ports on unmanaged switch (+ Management Laptop in Part B) |

---

## Division 1: Topology Setup & Router Bootstrap

### 1.1 Wire Topology
- **Part A (GNS3):** Add `3 × MikroTik-CHR` (`R1`, `R2`, `R3`, ≥ 5 adapters each), `4 × netics-pc`, `1 × Switch` (`SW-Backbone`), `1 × NAT` (`NAT1`). Wire per table above and power on all nodes.
- **Part B (Physical):** Cable all RouterBOARDs, Mercusys switch (`SW-Backbone`), 3 client PCs, **this Arch laptop (`enp3s0`)** to `R3 ether1`, Management Laptop to `SW-Backbone`, and WAN ITS cable to `R1 ether4`.

### 1.2 Reset All 3 Routers (Do in Parallel)

Log in (`admin` / empty password) on each router console:

```routeros
/system reset-configuration no-defaults=yes skip-backup=yes
```

After reboot, set each router's identity and verify RouterOS **v7** + 5 interfaces:

**R1**

```routeros
/system identity set name=R1
```

**R2**

```routeros
/system identity set name=R2
```

**R3**

```routeros
/system identity set name=R3
```

**Verify on each router:**

```routeros
/system resource print
```

```routeros
/interface print
```

### 1.3 (Part B Only) Enable Backbone Access for the Management Laptop

If using **WinBox MAC-Neighbors**, skip adding `ether5` IP first. If using **SSH/SCP** or **WinBox IP**, set `ether5` on console:

**R1:**

```routeros
/ip address add address=192.198.2.161/27 interface=ether5
```

**R2:**

```routeros
/ip address add address=192.198.2.162/27 interface=ether5
```

**R3:**

```routeros
/ip address add address=192.198.2.163/27 interface=ether5
```

Assign `192.198.2.164/27` on the **Management Laptop** connected to `SW-Backbone`:

- **Windows (Admin PowerShell):**
  ```powershell
  Get-NetAdapter
  ```
  ```powershell
  Disable-NetAdapter -Name "Wi-Fi" -Confirm:$false
  ```
  ```powershell
  New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 192.198.2.164 -PrefixLength 27
  ```
- **Arch Linux / Ubuntu / Debian:**
  ```bash
  nmcli radio wifi off
  ```
  ```bash
  ip -br link
  ```
  ```bash
  sudo ip addr add 192.198.2.164/27 dev <IFACE>
  ```
- **macOS:**
  ```bash
  networksetup -listallhardwareports
  ```
  ```bash
  sudo networksetup -setmanual "Ethernet" 192.198.2.164 255.255.255.224
  ```

> **Quick Troubleshoot (Division 1):**
> - **RouterOS v6 in `/system resource print`:** Step 5 OSPF & `.rsc` files use **v7** syntax and will fail on v6.
> - **Fewer than 5 interfaces in GNS3:** Power off CHR → **Configure → Network → Adapters = 5** → Start.
> - **Default `defconf` still present:** Re-run reset and confirm `y`:
>   ```routeros
>   /system reset-configuration no-defaults=yes skip-backup=yes
>   ```

---

## Division 2: Fast-Track Router Setup via `.rsc` Import (Branched)

Choose **one** branch below to apply [R1.rsc](./R1.rsc), [R2.rsc](./R2.rsc), and [R3.rsc](./R3.rsc) in minutes. (If you prefer configuring division-by-division manually, skip to **Division 3**.)

> **Safe `ether5` Handling:** All three `.rsc` files check if `ether5` already has an IP (`:if ([:len [/ip address find interface=ether5]] = 0)`), so importing works **both** on a completely blank router **and** when `ether5` was pre-configured for Backbone SSH/SCP!
>
> **Important on `R3.rsc`:** `R3.rsc` pre-fills `34:5A:60:81:EF:EA` (this Arch laptop's `enp3s0` MAC). If you are in **GNS3 (Part A)** or using a **USB-Ethernet dongle**, update the lease MAC after import (step 2.4).

### Branch 2A: WinBox Method (GUI Drag-and-Drop — Windows / Wine)

1. Plug Management Laptop into `SW-Backbone` (static IP `192.198.2.164/27`, or Layer-2 **Neighbors** tab with no IP needed).
2. Open **3 WinBox windows**: connect to `R1` (`192.198.2.161` or MAC), `R2` (`192.198.2.162` or MAC), and `R3` (`192.198.2.163` or MAC) as `admin` with empty password.
3. Open **Files** in each WinBox window and drag-and-drop `R1.rsc` → R1, `R2.rsc` → R2, `R3.rsc` → R3.
4. Open **New Terminal** in each WinBox window and run:

**On R1:**

```routeros
/import file-name=R1.rsc
```

**On R2:**

```routeros
/import file-name=R2.rsc
```

**On R3:**

```routeros
/import file-name=R3.rsc
```

---

### Branch 2B: SSH / SCP Method Over Backbone (Arch / Ubuntu / macOS / Windows PowerShell)

From the Management Laptop (with `192.198.2.164/27` on `SW-Backbone` and `ether5` set on R1–R3):

1. Upload all 3 `.rsc` files in parallel/sequence from the `fpjarkom` folder:

```bash
scp R1.rsc admin@192.198.2.161:R1.rsc
```

```bash
scp R2.rsc admin@192.198.2.162:R2.rsc
```

```bash
scp R3.rsc admin@192.198.2.163:R3.rsc
```

*(If `scp` fails on older RouterOS with a protocol/subsystem error, use legacy SCP `-O`:)*

```bash
scp -O R1.rsc admin@192.198.2.161:R1.rsc
```

```bash
scp -O R2.rsc admin@192.198.2.162:R2.rsc
```

```bash
scp -O R3.rsc admin@192.198.2.163:R3.rsc
```

2. Import via SSH (or run interactively after `ssh admin@192.198.2.16x`):

```bash
ssh admin@192.198.2.161 "/import file-name=R1.rsc"
```

```bash
ssh admin@192.198.2.162 "/import file-name=R2.rsc"
```

```bash
ssh admin@192.198.2.163 "/import file-name=R3.rsc"
```

---

### Branch 2C: Direct Console / GNS3 Terminal Paste

If working directly in GNS3 console or serial console with no SCP/WinBox: open `R1.rsc`, `R2.rsc`, and `R3.rsc` and paste their contents directly into each router's terminal, OR transfer via a temporary HTTP server on your host (`python3 -m http.server 8000`) and `/tool fetch` once Backbone/IP is reachable.

---

### 2.4 Post-Import Verification & `SRV-Yan` MAC Adjustment

1. If `SRV-Yan` is **GNS3 (`netics-pc`)** or a **USB-Ethernet dongle** (MAC ≠ `34:5A:60:81:EF:EA`), check its real MAC (`ip link show eth0` or `ip link show <IFACE>`), then update R3's static lease:

```routeros
/ip dhcp-server lease print
```

```routeros
/ip dhcp-server lease set [find address=192.198.2.130] mac-address=<MAC-SRV-YAN>
```

2. Verify every router imported cleanly with zero partial abort:

```routeros
/ip address print
```

```routeros
/routing ospf neighbor print
```

```routeros
/ip firewall filter print
```

> **Quick Troubleshoot (Division 2):**
> - **`/import` stopped halfway with `failure: already have such address` or `item with such name already exists`:** The router was not reset cleanly (`no-defaults=yes`), or `/import` was run twice. Reset and re-import:
>   ```routeros
>   /system reset-configuration no-defaults=yes skip-backup=yes
>   ```
>   (If Part B SSH, re-add `ether5` first, then `/import`.)
> - **Need to run Divisions 4–5 checks without firewall interfering while debugging:** Temporarily disable forward drops on R2/R3:
>   ```routeros
>   /ip firewall filter disable [find action=drop]
>   ```
>   Re-enable once fixed:
>   ```routeros
>   /ip firewall filter enable [find action=drop]
>   ```

**If `.rsc` import succeeded**, jump directly to **Division 4.3 (Client DHCP)** → **Division 6 (`SRV-Yan` Services)** → **Division 7.2 (Test Matrix)**. Otherwise, follow **Divisions 3–7** manually.

---

## Division 3: IP Addressing & Backbone Ping (Manual Branch)

*(Skip if you already imported `.rsc` in Division 2.)*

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

**Verify on each router & test Backbone pings:**

```routeros
/ip address print
```

- **R1:**
  ```routeros
  /ping 192.198.2.162 count=3
  ```
  ```routeros
  /ping 192.198.2.163 count=3
  ```
- **R2:**
  ```routeros
  /ping 192.198.2.161 count=3
  ```
  ```routeros
  /ping 192.198.2.163 count=3
  ```
- **R3:**
  ```routeros
  /ping 192.198.2.161 count=3
  ```
  ```routeros
  /ping 192.198.2.162 count=3
  ```

> **Quick Troubleshoot (Division 3):**
> - **Backbone ping timeout:** Run `/interface print` and confirm `ether5` has the `R` flag; confirm all `ether5` IPs end in `/27`.
> - **Typo on an IP:** Find its index in `/ip address print` and remove it:
>   ```routeros
>   /ip address remove <NUMBER>
>   ```

---

## Division 4: DHCP Server, Static Lease & Client Onboarding

*(Skip 4.1–4.2 if you already imported `.rsc` in Division 2 and verified MAC.)*

### 4.1 Configure DHCP Servers & DNS (`192.198.2.130`) on Routers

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

### 4.2 Add `SRV-Yan` Static Lease on R3

Read `link/ether` on `SRV-Yan`:

- **Part A (`netics-pc` Alpine):**
  ```bash
  ip link show eth0
  ```
- **Part B (This Arch Linux Machine — built-in `enp3s0` is `34:5a:60:81:ef:ea`):**
  ```bash
  ip link show enp3s0
  ```

Add on **R3**:

```routeros
/ip dhcp-server lease add address=192.198.2.130 mac-address=<MAC-SRV-YAN> server=dhcp-yan
```

### 4.3 Obtain DHCP Addresses on `SRV-Yan` and All Clients

**`SRV-Yan` — Part B (This Arch Linux Machine):**

```bash
nmcli radio wifi off
```

```bash
nmcli device disconnect enp3s0 && nmcli device connect enp3s0
```

```bash
ip -br addr
```

```bash
ip route
```

**`SRV-Yan` & Clients — Part A (`netics-pc` Alpine):**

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

**Clients — Arch Linux:**

```bash
nmcli radio wifi off
```

```bash
nmcli device disconnect <IFACE> && nmcli device connect <IFACE>
```

```bash
ip -br addr && ip route && cat /etc/resolv.conf
```

**Clients — Ubuntu / Debian:**

```bash
nmcli device disconnect <IFACE> && nmcli device connect <IFACE>
```

*(Headless / `dhclient` fallback:)*

```bash
sudo ip link set <IFACE> up && sudo dhclient -r <IFACE> && sudo dhclient <IFACE>
```

```bash
ip -br addr && ip route && resolvectl status <IFACE>
```

**Clients — Windows (PowerShell):**

```powershell
Disable-NetAdapter -Name "Wi-Fi" -Confirm:$false
```

```powershell
ipconfig /release && ipconfig /renew
```

```powershell
ipconfig /all
```

**Clients — macOS (Terminal):**

```bash
networksetup -listallhardwareports
```

```bash
ipconfig set <IFACE> DHCP
```

```bash
ifconfig <IFACE> && netstat -rn -f inet && scutil --dns | grep nameserver
```

**Verify on Routers:**

```routeros
/ip dhcp-server print
```

```routeros
/ip dhcp-server lease print
```

> **Quick Troubleshoot (Division 4):**
> - **`SRV-Yan` got `192.198.2.134–158` instead of `.130`:** Check MAC on R3, delete the dynamic lease, then reconnect:
>   ```routeros
>   /ip dhcp-server lease print
>   ```
>   ```routeros
>   /ip dhcp-server lease remove <NUMBER>
>   ```
>   ```bash
>   nmcli device disconnect enp3s0 && nmcli device connect enp3s0
>   ```
> - **DHCP server flagged `I` (invalid):** Interface has no IP or wrong `interface=` selected.

---

## Division 5: OSPF Routing, WAN NAT Uplink & Connectivity Gate

*(Skip 5.1–5.2 if you already imported `.rsc` in Division 2.)*

### 5.1 Configure OSPF (RouterOS v7)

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

### 5.2 Configure WAN DHCP Client, Masquerade NAT & Default Route (R1)

```routeros
/ip dhcp-client add interface=ether4 disabled=no use-peer-dns=no add-default-route=yes comment="uplink to NAT"
```

```routeros
/ip firewall nat add chain=srcnat out-interface=ether4 action=masquerade comment="NAT internet via ether4"
```

```routeros
/routing ospf instance set [find name=ospf1] originate-default=if-installed
```

### 5.3 Sequential Gate 1 Verification (Before Firewall!)

1. **On R1, R2, R3** — confirm 2 neighbors in `Full` state and `0.0.0.0/0` (`DAo` on R2/R3):

```routeros
/routing ospf neighbor print
```

```routeros
/ip route print
```

```routeros
/ip route print where dst-address=0.0.0.0/0
```

2. **On R1** — confirm WAN DHCP `bound`:

```routeros
/ip dhcp-client print
```

```routeros
/tool fetch url="http://google.com" mode=http
```

3. **On every client & `SRV-Yan`** — ping each other and `8.8.8.8`:

- **Linux / Alpine / macOS:**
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
  ```bash
  ping -c 3 8.8.8.8
  ```
- **Windows:**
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
  ```powershell
  ping -n 3 8.8.8.8
  ```

> **Quick Troubleshoot (Division 5):**
> - **OSPF neighbor stuck in `Init`/`ExStart` or missing:** Verify `R2 ether3 ↔ R3 ether2` cabling, matching `/30` masks, `type=ptp`, and unique `router-id`.
> - **Windows/Ubuntu client drops incoming pings:** Allow ICMP on Windows (`New-NetFirewallRule -DisplayName "Allow ICMPv4" -Protocol ICMPv4 -IcmpType 8 -Action Allow`) or Ubuntu (`sudo ufw allow proto icmp`).
> - **`/ip dhcp-client` stuck `searching...`:** Check `R1 ether4` link (`R` flag in `/interface print`).

---

## Division 6: DNS (`named`), HTTP (`nginx`) & SSH (`sshd`) on `SRV-Yan`

### Branch 6A: Part A — Alpine Linux (`netics-pc` in GNS3)

1. Temporarily set DNS to install packages:

```bash
echo "nameserver 8.8.8.8" > /etc/resolv.conf
```

```bash
apk update && apk add nginx bind tmux curl openssh
```

2. Write `/root/named.conf` and `/root/db.netics.org` (keep leading spaces on `IN NS`!):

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
named-checkconf /root/named.conf && named-checkzone netics.org /root/db.netics.org
```

3. Write `/root/index.html` (`C06`) and `/root/nginx.conf`:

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

4. Start `named` & `nginx` in `tmux`, plus `sshd` (for Division 7):

```bash
tmux
```

Pane 1 (`named`):

```bash
named -c /root/named.conf && ps | grep named
```

Split (`Ctrl-B` then `%`) → Pane 2 (`nginx`):

```bash
nginx -c /root/nginx.conf -g "daemon off;"
```

Split (`Ctrl-B` then `"`) → Pane 3 (`sshd` + self-test):

```bash
ssh-keygen -A && passwd
```

```bash
echo "PermitRootLogin yes" >> /etc/ssh/sshd_config && /usr/sbin/sshd
```

```bash
echo "nameserver 192.198.2.130" > /etc/resolv.conf
```

```bash
nslookup www.netics.org && nslookup google.com && curl http://www.netics.org
```

---

### Branch 6B: Part B — This Arch Linux Machine (`/srv/srv-yan`)

*(Assumes **Section 2 Pre-Lab** was completed so `/srv/srv-yan` is already staged.)*

1. Confirm wired interface `enp3s0` has `192.198.2.130/27` and free ports `53` and `80`:

```bash
ip -br addr
```

```bash
sudo systemctl stop named nginx systemd-resolved 2>/dev/null || true
```

2. Launch `tmux` with `named` and `nginx` in separate panes:

```bash
tmux
```

Pane 1 (`named` foreground with live logs):

```bash
sudo named -g -c /srv/srv-yan/named.conf
```

Split (`Ctrl-B` then `%`) → Pane 2 (`nginx` foreground):

```bash
sudo nginx -c /srv/srv-yan/nginx.conf -g "daemon off;"
```

Split (`Ctrl-B` then `"`) → Pane 3 (`sshd` + self-test):

```bash
echo "PermitRootLogin yes" | sudo tee /etc/ssh/sshd_config.d/99-lab.conf
```

```bash
sudo systemctl restart sshd
```

```bash
nslookup www.netics.org 127.0.0.1 && curl http://www.netics.org
```

*(After the practicum ends, remove the temporary SSH override and stop `sshd`:)*

```bash
sudo rm -f /etc/ssh/sshd_config.d/99-lab.conf && sudo systemctl stop sshd
```

---

### 6.3 Sequential Gate 2: Client DNS & HTTP Verification

Run on **RhodesIsland**, **Ursus**, and **Laterano**:

- **Alpine (`netics-pc`):**
  ```bash
  udhcpc -i eth0 -q
  ```
  ```bash
  apk add curl netcat-openbsd
  ```
  ```bash
  nslookup www.netics.org && nslookup www.netics.org 192.198.2.130 && curl http://www.netics.org
  ```
- **Arch Linux:**
  ```bash
  nmcli device disconnect <IFACE> && nmcli device connect <IFACE>
  ```
  ```bash
  nslookup www.netics.org && curl http://www.netics.org
  ```
- **Ubuntu / Debian:**
  ```bash
  nmcli device disconnect <IFACE> && nmcli device connect <IFACE>
  ```
  ```bash
  sudo apt update && sudo apt install -y netcat-openbsd curl
  ```
  ```bash
  nslookup www.netics.org && curl http://www.netics.org
  ```
- **Windows (PowerShell):**
  ```powershell
  ipconfig /renew && ipconfig /flushdns
  ```
  ```powershell
  nslookup www.netics.org && nslookup www.netics.org 192.198.2.130 && curl.exe http://www.netics.org
  ```
- **macOS:**
  ```bash
  ipconfig set <IFACE> DHCP && sudo dscacheutil -flushcache && sudo killall -HUP mDNSResponder
  ```
  ```bash
  nslookup www.netics.org && curl http://www.netics.org
  ```

> **Quick Troubleshoot (Division 6):**
> - **Port `53` or `80` already in use:** Find and stop the conflicting service:
>   ```bash
>   sudo ss -tulnp | grep -E ':53|:80'
>   ```
> - **`nginx` `403 Forbidden`:** Fix directory traversal permissions:
>   ```bash
>   chmod 755 /root
>   ```
>   *(Arch Part B:)*
>   ```bash
>   sudo chmod 755 /srv/srv-yan && sudo chmod 644 /srv/srv-yan/index.html
>   ```
> - **`named-checkzone` error:** Check leading spaces before `IN NS` and trailing dots on `ns1.netics.org.` and `admin.netics.org.`.

---

## Division 7: Firewall Setup & Access Policy Matrix

### 7.1 Apply Firewall Rules (Manual Branch Only — `.rsc` Already Includes These)

Apply **only after** Divisions 5 and 6 pass, in this **exact order**:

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

**Verify rule order on R1, R2, R3:**

```routeros
/ip firewall filter print
```

### 7.2 Sequential Gate 3: Run Full Access Policy Test Matrix

| Test | Expected |
|---|---|
| Any room → `SRV-Yan`: `ping`, `nslookup`, `curl` | **Works** |
| `RhodesIsland` → `SRV-Yan` TCP `22` | **Allowed** |
| `Laterano` or `Ursus` → `SRV-Yan` TCP `22` | **Times out (dropped)** |
| `RhodesIsland` → `Ursus`, `Laterano` → `Ursus` | **Works** |
| `Ursus` → `RhodesIsland`, `Laterano`, or `8.8.8.8` | **Dropped** |
| `RhodesIsland` ↔ `Laterano` | **Works** |

**1. Any room → SRV-Yan (all should work):**

- **Linux / Alpine / macOS:**
  ```bash
  ping -c 3 192.198.2.130 && nslookup www.netics.org 192.198.2.130 && curl http://www.netics.org
  ```
- **Windows:**
  ```powershell
  ping -n 3 192.198.2.130; nslookup www.netics.org 192.198.2.130; curl.exe http://www.netics.org
  ```

**2. SSH Test from `RhodesIsland` (allowed):**

- **Linux / Alpine / macOS:**
  ```bash
  nc -zv -w 3 192.198.2.130 22
  ```
  ```bash
  ssh melontree@192.198.2.130
  ```
  *(Use `ssh root@192.198.2.130` for Part A Alpine, or Part B with `99-lab.conf`.)*
- **Windows (PowerShell):**
  ```powershell
  Test-NetConnection 192.198.2.130 -Port 22
  ```
  ```powershell
  ssh melontree@192.198.2.130
  ```

**3. SSH Test from `Laterano` and `Ursus` (must time out):**

- **Linux / Alpine / macOS:**
  ```bash
  nc -zv -w 3 192.198.2.130 22
  ```
- **Windows:**
  ```powershell
  Test-NetConnection 192.198.2.130 -Port 22
  ```

**4. Room-to-Room & Internet Isolation:**

From `RhodesIsland` and `Laterano` → `Ursus` (**works**):

```bash
ping -c 3 <IP-Ursus>
```

*(Windows:)*

```powershell
ping -n 3 <IP-Ursus>
```

From `Ursus` → `RhodesIsland`, `Laterano`, and `8.8.8.8` (**all drop**):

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

**5. Check Drop Logs on R2 and R3:**

```routeros
/log print where message~"DROP"
```

> **Quick Troubleshoot (Division 7):**
> - **Misplaced rule order:** Move rule to its proper index:
>   ```routeros
>   /ip firewall filter move <FROM-NUMBER> destination=<TO-NUMBER>
>   ```
> - **BusyBox `nc` rejects `-z`:** Install `netcat-openbsd`:
>   ```bash
>   apk add netcat-openbsd
>   ```

---

## Division 8: Save, Export & Back Up Router Configurations

Run in parallel on all 3 routers:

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

Verify and copy files off (or drag out via WinBox **Files**):

```routeros
/file print
```

```bash
scp admin@<ROUTER-IP>:R3-final.backup . && scp admin@<ROUTER-IP>:R3-final.rsc .
```

*(Legacy SCP fallback if needed:)*

```bash
scp -O admin@<ROUTER-IP>:R3-final.rsc .
```

---

## Troubleshooting Guide (Common Mistakes & Fast Fixes)

### 1. Cable Unplugged / Loose RJ45 / Wrong Port
- **Check:**
  ```routeros
  /interface ethernet print
  ```
  Every active port (`ether1`–`ether5`) must show **`R` (Running)**.
- **Fix:** Re-seat cables, check switch LEDs, and verify **`R2 ether3 ↔ R3 ether2`** (crossed ports!).

### 2. Wi-Fi or Secondary Interface Hijacking Laptop Traffic (Part B)
- **Fix:** Disable Wi-Fi on `SRV-Yan`, Management Laptop, and any client laptop:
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

### 3. `NetworkManager` Overwrites `/etc/resolv.conf` on Arch / Ubuntu
- **Fix:** Reconnect via `nmcli` so DHCP sets `192.198.2.130`, or pin DNS on the wired profile:
  ```bash
  nmcli connection modify "<CON-NAME>" ipv4.dns "192.198.2.130" ipv4.ignore-auto-dns yes && nmcli connection up "<CON-NAME>"
  ```

### 4. Client Still Uses Old DNS / Stale Negative Cache
- **Arch / Ubuntu:**
  ```bash
  nmcli device disconnect <IFACE> && nmcli device connect <IFACE> && sudo resolvectl flush-caches 2>/dev/null || true
  ```
- **Windows:**
  ```powershell
  ipconfig /renew && ipconfig /flushdns
  ```
- **macOS:**
  ```bash
  ipconfig set <IFACE> DHCP && sudo dscacheutil -flushcache && sudo killall -HUP mDNSResponder
  ```

### 5. `named` / `nginx` Stopped After Reboot or Closed Terminal
- **Fix:** Configs persist on disk; relaunch inside `tmux`:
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

### 6. `nginx` Shows Wrong Page or `403 Forbidden`
- **Fix:** Stop any default system `nginx`, fix permissions, and confirm `index.html` shows `SRV-Yan` / `C06`:
  ```bash
  sudo ss -tulnp | grep :80
  ```
  ```bash
  sudo systemctl stop nginx
  ```
  ```bash
  sudo chmod 755 /srv/srv-yan && sudo chmod 644 /srv/srv-yan/index.html
  ```

### 7. Forgot Which RouterBOARD Is R1, R2, or R3
- **Fix:** Check identity/IP on console:
  ```routeros
  /system identity print
  ```
  ```routeros
  /ip address print
  ```
