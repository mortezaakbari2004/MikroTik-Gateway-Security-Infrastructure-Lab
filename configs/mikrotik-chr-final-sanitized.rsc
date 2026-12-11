# Sanitized RouterOS 7.24.8 CHR export
# Snapshot based on the configuration shared on 2026-12-11 20:00:57.
# System ID omitted. No private WireGuard key or Hotspot password is included.
# Review interface/VLAN topology and credentials before importing into another router.

/interface bridge
add name=bridge-LAN vlan-filtering=yes
/interface ethernet
set [ find default-name=ether1 ] comment="Uplink to Host/Internet" \
    disable-running-check=no name=ether1-Uplink
set [ find default-name=ether2 ] disable-running-check=no name=ether2-LAN
set [ find default-name=ether3 ] disable-running-check=no name=ether3-Mgmt
/interface wireguard
add listen-port=13231 mtu=1420 name=wg-Server
/interface vlan
add comment="Guest Network VLAN 10" interface=bridge-LAN name=vlan10-Guest \
    vlan-id=10
/interface wifi security
add authentication-types=wpa2-psk,wpa3-psk disabled=no name=sec-profile-LAN
/interface wifi configuration
add disabled=no mode=ap name=cfg-LAN-WiFi security=sec-profile-LAN \
    security.authentication-types=wpa2-psk,wpa3-psk ssid=MikroTik-Lab-WiFi
/ip hotspot profile
add dns-name=login.lab.local hotspot-address=192.168.10.1 name=hsprof1
/ip pool
add name=dhcp_pool0 ranges=192.168.10.2-192.168.10.6
add name=dhcp_pool1 ranges=192.168.20.2-192.168.20.6
/ip hotspot user profile
add address-pool=dhcp_pool0 name=prof-Standard-User rate-limit=2M/5M
/queue type
add kind=pcq name=pcq-download-custom pcq-classifier=dst-address pcq-rate=5M
add kind=pcq name=pcq-upload-custom pcq-classifier=src-address pcq-rate=2M
/queue tree
add max-limit=10M name=Total-LAN-Download packet-mark=LAN-Download-Pkt \
    parent=bridge-LAN queue=pcq-download-custom
add max-limit=4M name=Total-LAN-Upload packet-mark=LAN-Upload-Pkt parent=\
    ether1-Uplink queue=pcq-upload-custom
/interface bridge port
add bridge=bridge-LAN interface=ether2-LAN
/interface bridge vlan
add bridge=bridge-LAN tagged=bridge-LAN,ether2-LAN vlan-ids=10
/interface wireguard peers
add allowed-address=10.10.10.2/32 comment=iPhone interface=wg-Server name=\
    peer1 public-key="tKJxo0bcXEziYST+yu+RtIxbrhXankXZLtFOyqFVojg="
/ip address
add address=192.168.10.1/29 interface=bridge-LAN network=192.168.10.0
add address=192.168.20.1/29 comment=VLAN interface=vlan10-Guest network=\
    192.168.20.0
add address=10.10.10.1/29 comment="WireGuard VPN Subnet (/29)" interface=\
    wg-Server network=10.10.10.0
/ip dhcp-client
add interface=ether1-Uplink name=ether1-Uplink
/ip dhcp-server
add address-pool=dhcp_pool0 interface=bridge-LAN lease-time=10m name=dhcp1
add address-pool=dhcp_pool1 interface=vlan10-Guest name=dhcp2
/ip dhcp-server network
add address=192.168.10.0/29 dns-server=192.168.10.1 gateway=192.168.10.1
add address=192.168.20.0/29 dns-server=192.168.20.1 gateway=192.168.20.1
/ip dns
set allow-remote-requests=yes servers=1.1.1.1,9.9.9.9
/ip firewall filter
add action=passthrough chain=unused-hs-chain comment=\
    "place hotspot rules here" disabled=yes
add action=accept chain=input comment="Accept Established & Related (Input)" \
    connection-state=established,related
add action=drop chain=input comment="Drop Invalid Packets (Input)" \
    connection-state=invalid
add action=accept chain=input comment="Allow WireGuard" dst-port=13231 \
    in-interface=ether1-Uplink protocol=udp
add action=accept chain=input comment="Allow WebFig from WireGuard" dst-port=\
    80 in-interface=wg-Server protocol=tcp
add action=drop chain=input comment="Drop All Unsolicited WAN Traffic" \
    in-interface=ether1-Uplink
add action=drop chain=forward comment="Block Digikala" protocol=tcp \
    src-address=192.168.10.0/29 tls-host=digikala.com
add action=drop chain=forward comment="Block Digikala Subdomains" protocol=\
    tcp src-address=192.168.10.0/29 tls-host=*.digikala.com
add action=accept chain=input comment="Allow WebFig from LAN" dst-port=80 \
    protocol=tcp src-address=192.168.10.0/29
add action=drop chain=forward comment="Block Guest to LAN" dst-address=\
    192.168.10.0/29 src-address=192.168.20.0/29
add action=drop chain=forward comment="Block LAN to Guest" dst-address=\
    192.168.20.0/29 src-address=192.168.10.0/29
add action=drop chain=forward comment="Block Digikala Guest" protocol=tcp \
    src-address=192.168.20.0/29 tls-host=digikala.com
add action=drop chain=forward comment="Block Digikala Subdomains Guest" \
    protocol=tcp src-address=192.168.20.0/29 tls-host=*.digikala.com
/ip firewall mangle
add action=mark-connection chain=prerouting comment="Mark LAN Connections" \
    in-interface=bridge-LAN new-connection-mark=LAN-Conn-Mark src-address=\
    192.168.10.0/29
add action=mark-packet chain=postrouting comment="Mark LAN Download Packets" \
    connection-mark=LAN-Conn-Mark new-packet-mark=LAN-Download-Pkt \
    out-interface=bridge-LAN passthrough=no
add action=mark-packet chain=prerouting comment="Mark LAN Upload Packets" \
    connection-mark=LAN-Conn-Mark in-interface=bridge-LAN new-packet-mark=\
    LAN-Upload-Pkt passthrough=no
/ip firewall nat
add action=passthrough chain=unused-hs-chain comment=\
    "place hotspot rules here" disabled=yes
add action=masquerade chain=srcnat comment=\
    "LAN to WAN Internet Sharing (Masquerade)" out-interface=ether1-Uplink
/ip hotspot
add address-pool=dhcp_pool0 disabled=no interface=bridge-LAN name=hotspot1 \
    profile=hsprof1
/ip hotspot user
add disabled=yes name=admin
add name=morteza profile=prof-Standard-User server=hotspot1
/ip service
set ftp disabled=yes
set ssh disabled=yes
set telnet disabled=yes
set www available-from=192.168.10.0/29,10.10.10.0/29
set winbox available-from=192.168.10.0/29
set api disabled=yes
set api-ssl disabled=yes
