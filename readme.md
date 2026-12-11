🌐 **Language / زبان:** **English** | [فارسی](readme_fa.md)

# MikroTik Network Infrastructure, Security & Gateway Lab

A hands-on networking lab built with **MikroTik Cloud Hosted Router (CHR), RouterOS 7.24.8**, running in **VMware Workstation Pro**. The project focuses on routing, network services, access control, VPN-based administration, bandwidth management, and documenting practical test results.

> This README reflects the lab configuration and the test results reported for this project. Features that are not implemented on the CHR instance are not presented as active services.

## Features & Test Results

| Feature | Test result |
|---|---|
| WAN, LAN connectivity and internet access | Passed |
| Guest network and isolation from LAN | Passed |
| Digikala domain blocking | Passed |
| WireGuard connection and internet access through the tunnel | Passed |
| Hotspot authentication and client access | Passed |
| Winbox and WebFig access; SSH/Telnet disabled | Passed |
| QoS and bandwidth limits | Passed |

## Network Architecture & Addressing

| Segment | Address / Details | Purpose |
|---|---|---|
| WAN – ether1-Uplink | DHCP-assigned address | Upstream and internet connectivity |
| LAN – bridge-LAN | 192.168.10.1/29 | Internal network and Hotspot |
| Guest – vlan10-Guest | 192.168.20.1/29, VLAN ID 10 | Guest network |
| WireGuard – wg-Server | 10.10.10.1/29, UDP 13231 | Secure remote-management tunnel |
| WireGuard client | 10.10.10.2/32 | iOS client |

### Conceptual topology

~~~text
                 Internet / Upstream Network
                           |
                     ether1-Uplink
                           |
                    MikroTik CHR
                   RouterOS 7.24.8
                    /     |      \
                   /      |       \
             bridge-LAN  Guest   wg-Server
            192.168.10.1 VLAN 10 10.10.10.1
                 |     192.168.20.1   |
             LAN Clients  Guest     iOS Client
                           Clients  10.10.10.2
~~~

**Topology notes:**
- The Guest network uses VLAN ID 10 and a separate Layer 3 interface. Its isolation from the LAN was confirmed in practical testing.
- The interface named ether3-Mgmt is present in the interface configuration, but it is not an active, separately addressed out-of-band management network in this project.
- Remote administration is performed through WireGuard.
- The CHR instance has no physical wireless radio. Wi-Fi profiles in the configuration do not represent an operational wireless access point.

## Repository Structure

~~~text
MikroTik-Gateway-Security-Infrastructure-Lab/
├── readme.md
├── readme_fa.md
├── configs/
│   └── mikrotik-chr-final-sanitized.rsc
└── screenshots/
    └── implementation and test screenshots
~~~

## Implementation Overview

### 1. WAN Connectivity & LAN Setup
- WAN DHCP client on ether1-Uplink
- bridge-LAN created and LAN interface attached
- 192.168.10.0/29 assigned to the LAN

### 2. DHCP & DNS
- Separate DHCP pools and servers for LAN and Guest
- Router addresses provided to clients as their DNS resolver
- Upstream DNS resolvers configured on the router

### 3. NAT & Internet Sharing
- Source NAT using masquerade on the WAN interface
- Internet connectivity for lab networks verified

### 4. Guest Network & Isolation
- VLAN interface created with VLAN ID 10 and address 192.168.20.1/29
- Guest-to-LAN isolation passed the practical test.
- This documentation does not claim that Bridge VLAN Filtering or a complete physical trunk/access-port design is implemented.

### 5. Hotspot
- Hotspot service deployed on bridge-LAN
- User profile and bandwidth rate limit configured
- Captive portal presentation and user authentication passed testing.

### 6. Firewall & Content Filtering
- Firewall filter rules used to control traffic destined for the router
- UDP port 13231 permitted on WAN for WireGuard
- WebFig management access restricted to the WireGuard interface
- Digikala root domain and subdomains blocked using TLS Host matching rules
- Digikala blocking passed the reported test. This method relies on TLS SNI visibility and is not guaranteed to block traffic using VPNs, alternate domains, or hostname-obfuscation techniques.

### 7. Management Service Hardening
- FTP, SSH and Telnet are disabled
- Winbox and WebFig are used for router administration
- Remote management through WireGuard passed testing.

### 8. QoS & Bandwidth Management
- Mangle rules classify traffic
- PCQ and Queue Tree are used for bandwidth management
- Configured bandwidth values:
  - Total LAN download ceiling: 10 Mbps
  - Total LAN upload ceiling: 4 Mbps
  - PCQ download rate per host: 5 Mbps
  - PCQ upload rate per host: 2 Mbps
- Practical QoS and bandwidth-limit testing was reported as successful.

### 9. WireGuard VPN
- Tunnel interface: wg-Server
- Listen port: UDP 13231
- MTU: 1420
- Router tunnel address: 10.10.10.1/29
- iOS client address: 10.10.10.2/32
- WireGuard connectivity, WebFig access, and internet access through the tunnel passed testing.

## Configuration File

The sanitized RouterOS export is available at:

**configs/mikrotik-chr-final-sanitized.rsc**

Before importing it into another router, review and adapt interface names, IP addressing, WireGuard keys, user accounts, and destination-network requirements. Some settings may be examples or environment-dependent.

**Security note:** Never publish WireGuard private keys, passwords, or other confidential information in a public GitHub repository.

## Limitations & Scope

- The project runs on MikroTik CHR and does not include a physical wireless access point.
- ether3-Mgmt is not configured as an independent, active management network in this version.
- Digikala filtering relies on TLS Host matching and has the inherent limitations of that method.
- This is an educational lab, not a substitute for production network design, hardening, or security assessment.

## Possible Future Improvements

- Document firewall policy and rule ordering in greater detail
- Add monitoring and event logging
- Implement scheduled configuration backups
- Expand VLAN and Layer 2 access-control scenarios

## Author

**Morteza Akbari**  
GitHub: [@mortezaakbari2004](https://github.com/mortezaakbari2004)
