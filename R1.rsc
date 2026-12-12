# R1 Configuration (RouterOS v7)
# Apply on a freshly reset router: /system reset-configuration no-defaults=yes skip-backup=yes

/system identity set name=R1

# IP Addressing
/ip address add address=192.198.0.1/24 interface=ether1 comment="LAN RhodesIsland"
/ip address add address=192.198.2.201/30 interface=ether2 comment="Link R1-R2"
/ip address add address=192.198.2.193/30 interface=ether3 comment="Link R1-R3"
:if ([:len [/ip address find interface=ether5]] = 0) do={ /ip address add address=192.198.2.161/27 interface=ether5 comment="Backbone" }

# DHCP Server (RhodesIsland)
/ip pool add name=pool-rhodes ranges=192.198.0.6-192.198.0.254
/ip dhcp-server network add address=192.198.0.0/24 gateway=192.198.0.1 dns-server=192.198.2.130
/ip dhcp-server add name=dhcp-rhodes interface=ether1 address-pool=pool-rhodes disabled=no

# OSPF (RouterOS v7)
/routing ospf instance add name=ospf1 version=2 router-id=1.1.1.1
/routing ospf area add name=area0 area-id=0.0.0.0 instance=ospf1
/routing ospf interface-template add area=area0 networks=192.198.2.200/30 type=ptp
/routing ospf interface-template add area=area0 networks=192.198.2.192/30 type=ptp
/routing ospf interface-template add area=area0 networks=192.198.0.0/24 passive
/routing ospf interface-template add area=area0 networks=192.198.2.160/27 passive

# WAN Uplink & NAT (ether4 -> NAT1 / WAN ITS)
/ip dhcp-client add interface=ether4 disabled=no use-peer-dns=no add-default-route=yes comment="uplink to NAT"
/ip firewall nat add chain=srcnat out-interface=ether4 action=masquerade comment="NAT internet via ether4"
/routing ospf instance set [find name=ospf1] originate-default=if-installed

# Firewall Filter (Forward Chain)
/ip firewall filter add chain=forward connection-state=established,related action=accept comment="stateful"
/ip firewall filter add chain=forward connection-state=invalid action=drop comment="invalid"
