# R3 Configuration (RouterOS v7)
# Apply on a freshly reset router: /system reset-configuration no-defaults=yes skip-backup=yes

/system identity set name=R3

# IP Addressing
/ip address add address=192.198.2.129/27 interface=ether1 comment="LAN Yan (SRV-Yan)"
/ip address add address=192.198.2.198/30 interface=ether2 comment="Link R2-R3"
/ip address add address=192.198.2.194/30 interface=ether3 comment="Link R1-R3"
/ip address add address=192.198.2.1/25 interface=ether4 comment="LAN Laterano"
:if ([:len [/ip address find interface=ether5]] = 0) do={ /ip address add address=192.198.2.163/27 interface=ether5 comment="Backbone" }

# DHCP Servers (Laterano & Yan)
/ip pool add name=pool-laterano ranges=192.198.2.6-192.198.2.126
/ip pool add name=pool-yan ranges=192.198.2.134-192.198.2.158
/ip dhcp-server network add address=192.198.2.0/25 gateway=192.198.2.1 dns-server=192.198.2.130
/ip dhcp-server network add address=192.198.2.128/27 gateway=192.198.2.129 dns-server=192.198.2.130
/ip dhcp-server add name=dhcp-laterano interface=ether4 address-pool=pool-laterano disabled=no
/ip dhcp-server add name=dhcp-yan interface=ether1 address-pool=pool-yan disabled=no

# Static Lease for SRV-Yan (192.198.2.130)
# Pre-filled with this Arch Linux machine's wired NIC (enp3s0) MAC: 34:5A:60:81:EF:EA
# If using GNS3 (Part A) or a USB-Ethernet adapter, replace the MAC below or update after import.
/ip dhcp-server lease add address=192.198.2.130 mac-address=34:5A:60:81:EF:EA server=dhcp-yan comment="SRV-Yan static lease"

# OSPF (RouterOS v7)
/routing ospf instance add name=ospf1 version=2 router-id=3.3.3.3
/routing ospf area add name=area0 area-id=0.0.0.0 instance=ospf1
/routing ospf interface-template add area=area0 networks=192.198.2.192/30 type=ptp
/routing ospf interface-template add area=area0 networks=192.198.2.196/30 type=ptp
/routing ospf interface-template add area=area0 networks=192.198.2.128/27 passive
/routing ospf interface-template add area=area0 networks=192.198.2.0/25 passive
/routing ospf interface-template add area=area0 networks=192.198.2.160/27 passive

# Firewall Filter (Forward Chain - exact order required)
/ip firewall filter add chain=forward connection-state=established,related action=accept comment="stateful"
/ip firewall filter add chain=forward connection-state=invalid action=drop comment="invalid"
/ip firewall filter add chain=forward dst-address=192.198.2.130 protocol=udp dst-port=53 action=accept comment="DNS udp"
/ip firewall filter add chain=forward dst-address=192.198.2.130 protocol=tcp dst-port=53 action=accept comment="DNS tcp"
/ip firewall filter add chain=forward dst-address=192.198.2.130 protocol=tcp dst-port=80 action=accept comment="HTTP"
/ip firewall filter add chain=forward dst-address=192.198.2.130 protocol=icmp action=accept comment="ICMP"
/ip firewall filter add chain=forward src-address=192.198.0.0/24 dst-address=192.198.2.130 protocol=tcp dst-port=22 action=accept comment="SSH from Rhodes only"
/ip firewall filter add chain=forward dst-address=192.198.2.130 action=drop log=yes log-prefix="SRV-DROP:" comment="everything else to SRV-Yan"
