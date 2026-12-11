# Computer Network Final Practicum

## Working Terms and Conditions

1. Practitioners are expected to have studied the materials presented from module 1 to module 5.
2. Practitioners may view online references, but **MUST NOT use AI Overview/LLM** to answer the questions.
3. Part A is worked on in GNS3 first (outside practicum session).
4. Practical Session (Part B) is conducted for 2 hours and the examining assistant will assess for 30 minutes after completion.
5. There is no remedial for this final practical, and it is conducted offline.

## Topology

The original diagram is represented below as a text-based connection table. Router identities and interface endpoints follow the diagram and the Port Mapping table in the source document.

### Connection Table

| No. | Connection / Segment | Endpoint A | Endpoint B | Description |
|---:|---|---|---|---|
| 1 | NAT / WAN ITS | NAT1 (`nat0`) | R1 (`ether4`) | R1 uplink to NAT1 / WAN ITS |
| 2 | LAN RhodesIsland | R1 (`ether1`) | PC RhodesIsland (`eth0`) | RhodesIsland client LAN |
| 3 | Link R1–R2 | R1 (`ether2`) | R2 (`ether2`) | Point-to-point router link |
| 4 | Link R1–R3 | R1 (`ether3`) | R3 (`ether3`) | Point-to-point router link |
| 5 | Link R2–R3 | R2 (`ether3`) | R3 (`ether2`) | Point-to-point router link |
| 6 | LAN Ursus | R2 (`ether4`) | PC Ursus (`eth0`) | Ursus client LAN |
| 7 | LAN SRV-Yan | R3 (`ether1`) | SRV-Yan (`eth0`) | Server LAN |
| 8 | LAN Laterano | R3 (`ether4`) | PC Laterano (`eth0`) | Laterano client LAN |
| 9 | Backbone | R1 (`ether5`) | SW-Backbone (any free port) | Router-to-backbone switch connection |
| 10 | Backbone | R2 (`ether5`) | SW-Backbone (any free port) | Router-to-backbone switch connection |
| 11 | Backbone | R3 (`ether5`) | SW-Backbone (any free port) | Router-to-backbone switch connection |

**Backbone switch:** R1, R2, and R3 `ether5` interfaces connect to separate free ports on the same unmanaged SW-Backbone switch. The source diagram labels the switch-side ports as `e1` and `e2` for two connections; it does not provide a complete fixed port assignment for all three connections.

### Router Interface Summary

| Router | Interface | Connected Device / Segment |
|---|---|---|
| R1 | `ether1` | PC RhodesIsland |
| R1 | `ether2` | R2 `ether2` |
| R1 | `ether3` | R3 `ether3` |
| R1 | `ether4` | NAT1 / WAN ITS |
| R1 | `ether5` | SW-Backbone |
| R2 | `ether2` | R1 `ether2` |
| R2 | `ether3` | R3 `ether2` |
| R2 | `ether4` | PC Ursus |
| R2 | `ether5` | SW-Backbone |
| R3 | `ether1` | SRV-Yan |
| R3 | `ether2` | R2 `ether3` |
| R3 | `ether3` | R1 `ether3` |
| R3 | `ether4` | PC Laterano |
| R3 | `ether5` | SW-Backbone |

## Node Mapping

| Node | Role | Implementation | GNS3 |
|---|---|---|---|
| R1, R2, R3 | MikroTik routers, each serving one room | MikroTik Routerboard | MikroTik-CHR |
| SW-Backbone | Backbone network switch | Mercusys switch | Switch |
| RhodesIsland | Test client | PC LP | netics-pc |
| Laterano | Test client | PC LP | netics-pc |
| Ursus | Test client | PC LP | netics-pc |
| SRV-Yan | Always obtains a fixed address via DHCP static lease; DNS (`named`) and NGINX | Group laptop (Ubuntu VM, bridged) | netics-pc |
| Laptop | MikroTik management | Group laptop | — |

## Port Mapping

| Link | Endpoint 1 | Endpoint 2 |
|---|---|---|
| LAN RhodesIsland | R1 `ether1` | PC RhodesIsland |
| Link R1–R2 | R1 `ether2` | R2 `ether2` |
| Link R1–R3 | R1 `ether3` | R3 `ether3` |
| Link R2–R3 | R2 `ether3` | R3 `ether2` |
| LAN Ursus | R2 `ether4` | PC Ursus |
| LAN SRV-Yan | R3 `ether1` | SRV-Yan |
| LAN Laterano | R3 `ether4` | PC Laterano |
| Backbone | R1 `ether5`, R2 `ether5`, R3 `ether5` | SW-Backbone (any free unmanaged-switch ports) |
| NAT / WAN ITS | R1 `ether4` | — |

## Subnet Division

| Segment | Host Requirement | Prefix | Network Address | Broadcast Address | DHCP Pool |
|---|---:|---|---|---|---|
| Yan | 20 | | | | |
| Laterano | 75 | | | | |
| RhodesIsland | 220 | | | | |
| Ursus | 150 | | | | |
| Link R1–R3 | 2 | | | | — |
| Link R2–R3 | 2 | | | | — |
| Link R1–R2 | 2 | | | | — |
| Backbone | At least `2^(n+1)` interfaces, where `n` is the number of MikroTik routers in the topology | | | | — |

## PART A

1. Based on the given topology, perform the simulation and setup in GNS3 (MikroTik CHR as R1–R3, netics-pc as clients and SRV-Yan).
2. Design and calculate the subnet allocation based on segment division and the minimum number of clients, including the Backbone subnet that can accommodate at least `2^(n+1)` interfaces (`n` = total number of MikroTik routers in the topology). Determine the prefix, network address, broadcast address, and DHCP pool for each segment.

   **Note:**
   - DHCP pool is only for the Yan, Laterano, Ursus, and RhodesIsland segments, leaving several initial addresses so that the SRV-Yan static lease address lies outside the pool.
   - The IP Prefix used matches the announced IP prefix division, `[IP Prefix].0.0/22`.

3. Assign IP addresses to all router interfaces according to the design, including `ether5` (Backbone) on all three routers. Prove that R1, R2, and R3 can ping each other through the Backbone network.
4. Configure and enable the DHCP server on MikroTik according to the pool requirements of each segment. SRV-Yan must always receive the same address via static lease (outside the pool; static lease IP is flexible).
5. Configure Dynamic Routing using OSPF on R1, R2, and R3 (no static routes between routers allowed). Links between routers are point-to-point type, LAN and Backbone interfaces are advertised as passive, and uplink interface is not included.
6. Ensure all clients (Ursus, RhodesIsland, Laterano, SRV-Yan) can ping each other.
7. Connect R1 `ether4` to NAT1. Enable DHCP client on that interface, configure NAT (masquerade), and distribute R1's default route to R2 and R3 via OSPF.
8. Set SRV-Yan as the authoritative DNS server for the `netics.org` zone using BIND (`named.conf.local`, `db.netics.org`, and `named.conf.options`), with `ns1.netics.org` and `www.netics.org` pointing to SRV-Yan's own IP address. Set SRV-Yan also as an HTTP server using NGINX serving `www.netics.org` with the provided `index.html` file.

   **Note:** For DNS, include forwarder options `1.1.1.1` or `8.8.8.8` in `named.conf.options`.

9. Distribute the DNS server address to all LANs through the DHCP server on each router.
10. Apply firewall rules on the forward chain according to the Access Policy Table below. Pay attention to rule order (first match), stateful nature (`established`, `related`), dropping invalid packets, and log settings on the final drop rule. Adjust configurations on R1, R2, and R3 as needed according to their access policy table requirements.
11. Save configuration using RouterOS built-in utilities (binary backup and text export `.rsc`).

### Access Policy Table

| No. | Source → Destination | Service | Action |
|---:|---|---|---|
| 1 | All rooms → SRV-Yan | DNS (UDP/TCP 53), HTTP (TCP 80), ICMP | Accept |
| 2 | RhodesIsland → SRV-Yan | SSH (TCP 22) | Accept |
| 3 | Other rooms → SRV-Yan | Services other than those above | Drop |
| 4 | Ursus → All destinations except SRV-Yan | All services | Drop |
| 5 | RhodesIsland and Laterano → Ursus | All services | Accept |

## PART B (Final Practical Session)

1. Real implementation using the same topology on MikroTik RouterBOARD, Mercusys switch, and physical PCs, with additional access to MikroTik via the Backbone network.
2. Attach cables, reset configuration of each RouterBOARD, and set identity in terminal of each RouterBOARD according to router name.
3. Assign `ether5` of each router according to topology design in Part A, then manage all routers (MikroTik RouterBOARD) through the Backbone network using one of the group's laptops.
4. Implement entire Part A on RouterBOARD. For SRV-Yan, use Ubuntu VM (bridged to Ethernet port) on one of group's laptops (different from MikroTik management laptop), with bind9/named and nginx pre-installed. Use VM MAC address for static lease.
5. MikroTik configuration can be done by any method (one by one, or using techniques taught in GitHub module, e.g. import `.rsc` file).
6. NAT Node is replaced with WAN ITS, which can be taken from the Ethernet cable present in room LP2.

---

*Good luck working on it, ~Asdos Jarkom'26*
