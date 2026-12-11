# Subnet Allocation — 192.198.0.0/22

Updated with prefix **192.198**, so the address block is `192.198.0.0/22` (`192.198.0.0` – `192.198.3.255`). The subnet sizes and layout are unchanged.

## Subnet Division

| Segment | Host Requirement | Prefix | Network Address | Broadcast Address | DHCP Pool |
|---|---:|---:|---|---|---|
| Yan | 20 | /27 | 192.198.2.128 | 192.198.2.159 | 192.198.2.134 – 192.198.2.158 |
| Laterano | 75 | /25 | 192.198.2.0 | 192.198.2.127 | 192.198.2.6 – 192.198.2.126 |
| RhodesIsland | 220 | /24 | 192.198.0.0 | 192.198.0.255 | 192.198.0.6 – 192.198.0.254 |
| Ursus | 150 | /24 | 192.198.1.0 | 192.198.1.255 | 192.198.1.6 – 192.198.1.254 |
| Link R1–R3 | 2 | /30 | 192.198.2.192 | 192.198.2.195 | — |
| Link R2–R3 | 2 | /30 | 192.198.2.196 | 192.198.2.199 | — |
| Link R1–R2 | 2 | /30 | 192.198.2.200 | 192.198.2.203 | — |
| Backbone | ≥ 16 | /27 | 192.198.2.160 | 192.198.2.191 | — |

## Router Interface Addresses (Part A, Step 3)

| Segment | Router Interface | IP Address |
|---|---|---|
| RhodesIsland | R1 `ether1` | `192.198.0.1/24` |
| Ursus | R2 `ether4` | `192.198.1.1/24` |
| Laterano | R3 `ether4` | `192.198.2.1/25` |
| Yan | R3 `ether1` | `192.198.2.129/27` |
| Link R1–R3 | R1 `ether3` / R3 `ether3` | `192.198.2.193/30` / `192.198.2.194/30` |
| Link R2–R3 | R2 `ether3` / R3 `ether2` | `192.198.2.197/30` / `192.198.2.198/30` |
| Link R1–R2 | R1 `ether2` / R2 `ether2` | `192.198.2.201/30` / `192.198.2.202/30` |
| Backbone | R1 / R2 / R3 `ether5` | `192.198.2.161` / `192.198.2.162` / `192.198.2.163` (`/27`) |

## SRV-Yan Static Lease

The SRV-Yan static lease can be **`192.198.2.130`**, which is outside the Yan DHCP pool, bound to its MAC address.
