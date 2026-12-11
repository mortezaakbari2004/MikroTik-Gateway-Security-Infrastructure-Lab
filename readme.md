🌐 **Language / زبان:** **English** | [فارسی](readme_fa.md)

# MikroTik Gateway, Security & Infrastructure Lab

A hands-on enterprise edge router lab built on **MikroTik Cloud Hosted Router (CHR, RouterOS v7.24.8)** inside **VMware Workstation Pro**. The lab implements segmented WAN/LAN routing, DHCP/DNS services, Source NAT, IEEE 802.1Q VLAN isolation, Wi-Fi Wave2 security profiles, a captive-portal Hotspot, stateful firewall rules, Layer 7 content filtering, PCQ Queue Tree bandwidth management, and encrypted remote administration over **WireGuard**.

---

## Architecture & Network Topology

```text
                        [ External Internet / Host Wi-Fi ]
                                        │
                                (VMnet0 - Bridged)
                                        │
                              ┌─────────┴─────────┐
                              │  ether1-Uplink    │
                              │  (DHCP Client)    │
                              └─────────┬─────────┘
                                        │
  ┌─────────────────────────────────────┼─────────────────────────────────────┐
  │                       MikroTik CHR (RouterOS v7.24.8)                     │
  │                                     │                                     │
  │  ┌──────────────────────┐   ┌───────┴────────┐   ┌─────────────────────┐  │
  │  │      wg-Server       │   │   bridge-LAN   │   │    ether3-Mgmt      │  │
  │  │   10.10.10.1/29      │   │ 192.168.10.1/29│   │ (Out-of-Band Mgmt)  │  │
  │  │   UDP Port: 13231    │   │ + Hotspot      │   └─────────────────────┘  │
  │  └──────────┬───────────┘   └───────┬────────┘                            │
  │             │                       │                                     │
  │             │               ┌───────┴────────┐                            │
  │             │               │  vlan10-Guest  │                            │
  │             │               │ 192.168.20.1/29│                            │
  │             │               └───────┬────────┘                            │
  └─────────────┼───────────────────────┼─────────────────────────────────────┘
                │                       │
        (Encrypted Tunnel)       (LAN Segment)
                │                       │
      ┌─────────┴─────────┐   ┌─────────┴─────────┐
      │   iOS Client      │   │  Windows Client   │
      │   10.10.10.2/32   │   │  192.168.10.x/29  │
      │   (WebFig Access) │   │  (Internal LAN)   │
      └───────────────────┘   └───────────────────┘
```

### Infrastructure & Addressing Plan

| Interface / Network | Type | Subnet | Router IP | DHCP Pool | Role & Purpose |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`ether1-Uplink`** | Physical (WAN) | DHCP | Dynamic | — | External internet uplink (`VMnet0` Bridged) |
| **`bridge-LAN`** | Bridge (LAN) | `192.168.10.0/29` | `192.168.10.1` | `192.168.10.2 - 192.168.10.6` | Internal workstation LAN & Hotspot gateway |
| **`vlan10-Guest`** | VLAN (ID `10`) | `192.168.20.0/29` | `192.168.20.1` | `192.168.20.2 - 192.168.20.6` | Segmented guest network |
| **`wg-Server`** | WireGuard VPN | `10.10.10.0/29` | `10.10.10.1` | Static (`10.10.10.2/32`) | Encrypted remote management tunnel |
| **`ether3-Mgmt`** | Physical (Mgmt) | — | L2 / Reserved | — | Out-of-band management interface |

---

## Repository Structure

```text
MikroTik-Gateway-Security-Infrastructure-Lab/
├── README.md
├── README.fa.md
├── .gitignore
├── configs/
│   └── mikrotik-chr-final-sanitized.rsc
└── screenshots/
    ├── 01-vmware-network-adapters.png
    ├── 02-wan-dhcp-client.png
    ├── 03-wan-ping-verification.png
    ├── 04-lan-bridge-ports.png
    ├── 05-lan-ip-dhcp-server.png
    ├── 06-virtual-wifi-config.png
    ├── 07-hotspot-server.png
    ├── 08-hotspot-user-profiles.png
    ├── 09-hotspot-users.png
    ├── 10-firewall-nat-masquerade.png
    ├── 11-firewall-mangle-marks.png
    ├── 12-firewall-filter-security.png
    ├── 13-firewall-layer7-filter.png
    ├── 14-ip-services-hardening.png
    ├── 15-system-users-hardening.png
    ├── 16-vlan-segmentation.png
    ├── 17-qos-queue-tree-pcq.png
    ├── 18-vpn-wireguard-server.png
    ├── 19-vpn-wireguard-firewall.png
    └── 20-vpn-wireguard-client-webfig.jpg
```

> **Configuration Note:** `configs/mikrotik-chr-final-sanitized.rsc` is a sanitized export generated from RouterOS `7.24.8` where system identifiers and cryptographic keys have been replaced with placeholders (`<REDACTED>`) for safe public reference.

---

## Implementation Stages

### Stage 1: Interface Naming, Bridge & IP Addressing

Standardized physical interface names, mapped VMware virtual adapters, bridged `ether2-LAN` into `bridge-LAN`, configured the WAN DHCP client, and assigned compact `/29` subnets to minimize broadcast overhead.

```routeros
/interface bridge
add name=bridge-LAN

/interface ethernet
set [ find default-name=ether1 ] comment="Uplink to Host/Internet" disable-running-check=no name=ether1-Uplink
set [ find default-name=ether2 ] disable-running-check=no name=ether2-LAN
set [ find default-name=ether3 ] disable-running-check=no name=ether3-Mgmt

/interface bridge port
add bridge=bridge-LAN interface=ether2-LAN

/ip dhcp-client
add interface=ether1-Uplink name=ether1-Uplink

/ip address
add address=192.168.10.1/29 interface=bridge-LAN network=192.168.10.0
add address=192.168.20.1/29 comment=VLAN interface=vlan10-Guest network=192.168.20.0
add address=10.10.10.1/29 comment="WireGuard VPN Subnet (/29)" interface=wg-Server network=10.10.10.0
```

* **Verification Screenshots:**
  * `screenshots/01-vmware-network-adapters.png`
  * `screenshots/02-wan-dhcp-client.png`
  * `screenshots/03-wan-ping-verification.png`
  * `screenshots/04-lan-bridge-ports.png`

---

### Stage 2: DHCP Servers & Local DNS

Configured independent DHCP pools and servers for both `bridge-LAN` (with a 10-minute lease time for dynamic lab testing) and `vlan10-Guest`, pointing clients to the router as their DNS resolver.

```routeros
/ip pool
add name=dhcp_pool0 ranges=192.168.10.2-192.168.10.6
add name=dhcp_pool1 ranges=192.168.20.2-192.168.20.6

/ip dhcp-server
add address-pool=dhcp_pool0 interface=bridge-LAN lease-time=10m name=dhcp1
add address-pool=dhcp_pool1 interface=vlan10-Guest name=dhcp2

/ip dhcp-server network
add address=192.168.10.0/29 dns-server=192.168.10.1 gateway=192.168.10.1
add address=192.168.20.0/29 dns-server=192.168.20.1 gateway=192.168.20.1

/ip dns
set servers=192.168.10.1
```

* **Verification Screenshot:** `screenshots/05-lan-ip-dhcp-server.png`

---

### Stage 3: Source NAT (WAN Masquerade)

Configured dynamic Source NAT on `ether1-Uplink` to provide outbound internet connectivity for internal subnets.

```routeros
/ip firewall nat
add action=masquerade chain=srcnat comment="LAN to WAN Internet Sharing (Masquerade)" out-interface=ether1-Uplink
```

* **Verification Screenshot:** `screenshots/10-firewall-nat-masquerade.png`

---

### Stage 4: VLAN Segmentation & Wireless Security Profiles

Created an IEEE 802.1Q VLAN interface (`vlan10-Guest`, VLAN ID `10`) on `bridge-LAN` alongside WPA2/WPA3-PSK wireless security and AP configuration templates.

```routeros
/interface vlan
add comment="Guest Network VLAN 10" interface=bridge-LAN name=vlan10-Guest vlan-id=10

/interface wifi security
add authentication-types=wpa2-psk,wpa3-psk disabled=no name=sec-profile-LAN

/interface wifi configuration
add disabled=no mode=ap name=cfg-LAN-WiFi security=sec-profile-LAN \
  security.authentication-types=wpa2-psk,wpa3-psk ssid=MikroTik-Lab-WiFi
```

* **Verification Screenshots:**
  * `screenshots/06-virtual-wifi-config.png`
  * `screenshots/16-vlan-segmentation.png`

---

### Stage 5: Captive Portal / Hotspot Deployment

Deployed a captive portal authentication service (`hotspot1`) on `bridge-LAN` using `login.lab.local` and enforced a `2M/5M` (upload/download) per-user bandwidth limit via `prof-Standard-User`.

```routeros
/ip hotspot profile
add dns-name=login.lab.local hotspot-address=192.168.10.1 name=hsprof1

/ip hotspot user profile
add address-pool=dhcp_pool0 name=prof-Standard-User rate-limit=2M/5M

/ip hotspot
add address-pool=dhcp_pool0 disabled=no interface=bridge-LAN name=hotspot1 profile=hsprof1

/ip hotspot user
add name=admin
add name=<HOTSPOT_USER> profile=prof-Standard-User server=hotspot1
```

* **Verification Screenshots:**
  * `screenshots/07-hotspot-server.png`
  * `screenshots/08-hotspot-user-profiles.png`
  * `screenshots/09-hotspot-users.png`

---

### Stage 6: Stateful Firewall Filter Rules (`input` Chain)

Hardened the router control plane using a default-deny policy on `ether1-Uplink` while permitting established/related sessions, WireGuard handshakes (`UDP/13231`), and WebFig management exclusively over the VPN interface (`wg-Server`).

```routeros
/ip firewall filter
add action=accept chain=input comment="Accept Established & Related (Input)" connection-state=established,related
add action=drop chain=input comment="Drop Invalid Packets (Input)" connection-state=invalid
add action=accept chain=input comment="Allow WireGuard" dst-port=13231 in-interface=ether1-Uplink protocol=udp
add action=accept chain=input comment="Allow WebFig from WireGuard" dst-port=80 in-interface=wg-Server protocol=tcp
add action=drop chain=input comment="Drop All Unsolicited WAN Traffic" in-interface=ether1-Uplink
```

* **Verification Screenshot:** `screenshots/12-firewall-filter-security.png`

---

### Stage 7: Layer 7 Application & Content Filtering

Configured regular expression pattern matching (`L7-Block-Social`) to inspect forwarded traffic from `192.168.10.0/29` and drop requests targeting YouTube and Instagram.

```routeros
/ip firewall layer7-protocol
add name=L7-Block-Social regexp="^.+(youtube.com|instagram.com).*\$"

/ip firewall filter
add action=drop chain=forward comment="Block YouTube & Instagram via Layer 7" \
  layer7-protocol=L7-Block-Social src-address=192.168.10.0/29
```

* **Verification Screenshot:** `screenshots/13-firewall-layer7-filter.png`

---

### Stage 8: Router Hardening & Management Service Restriction

Disabled unencrypted legacy services (`ftp`, `telnet`), restricted Winbox administrative access to the `192.168.32.0/24` management subnet, and hardened system user access.

```routeros
/ip service
set ftp disabled=yes
set telnet disabled=yes
set winbox available-from=192.168.32.0/24
```

* **Verification Screenshots:**
  * `screenshots/14-ip-services-hardening.png`
  * `screenshots/15-system-users-hardening.png`

---

### Stage 9: Traffic Classification & QoS (Mangle, PCQ & Queue Tree)

Classified LAN connections and directional packets in the Mangle facility, then applied **Per Connection Queue (PCQ)** classifiers inside a hierarchical **Queue Tree** to enforce fair per-client bandwidth distribution (`5M` down / `2M` up per host within `10M` / `4M` total ceilings).

```routeros
/ip firewall mangle
add action=mark-connection chain=prerouting comment="Mark LAN Connections" \
  in-interface=bridge-LAN new-connection-mark=LAN-Conn-Mark src-address=192.168.10.0/29
add action=mark-packet chain=postrouting comment="Mark LAN Download Packets" \
  connection-mark=LAN-Conn-Mark new-packet-mark=LAN-Download-Pkt out-interface=bridge-LAN passthrough=no
add action=mark-packet chain=prerouting comment="Mark LAN Upload Packets" \
  connection-mark=LAN-Conn-Mark in-interface=bridge-LAN new-packet-mark=LAN-Upload-Pkt passthrough=no

/queue type
add kind=pcq name=pcq-download-custom pcq-classifier=dst-address pcq-rate=5M
add kind=pcq name=pcq-upload-custom pcq-classifier=src-address pcq-rate=2M

/queue tree
add max-limit=10M name=Total-LAN-Download packet-mark=LAN-Download-Pkt parent=bridge-LAN queue=pcq-download-custom
add max-limit=4M name=Total-LAN-Upload packet-mark=LAN-Upload-Pkt parent=ether1-Uplink queue=pcq-upload-custom
```

* **Verification Screenshots:**
  * `screenshots/11-firewall-mangle-marks.png`
  * `screenshots/17-qos-queue-tree-pcq.png`

---

### Stage 10: Remote Access VPN & Secure WebFig Management (WireGuard)

Deployed a **WireGuard** VPN server (`wg-Server`) on RouterOS v7.24.8 to provide encrypted remote management from an iOS client (`10.10.10.2/32`) without exposing HTTP or Winbox directly to the WAN interface.

#### Tunnel Specifications

| Parameter | Value | Description |
| :--- | :--- | :--- |
| **Interface Name** | `wg-Server` | Virtual WireGuard tunnel interface |
| **Listen Port** | `13231/UDP` | Custom UDP port exposed on `ether1-Uplink` |
| **MTU** | `1420` | Optimized tunnel MTU to prevent packet fragmentation |
| **VPN Subnet** | `10.10.10.0/29` | Dedicated point-to-multipoint VPN network |
| **Router Tunnel IP** | `10.10.10.1/29` | Internal gateway address inside the VPN tunnel |
| **iOS Peer IP** | `10.10.10.2/32` | Allowed static IP for the mobile peer (`peer1`) |

#### Configuration

```routeros
/interface wireguard
add listen-port=13231 mtu=1420 name=wg-Server

/interface wireguard peers
add allowed-address=10.10.10.2/32 comment=iPhone interface=wg-Server name=peer1 \
  public-key="<CLIENT_PUBLIC_KEY>"

/ip address
add address=10.10.10.1/29 comment="WireGuard VPN Subnet (/29)" interface=wg-Server network=10.10.10.0

/ip service
enable www
```

#### Verification Summary

* **Cryptographic Handshake:** Confirmed active WireGuard peer session (`last-handshake < 30s`) and bidirectional `Rx/Tx` traffic counters in `/interface wireguard peers`.
* **Tunnel Reachability:** Verified end-to-end ICMP connectivity from the router terminal (`/ping 10.10.10.2`).
* **Encrypted WebFig Access:** Accessed the RouterOS WebFig dashboard via `http://10.10.10.1` in Safari on iOS through the WireGuard tunnel while external WAN access remained blocked.

* **Verification Screenshots:**
  * `screenshots/18-vpn-wireguard-server.png`
  * `screenshots/19-vpn-wireguard-firewall.png`
  * `screenshots/20-vpn-wireguard-client-webfig.jpg`

---

## Future Roadmap & Lab Extensions

* Add `forward` chain rules to explicitly isolate `vlan10-Guest` (`192.168.20.0/29`) from `bridge-LAN` (`192.168.10.0/29`)
* Extend Layer 7 filtering and PCQ Queue Tree policies to cover the guest VLAN subnet
* Replace the default `admin` account with custom RBAC user groups (`full` vs. `read-only` operator)
* Configure NTP time synchronization, SNMPv2c monitoring, and scheduled configuration backup scripts

---

## Author

**Morteza Akbari** — Network & IT Infrastructure Technician

GitHub: [@mortezaakbari2004](https://github.com/mortezaakbari2004)