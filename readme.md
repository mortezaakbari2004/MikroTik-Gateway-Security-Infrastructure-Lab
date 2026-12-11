# MikroTik Gateway Security Infrastructure Lab

![RouterOS](https://img.shields.io/badge/RouterOS-7.24.8-blue)
![Platform](https://img.shields.io/badge/Platform-MikroTik%20CHR-orange)
![Virtualization](https://img.shields.io/badge/Lab-VMware%20Workstation-informational)
![License](https://img.shields.io/badge/License-Not%20specified-lightgrey)

A practical MikroTik CHR lab demonstrating gateway services, network segmentation, firewall policy, bandwidth management, and WireGuard remote access using RouterOS 7.24.8.

**Language:** **English** | [فارسی](readme_fa.md)

## Table of Contents

1. [Overview](#1-overview)
2. [Key Features](#2-key-features)
3. [Network Topology](#3-network-topology)
4. [Lab Environment and Prerequisites](#4-lab-environment-and-prerequisites)
5. [Implementation Guide](#5-implementation-guide)
6. [Verification and Testing](#6-verification-and-testing)
7. [Security Considerations](#7-security-considerations)
8. [Known Limitations](#8-known-limitations)
9. [Future Improvements](#9-future-improvements)
10. [Repository Structure](#10-repository-structure)
11. [Skills Demonstrated](#11-skills-demonstrated)
12. [Author](#12-author)
13. [License](#13-license)

## 1. Overview

This repository documents a virtual network infrastructure built around MikroTik Cloud Hosted Router (CHR). The lab is designed to practice the configuration and verification of common small-network gateway services in an isolated VMware environment.

The work focuses on a WAN uplink, a bridged LAN, a guest VLAN, DHCP, NAT, Hotspot authentication, firewall controls, QoS, and a WireGuard tunnel for remote administration. Configuration examples are RouterOS CLI excerpts; adapt interface names and addressing before applying them to another environment.

## 2. Key Features

- WAN uplink using a DHCP client.
- LAN bridge and DHCP address assignment.
- Guest network on VLAN ID 10, with inter-network isolation tested in the lab.
- Source NAT (masquerade) for outbound connectivity.
- Hotspot service with a user bandwidth profile.
- Firewall filtering and TLS-host-based blocking of the Digikala domain.
- PCQ and Queue Tree bandwidth management.
- WireGuard remote-access tunnel.
- Router management through Winbox and WebFig, with SSH and Telnet disabled in the tested setup.

## 3. Network Topology

![Virtual network adapters in VMware Workstation](screenshots/01-vmware-network-adapters.png)

*Figure 1 — VMware virtual adapters used for the WAN and internal lab network.*

~~~text
                    Internet
                       |
                VMware NAT Network
                       |
                 ether1-Uplink
                       |
              +-------------------+
              |    MikroTik CHR   |
              |  RouterOS 7.24.8  |
              |                   |
              | bridge-LAN        |---- ether2-LAN
              | 192.168.10.1/29   |     LAN clients / Hotspot
              |                   |
              | vlan10-Guest      |     VLAN ID 10
              | 192.168.20.1/29   |     Guest clients
              |                   |
              | wg-Server         |---- WireGuard client
              | 10.10.10.1/29     |     10.10.10.2/32
              +-------------------+
~~~

### Addressing plan

| Segment / interface | Address or assignment | Role |
|---|---|---|
| **ether1-Uplink** | DHCP client | WAN uplink |
| **bridge-LAN** | 192.168.10.1/29 | LAN gateway and Hotspot |
| **vlan10-Guest** | 192.168.20.1/29, VLAN 10 | Guest gateway |
| **wg-Server** | 10.10.10.1/29, UDP 13231 | WireGuard gateway |
| WireGuard client | 10.10.10.2/32 | Remote client |

The lab uses small /29 subnets to keep the virtual addressing plan compact. Guest traffic is carried as tagged traffic on the lab link; the switch or virtual network connected to that link must be configured accordingly.

![WAN DHCP client status](screenshots/02-wan-dhcp-client.png)

*Figure 2 — DHCP client configuration/status on the WAN interface.*

![WAN connectivity verification](screenshots/03-wan-ping-verification.png)

*Figure 3 — Router-side connectivity test to an external IP address.*

![LAN bridge ports](screenshots/04-lan-bridge-ports.png)

*Figure 4 — LAN interface membership in the bridge.*

![LAN IP and DHCP configuration](screenshots/05-lan-ip-dhcp-server.png)

*Figure 5 — LAN gateway addressing and DHCP service.*

## 4. Lab Environment and Prerequisites

| Component | Lab value |
|---|---|
| Router platform | MikroTik Cloud Hosted Router (CHR) |
| RouterOS | 7.24.8 |
| Hypervisor | VMware Workstation Pro |
| WAN virtual network | VMware NAT |
| LAN virtual network | VMware LAN Segment / equivalent isolated segment |
| Management tools | Winbox, WebFig, RouterOS Terminal |
| VPN client | WireGuard client on iOS or another supported platform |

CHR is a virtual router and does not provide a physical wireless radio. The Wi-Fi objects shown in the configuration are profiles/templates, not an operating wireless access point.

![Wi-Fi security and configuration profiles](screenshots/06-virtual-wifi-config.png)

*Figure 6 — Wireless security/configuration profiles retained as examples; CHR does not provide a physical radio.*

## 5. Implementation Guide

The following commands describe the intended lab configuration. They are focused excerpts, not a complete import script. Apply them in dependency order and check existing objects before adding duplicates.

### 5.1 WAN and LAN interfaces

**Purpose:** Establish the upstream DHCP connection and create the internal LAN bridge.

~~~routeros
/interface ethernet
set [find default-name=ether1] name=ether1-Uplink
set [find default-name=ether2] name=ether2-LAN

/interface bridge
add name=bridge-LAN

/interface bridge port
add bridge=bridge-LAN interface=ether2-LAN

/ip dhcp-client
add interface=ether1-Uplink add-default-route=yes use-peer-dns=no disabled=no

/ip address
add address=192.168.10.1/29 interface=bridge-LAN
~~~

- ether1-Uplink receives WAN addressing from the upstream VMware NAT network.
- bridge-LAN provides a logical Layer 2 interface for the internal LAN.
- 192.168.10.1/29 is the LAN default gateway.

![WAN DHCP client](screenshots/02-wan-dhcp-client.png)

*WAN interface receiving its address from the upstream DHCP service.*

### 5.2 DHCP and DNS

**Purpose:** Assign addresses to LAN and Guest clients and provide router-based DNS forwarding.

~~~routeros
/ip pool
add name=pool-LAN ranges=192.168.10.2-192.168.10.6
add name=pool-Guest ranges=192.168.20.2-192.168.20.6

/ip dhcp-server
add name=dhcp-LAN interface=bridge-LAN address-pool=pool-LAN disabled=no
add name=dhcp-Guest interface=vlan10-Guest address-pool=pool-Guest disabled=no

/ip dhcp-server network
add address=192.168.10.0/29 gateway=192.168.10.1 dns-server=192.168.10.1
add address=192.168.20.0/29 gateway=192.168.20.1 dns-server=192.168.20.1

/ip dns
set allow-remote-requests=yes servers=1.1.1.1,9.9.9.9
~~~

- Separate pools keep LAN and Guest address assignment distinct.
- allow-remote-requests=yes enables the router to answer client DNS requests; firewall rules must restrict DNS access to trusted lab interfaces.
- The upstream resolver addresses above are examples and can be replaced with resolvers appropriate to the lab.

![LAN addressing and DHCP](screenshots/05-lan-ip-dhcp-server.png)

*LAN gateway and DHCP configuration in RouterOS.*

### 5.3 VLAN 10 and Guest isolation

**Purpose:** Carry the Guest network on VLAN ID 10 and prevent Guest clients from reaching the LAN subnet.

~~~routeros
/interface vlan
add name=vlan10-Guest interface=bridge-LAN vlan-id=10

/ip address
add address=192.168.20.1/29 interface=vlan10-Guest

/interface bridge
set [find name=bridge-LAN] vlan-filtering=yes

/interface bridge vlan
add bridge=bridge-LAN vlan-ids=10 tagged=bridge-LAN,ether2-LAN

/ip firewall filter
add chain=forward action=drop src-address=192.168.20.0/29 \
    dst-address=192.168.10.0/29 comment="Isolate Guest from LAN"
~~~

- The VLAN interface provides the Layer 3 gateway for Guest clients.
- Bridge VLAN filtering and tagged-port membership are required for Layer 2 VLAN enforcement on the bridge.
- The forward rule blocks routed Guest-to-LAN traffic. Keep DHCP/DNS and required Internet access rules in the correct order.

![Guest VLAN configuration](screenshots/16-vlan-segmentation.png)

*Guest VLAN interface and segmentation settings.*

### 5.4 NAT and Internet sharing

**Purpose:** Translate private source addresses when traffic exits through the WAN uplink.

~~~routeros
/ip firewall nat
add chain=srcnat out-interface=ether1-Uplink action=masquerade \
    comment="LAN and Guest outbound NAT"
~~~

The masquerade action uses the current WAN address, which is suitable for a DHCP-assigned uplink.

![NAT masquerade rule](screenshots/10-firewall-nat-masquerade.png)

*Source NAT rule used for outbound connectivity.*

### 5.5 Hotspot

**Purpose:** Require client authentication on the LAN Hotspot network and apply a per-user rate limit.

~~~routeros
/ip hotspot profile
add name=hsprof-LAN hotspot-address=192.168.10.1 \
    dns-name=login.lab.local

/ip hotspot user profile
add name=prof-Standard-User rate-limit=2M/5M

/ip hotspot
add name=hotspot-LAN interface=bridge-LAN \
    address-pool=pool-LAN profile=hsprof-LAN disabled=no

/ip hotspot user
add name=lab-user profile=prof-Standard-User
~~~

Replace lab-user with a lab-only account and set its password interactively; do not store real credentials in the repository. RouterOS Hotspot rate-limit uses the client upload/download rate format.

![Hotspot server](screenshots/07-hotspot-server.png)

*Hotspot service configured on the LAN bridge.*

![Hotspot user profile](screenshots/08-hotspot-user-profiles.png)

*Per-user Hotspot bandwidth profile.*

![Hotspot user list](screenshots/09-hotspot-users.png)

*Hotspot account configuration. Ensure usernames and other account identifiers are blurred before public release.*

### 5.6 Firewall and domain filtering

**Purpose:** Protect router input, permit required WireGuard traffic, restrict management access, and block the tested Digikala hostname.

~~~routeros
/ip firewall filter
add chain=input action=accept connection-state=established,related
add chain=input action=drop connection-state=invalid
add chain=input action=accept in-interface=ether1-Uplink \
    protocol=udp dst-port=13231 comment="WireGuard"
add chain=input action=accept in-interface=wg-Server \
    protocol=tcp dst-port=80 comment="WebFig over WireGuard"
add chain=input action=drop in-interface=ether1-Uplink \
    comment="Drop unsolicited WAN input"

/ip firewall filter
add chain=forward action=drop protocol=tcp dst-port=443 \
    tls-host=digikala.com comment="Block Digikala"
add chain=forward action=drop protocol=tcp dst-port=443 \
    tls-host=*.digikala.com comment="Block Digikala subdomains"
~~~

- Input rules protect services hosted by the router; forward rules control traffic passing through it.
- TLS-host matching depends on the hostname being visible in the TLS handshake. It is not a universal URL/content filter.
- The tested policy blocks Digikala; Instagram and YouTube are not intended to be blocked by the final policy.

![Firewall filter rules](screenshots/12-firewall-filter-security.png)

*RouterOS firewall filter rules for input and forwarded traffic.*

**Legacy Layer 7 screenshot:** screenshots/13-firewall-layer7-filter.png is not used as evidence for the final Digikala-only policy because the earlier social-media Layer 7 experiment is not the final filtering design.

### 5.7 Management service hardening

**Purpose:** Keep management services limited to the intended administration paths.

~~~routeros
/ip service
set ftp disabled=yes
set telnet disabled=yes
set ssh disabled=yes
set winbox address=192.168.10.0/29
set www address=10.10.10.0/29
~~~

The tested lab uses Winbox and WebFig for administration, with remote WebFig access through WireGuard. Confirm that the allowed address ranges match the actual management path before applying service restrictions, and retain console access during changes.

![IP service settings](screenshots/14-ip-services-hardening.png)

*Management service availability and access restrictions.*

![Router user configuration](screenshots/15-system-users-hardening.png)

*Router user and access configuration. Blur usernames and other account identifiers before public release.*

### 5.8 QoS: Mangle, PCQ and Queue Tree

**Purpose:** Mark LAN traffic and apply aggregate and per-host bandwidth limits.

~~~routeros
/ip firewall mangle
add chain=forward src-address=192.168.10.0/29 \
    action=mark-connection new-connection-mark=LAN-Conn passthrough=yes
add chain=forward connection-mark=LAN-Conn in-interface=bridge-LAN \
    action=mark-packet new-packet-mark=LAN-Upload passthrough=no
add chain=forward connection-mark=LAN-Conn out-interface=bridge-LAN \
    action=mark-packet new-packet-mark=LAN-Download passthrough=no

/queue type
add name=pcq-download-custom kind=pcq \
    pcq-classifier=dst-address pcq-rate=5M
add name=pcq-upload-custom kind=pcq \
    pcq-classifier=src-address pcq-rate=2M

/queue tree
add name=Total-LAN-Download parent=bridge-LAN \
    packet-mark=LAN-Download max-limit=10M queue=pcq-download-custom
add name=Total-LAN-Upload parent=ether1-Uplink \
    packet-mark=LAN-Upload max-limit=4M queue=pcq-upload-custom
~~~

Configured lab targets:

| Queue | Limit |
|---|---:|
| Aggregate LAN download | 10 Mbps |
| Aggregate LAN upload | 4 Mbps |
| PCQ download rate per host | 5 Mbps |
| PCQ upload rate per host | 2 Mbps |

Queue direction and counters must be checked against the actual packet flow. FastTrack can bypass queue processing and must be considered when validating QoS.

![Mangle packet and connection marks](screenshots/11-firewall-mangle-marks.png)

*Packet and connection marking used by the queue configuration.*

![Queue Tree and PCQ](screenshots/17-qos-queue-tree-pcq.png)

*Queue Tree aggregate limits and PCQ queue types.*

### 5.9 WireGuard remote access

**Purpose:** Provide a routed tunnel for remote administration.

~~~routeros
/interface wireguard
add name=wg-Server listen-port=13231 mtu=1420

/ip address
add address=10.10.10.1/29 interface=wg-Server

/interface wireguard peers
add interface=wg-Server public-key="<CLIENT_PUBLIC_KEY>" \
    allowed-address=10.10.10.2/32 comment="Remote mobile client"
~~~

The peer public key is a placeholder. Generate and manage the private key on the client; never publish it. The mobile client uses 10.10.10.2/32, while the router uses 10.10.10.1/29.

![WireGuard server interface](screenshots/18-vpn-wireguard-server.png)

*WireGuard interface and tunnel parameters.*

![WireGuard firewall rule](screenshots/19-vpn-wireguard-firewall.png)

*Firewall permission for the WireGuard UDP listener and tunnel management path.*

![WireGuard client accessing WebFig](screenshots/20-vpn-wireguard-client-webfig.jpg)

*Mobile client accessing the router WebFig through the WireGuard tunnel. Blur endpoint addresses, QR codes, keys and account details before public release.*

## 6. Verification and Testing

Use the following commands to inspect the running configuration and counters.

~~~routeros
/interface print detail
/interface bridge print detail
/interface bridge port print
/interface bridge vlan print
/interface vlan print
/ip address print
/ip dhcp-client print detail
/ip dhcp-server print
/ip dhcp-server lease print
/ip firewall filter print stats
/ip firewall nat print stats
/ip firewall mangle print stats
/queue tree print stats
/interface wireguard print
/interface wireguard peers print detail
/ip service print
~~~

### Test procedure

| Test | Verification | Expected result |
|---|---|---|
| WAN | /ip dhcp-client print detail | WAN DHCP client is bound |
| Internet | /ping 1.1.1.1 | Replies from an external IP |
| LAN DHCP | /ip dhcp-server lease print | LAN client receives a LAN-pool address |
| Guest DHCP | Check Guest client lease | Guest client receives a VLAN-pool address |
| Guest isolation | Test access from Guest to LAN | LAN access is denied; permitted Internet access remains |
| Hotspot | Connect a LAN client | Login page and authentication work |
| Digikala filtering | Test the domain from a LAN client | Domain access is blocked by the configured rule |
| Other web services | Test Instagram and YouTube | Not blocked by the final policy |
| QoS | /queue tree print stats | Queue counters increase and limits are observed |
| WireGuard | /interface wireguard peers print detail | Recent handshake and traffic counters |
| Management | Connect through Winbox/WebFig | Access works only through allowed management paths |
| Service hardening | /ip service print | SSH, Telnet and FTP disabled |

The lab test results reported for this project were successful for WAN/LAN connectivity, Guest isolation, Digikala blocking, WireGuard connectivity and tunneled access, Hotspot authentication, management access, and QoS. Capture command output from the final configuration after the configuration file is updated.

## 7. Security Considerations

- Use unique credentials for router and Hotspot accounts.
- Keep WireGuard private keys and client configuration files out of the repository.
- Do not publish public WAN addresses, MAC addresses, serial numbers, system identifiers, usernames, passwords, or QR codes.
- Restrict Winbox and WebFig to trusted management networks or the WireGuard tunnel.
- Keep input and forward firewall policies separate and explicit.
- Export sanitized configuration with hide-sensitive and inspect the resulting file before committing it.
- Screenshots 09-hotspot-users.png, 15-system-users-hardening.png, and 20-vpn-wireguard-client-webfig.jpg require a final visual privacy review. Blur or recapture them if they expose account names, endpoint details, keys, QR codes, or identifiers.

## 8. Known Limitations

- CHR does not provide a physical wireless radio; the Wi-Fi screenshot documents profiles only.
- TLS-host filtering is based on visible TLS hostname information. VPNs, alternate domains, encrypted ClientHello (ECH), and non-TLS traffic can limit its effectiveness.
- VLAN isolation depends on correct bridge VLAN filtering, VLAN membership, port tagging/PVID, and firewall policy. A VLAN interface alone is not sufficient.
- QoS results depend on packet-mark direction, queue parent interfaces, FastTrack settings, and actual traffic flow.
- The lab uses virtual interfaces and VMware networking; physical switch behavior may differ.
- This is an educational lab, not a production-ready security baseline.

## 9. Future Improvements

- Add a dedicated management VLAN and document its access policy.
- Add monitoring, logging, and alerting.
- Add scheduled encrypted configuration backups.
- Document tagged/untagged switch ports and test VLAN behavior with multiple clients.
- Add a repeatable test record with sanitized command output.
- Review IPv6 firewall policy if IPv6 is enabled in the lab.

## 10. Repository Structure

~~~text
MikroTik-Gateway-Security-Infrastructure-Lab/
├── .gitignore
├── readme.md
├── readme_fa.md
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
~~~

## 11. Skills Demonstrated

- MikroTik RouterOS CLI configuration and troubleshooting.
- WAN/LAN gateway setup, DHCP, DNS and NAT.
- VLAN interface configuration and network isolation concepts.
- Firewall filtering and management-plane access control.
- Hotspot deployment and user profile management.
- PCQ, Mangle and Queue Tree configuration.
- WireGuard VPN setup and remote administration.
- VMware-based network lab design, verification and technical documentation.

## 12. Author

**Morteza Akbari**  
Junior Network Technician | IT Infrastructure

GitHub: [@mortezaakbari2004](https://github.com/mortezaakbari2004)

## 13. License

No LICENSE file is currently included in this repository. Unless a license is added, the repository should be treated as having no explicit open-source reuse permission.
