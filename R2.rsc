# R2 Configuration (RouterOS v7)
# Apply on a freshly reset router: /system reset-configuration no-defaults=yes skip-backup=yes

/system identity set name=R2

# IP Addressing
/ip address add address=192.198.2.202/30 interface=ether2 comment="Link R1-R2"
/ip address add address=192.198.2.197/30 interface=ether3 comment="Link R2-R3"
/ip address add address=192.198.1.1/24 interface=ether4 comment="LAN Ursus"
:if ([:len [/ip address find interface=ether5]] = 0) do={ /ip address add address=192.198.2.162/27 interface=ether5 comment="Backbone" }

# DHCP Server (Ursus)
/ip pool add name=pool-ursus ranges=192.198.1.6-192.198.1.254
/ip dhcp-server network add address=192.198.1.0/24 gateway=192.198.1.1 dns-server=192.198.2.130
/ip dhcp-server add name=dhcp-ursus interface=ether4 address-pool=pool-ursus disabled=no

# OSPF (RouterOS v7)
/routing ospf instance add name=ospf1 version=2 router-id=2.2.2.2
/routing ospf area add name=area0 area-id=0.0.0.0 instance=ospf1
/routing ospf interface-template add area=area0 networks=192.198.2.200/30 type=ptp
/routing ospf interface-template add area=area0 networks=192.198.2.196/30 type=ptp
/routing ospf interface-template add area=area0 networks=192.198.1.0/24 passive
/routing ospf interface-template add area=area0 networks=192.198.2.160/27 passive

# Firewall Filter (Forward Chain - exact order required)
/ip firewall filter add chain=forward connection-state=established,related action=accept comment="stateful"
/ip firewall filter add chain=forward connection-state=invalid action=drop comment="invalid"
/ip firewall filter add chain=forward src-address=192.198.1.0/24 dst-address=192.198.2.130 action=accept comment="Ursus to SRV-Yan, services filtered on R3"
/ip firewall filter add chain=forward src-address=192.198.0.0/24 dst-address=192.198.1.0/24 action=accept comment="Rhodes to Ursus"
/ip firewall filter add chain=forward src-address=192.198.2.0/25 dst-address=192.198.1.0/24 action=accept comment="Laterano to Ursus"
/ip firewall filter add chain=forward src-address=192.198.1.0/24 action=drop log=yes log-prefix="URSUS-DROP:" comment="Ursus to everything else"
