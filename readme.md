# MikroTik Gateway, Security & Infrastructure Lab

**Language:** English | [فارسی](readme_fa.md)

A practical MikroTik Cloud Hosted Router (CHR) lab built with **RouterOS 7.24.8** in **VMware Workstation Pro**. The project documents a small WAN/LAN gateway, DHCP, a Hotspot captive portal, a guest VLAN interface, basic firewall rules, PCQ/Queue Tree experiments, Wi-Fi security profiles, and remote administration through WireGuard.

> **Accuracy note:** This repository documents a learning lab, not a production-ready or fully security-audited network. Some items are configuration experiments or templates. The limitations below are important: creating a VLAN interface alone does not provide complete Layer-2 VLAN isolation; Wi-Fi profiles do not create a physical wireless access point on CHR; and the current firewall rules do not implement complete inter-VLAN or guest isolation.

## Contents

- [Topology](#topology)
- [Addressing](#addressing)
- [Repository structure](#repository-structure)
- [Requirements](#requirements)
- [Implemented configuration](#implemented-configuration)
- [Verification](#verification)
- [Security notes and limitations](#security-notes-and-limitations)
- [Future work](#future-work)

## Topology

The VMware screenshot shows two virtual network adapters: the WAN adapter uses VMware NAT and the second adapter connects to a LAN Segment. The CHR uses the first interface as its WAN uplink and the second as its LAN bridge port. WireGuard provides a separate routed management path for the mobile peer.

```text
                 Internet
                    |
             VMware NAT network
                    |
             ether1-Uplink
                    |
          +---------+----------+
          |    MikroTik CHR    |
          |   RouterOS 7.24.8  |
          |                    |
          | bridge-LAN         |---- ether2-LAN
          | 192.168.10.1/29    |       LAN Segment
          |                    |
          | vlan10-Guest       |       VLAN ID 10
          | 192.168.20.1/29    |       (tagged traffic required)
          |                    |
          | wg-Server          |---- WireGuard mobile peer
          | 10.10.10.1/29      |       10.10.10.2/32
          +--------------------+
```

## Addressing

| Interface / network | Addressing | Purpose |
|---|---|---|
| `ether1-Uplink` | DHCP client | WAN uplink through VMware NAT |
| `bridge-LAN` | `192.168.10.1/29` | Internal LAN gateway |
| `vlan10-Guest` | `192.168.20.1/29` | VLAN interface, VLAN ID 10 |
| `wg-Server` | `10.10.10.1/29` | WireGuard tunnel gateway |
| WireGuard peer | `10.10.10.2/32` | Mobile client address |

DHCP pools currently defined:
- LAN: `192.168.10.2–192.168.10.6`
- Guest VLAN: `192.168.20.2–192.168.20.6`

## Repository structure

```text
MikroTik-Gateway-Security-Infrastructure-Lab/
├── readme.md
├── readme_fa.md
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

The configuration file is a sanitized reference export. The WireGuard peer public key is intentionally replaced with a placeholder. Replace it with the actual client public key before importing the peer entry. Never publish private keys, passwords, backup files, or unredacted exports.

## Requirements

- VMware Workstation Pro
- MikroTik CHR with RouterOS 7.24.8 (the documented lab version)
- A WAN virtual adapter connected to VMware NAT
- A second virtual adapter connected to the lab LAN Segment
- Winbox or RouterOS terminal
- A WireGuard client for remote tunnel testing

## Implemented configuration

### 1. Interfaces, bridge, and IP addressing

The configuration names the WAN and LAN interfaces, adds the LAN interface to `bridge-LAN`, and assigns gateway addresses to the LAN, VLAN interface, and WireGuard interface.

Relevant screenshot: `screenshots/01-vmware-network-adapters.png`, `04-lan-bridge-ports.png`.

### 2. DHCP and DNS

Two DHCP pools and servers are present: one for the LAN bridge and one for the VLAN interface. The exported DNS setting points to the router address. DNS forwarding and firewall permissions should be validated on the running router before relying on client name resolution.

Relevant screenshot: `screenshots/05-lan-ip-dhcp-server.png`.

### 3. WAN NAT

A source NAT masquerade rule translates outbound traffic leaving `ether1-Uplink`.

Relevant screenshot: `screenshots/10-firewall-nat-masquerade.png`.

### 4. VLAN and Wi-Fi profiles

The export creates `vlan10-Guest` with VLAN ID 10 on `bridge-LAN`. It also defines WPA2/WPA3 wireless security and Wi-Fi configuration profiles.

**Important:** The export does not include bridge VLAN filtering, a bridge VLAN membership table, or port PVID/ingress-filtering settings. Therefore, this must not be described as fully enforced VLAN segmentation. The Wi-Fi objects are configuration profiles only; CHR does not provide a physical wireless radio.

Relevant screenshots: `screenshots/06-virtual-wifi-config.png`, `screenshots/16-vlan-segmentation.png`.

### 5. Hotspot

A Hotspot server is configured on `bridge-LAN`, using the `login.lab.local` DNS name and a per-user rate-limit profile.

Relevant screenshots: `screenshots/07-hotspot-server.png`, `08-hotspot-user-profiles.png`, `09-hotspot-users.png`.

### 6. Firewall

The current export contains input rules for established/related traffic, invalid packets, the WireGuard UDP listener, WebFig over the WireGuard interface, and unsolicited WAN traffic. A Layer 7 forward rule is also present in the original lab configuration.

These rules are not a complete production firewall: LAN DHCP/DNS allowances, a final input drop policy, and explicit guest-to-LAN isolation must be reviewed and tested before deployment.

Relevant screenshots: `screenshots/12-firewall-filter-security.png`, `screenshots/19-vpn-wireguard-firewall.png`.

### 7. Layer 7 experiment

The repository includes a Layer 7 pattern intended to match social-media hostnames. It is retained as a learning experiment, not a dependable content-control feature. Modern HTTPS, encrypted DNS, and QUIC can prevent reliable hostname inspection, and Layer 7 matching can impose significant CPU and connection-tracking overhead.

Relevant screenshot: `screenshots/13-firewall-layer7-filter.png`.

### 8. Service hardening

The export disables FTP and Telnet and restricts Winbox to an address range. Verify that the allowed range matches an actually configured trusted management network before applying the configuration; otherwise, administrative access may be blocked. SSH and WebFig exposure should also be reviewed.

Relevant screenshot: `screenshots/14-ip-services-hardening.png`, `screenshots/15-system-users-hardening.png`.

### 9. QoS

The configuration contains Mangle packet/connection marks, PCQ queue types, and Queue Tree entries for LAN traffic. Treat these as lab settings until counters and real throughput tests confirm the intended upload/download direction and limits.

Relevant screenshots: `screenshots/11-firewall-mangle-marks.png`, `screenshots/17-qos-queue-tree-pcq.png`.

### 10. WireGuard remote access

The router has a WireGuard interface named `wg-Server`, UDP listen port `13231`, MTU `1420`, and a peer address of `10.10.10.2/32`. The router tunnel address is `10.10.10.1/29`.

The sanitized export does not contain a usable peer key. Replace the placeholder with the client public key. The mobile WebFig screenshot documents access through the tunnel; it does not imply that HTTP should be exposed on the WAN.

Relevant screenshots: `screenshots/18-vpn-wireguard-server.png`, `19-vpn-wireguard-firewall.png`, `20-vpn-wireguard-client-webfig.jpg`.

## Verification

Run these commands in the RouterOS terminal and review the output:

```routeros
/interface print
/interface bridge port print
/ip address print
/ip dhcp-client print
/ip dhcp-server print
/ip dhcp-server lease print
/ip firewall nat print stats
/ip firewall filter print stats
/ip firewall mangle print stats
/queue tree print stats
/interface wireguard print
/interface wireguard peers print detail
/ip service print
```

Test client connectivity separately:
1. Confirm the WAN DHCP client receives an address.
2. Ping a public IP from the router.
3. Confirm LAN and guest clients receive addresses from the expected pools.
4. Test DNS resolution from each client network.
5. Confirm the WireGuard peer handshake and tunnel reachability.
6. Test firewall behavior from both trusted and untrusted networks.

## Security notes and limitations

- Removing a file from the latest commit does **not** remove it from Git history. If a secret or identifying value was committed, rotate/revoke it where applicable and rewrite repository history before considering it purged.
- The duplicate configuration file formerly stored in `screenshots/` should not be used; the canonical configuration belongs under `configs/`.
- Screenshots containing account names, user lists, device identifiers, public IPs, or keys should be redacted or replaced before public release. In particular, review screenshots 09, 15, and 20.
- A WireGuard public key is not a private key, but this repository uses a placeholder to minimize unnecessary identifiers.
- This lab has not been independently validated on a live CHR instance after sanitization. Import into a disposable VM first and keep console access available.

## Future work

- Implement and test bridge VLAN filtering, VLAN membership, PVID, and ingress filtering with a documented tagged/untagged switch topology.
- Add explicit guest-to-LAN and guest-to-management firewall isolation.
- Correct and validate DNS forwarding and input-chain DHCP/DNS permissions.
- Separate Hotspot client addressing from the ordinary DHCP pool.
- Validate QoS packet marking and queue direction with live counters.
- Replace the Layer 7 experiment with a modern policy appropriate to the actual network requirements.
- Review SSH, WebFig TLS, user groups, backups, NTP, and monitoring.

## Author

**Morteza Akbari** — IT & Network Infrastructure Lab

GitHub: [@mortezaakbari2004](https://github.com/mortezaakbari2004)
