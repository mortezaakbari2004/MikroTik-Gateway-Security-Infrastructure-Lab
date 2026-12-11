🌐 **زبان / Language:** [English](README.md) | **فارسی**

# آزمایشگاه امنیت، زیرساخت و دروازه شبکه میکروتیک (RouterOS v7)

یک آزمایشگاه جامع و عملی شبیه‌سازی روتر لبه سازمانی (Enterprise Edge Router) پیاده‌سازی‌شده بر بستر **MikroTik Cloud Hosted Router (CHR, RouterOS v7.24.8)** در محیط **VMware Workstation Pro**. این پروژه شامل مسیریابی تفکیک‌شده WAN/LAN، سرویس‌های DHCP/DNS، ترجمه آدرس (Source NAT)، ایزوله‌سازی شبکه با VLAN مبتنی بر استاندارد IEEE 802.1Q، پروفایل‌های امنیتی Wi-Fi Wave2، پورتال احراز هویت Hotspot، قوانین فایروال حالت‌مند (Stateful)، فیلترینگ محتوا در لایه ۷ (Layer 7)، مدیریت پهنای باند با PCQ و Queue Tree و دسترسی امن مدیریتی از راه دور از طریق **WireGuard** است.

---

## معماری و توپولوژی شبکه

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

### طرح آدرس‌دهی و زیرساخت IP

| اینترفیس / شبکه | نوع | ساب‌نت (Subnet) | آی‌پی روتر | بازه DHCP Pool | نقش و کاربرد |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`ether1-Uplink`** | فیزیکی (WAN) | DHCP | داینامیک | — | اتصال به اینترنت خارجی (`VMnet0` در حالت Bridged) |
| **`bridge-LAN`** | بریج (LAN) | `192.168.10.0/29` | `192.168.10.1` | `192.168.10.2 - 192.168.10.6` | شبکه داخلی ایستگاه‌های کاری و دروازه Hotspot |
| **`vlan10-Guest`** | VLAN (شناسه `10`) | `192.168.20.0/29` | `192.168.20.1` | `192.168.20.2 - 192.168.20.6` | شبکه مجزا و ایزوله‌شده مهمان |
| **`wg-Server`** | تونل WireGuard | `10.10.10.0/29` | `10.10.10.1` | استاتیک (`10.10.10.2/32`) | تونل رمزنگاری‌شده مدیریت از راه دور |
| **`ether3-Mgmt`** | فیزیکی (Mgmt) | — | لایه ۲ / رزرو | — | پورت اختصاصی مدیریت خارج از باند (Out-of-Band) |

---

## ساختار پوشه‌های مخزن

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

> **نکته امنیتی فایل پیکربندی:** فایل `configs/mikrotik-chr-final-sanitized.rsc` یک خروجی پاک‌سازی‌شده از نسخه `RouterOS 7.24.8` است که در آن شناسه‌های سیستم و کلیدهای رمزنگاری با مقادیر نمونه (`<REDACTED>`) جایگزین شده‌اند تا برای انتشار عمومی کاملاً ایمن باشد.

---

## مراحل پیاده‌سازی آزمایشگاه

### مرحله ۱: نام‌گذاری اینترفیس‌ها، ایجاد بریج و آدرس‌دهی IP

استانداردسازی نام کارت‌های شبکه، پیکربندی آداپتورهای مجازی VMware، افزودن `ether2-LAN` به بریج `bridge-LAN`، فعال‌سازی کلاینت DHCP روی پورت WAN و اختصاص ساب‌نت‌های کوچک `/29` برای کاهش ترافیک Broadcast.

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

* **تصاویر تایید عملکرد:**
  * `screenshots/01-vmware-network-adapters.png`
  * `screenshots/02-wan-dhcp-client.png`
  * `screenshots/03-wan-ping-verification.png`
  * `screenshots/04-lan-bridge-ports.png`

---

### مرحله ۲: پیکربندی سرورهای DHCP و سرویس DNS محلی

تعریف استخرهای آدرس (IP Pools) و سرورهای DHCP مستقل برای شبکه‌های `bridge-LAN` (با زمان اجاره ۱۰ دقیقه‌ای برای تست‌های آزمایشگاهی) و `vlan10-Guest` همراه با تنظیم روتر به عنوان DNS Resolver کلاینت‌ها.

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

* **تصویر تایید عملکرد:** `screenshots/05-lan-ip-dhcp-server.png`

---

### مرحله ۳: ترجمه آدرس مبدا (Source NAT / Masquerade)

پیکربندی Source NAT داینامیک بر روی اینترفیس `ether1-Uplink` جهت تامین دسترسی اینترنت برای زیرشبکه‌های داخلی.

```routeros
/ip firewall nat
add action=masquerade chain=srcnat comment="LAN to WAN Internet Sharing (Masquerade)" out-interface=ether1-Uplink
```

* **تصویر تایید عملکرد:** `screenshots/10-firewall-nat-masquerade.png`

---

### مرحله ۴: جداسازی شبکه با VLAN و پروفایل‌های امنیتی بی‌سیم

ایجاد اینترفیس VLAN مبتنی بر استاندارد IEEE 802.1Q با نام `vlan10-Guest` (شناسه VLAN `10`) روی `bridge-LAN` به همراه قالب‌های امنیتی و پیکربندی شبکه بی‌سیم WPA2/WPA3-PSK.

```routeros
/interface vlan
add comment="Guest Network VLAN 10" interface=bridge-LAN name=vlan10-Guest vlan-id=10

/interface wifi security
add authentication-types=wpa2-psk,wpa3-psk disabled=no name=sec-profile-LAN

/interface wifi configuration
add disabled=no mode=ap name=cfg-LAN-WiFi security=sec-profile-LAN \
  security.authentication-types=wpa2-psk,wpa3-psk ssid=MikroTik-Lab-WiFi
```

* **تصاویر تایید عملکرد:**
  * `screenshots/06-virtual-wifi-config.png`
  * `screenshots/16-vlan-segmentation.png`

---

### مرحله ۵: راه‌اندازی پورتال احراز هویت (Captive Portal / Hotspot)

پیاده‌سازی سرویس احراز هویت `hotspot1` روی `bridge-LAN` با دامنه `login.lab.local` و اعمال محدودیت پهنای باند `2M/5M` (آپلود/دانلود) به ازای هر کاربر از طریق پروفایل `prof-Standard-User`.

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

* **تصاویر تایید عملکرد:**
  * `screenshots/07-hotspot-server.png`
  * `screenshots/08-hotspot-user-profiles.png`
  * `screenshots/09-hotspot-users.png`

---

### مرحله ۶: قوانین فایروال حالت‌مند (زنجیره `input`)

ایمن‌سازی صفحه کنترل روتر با سیاست مسدودسازی پیش‌فرض (Default-Deny) روی اینترفیس `ether1-Uplink`؛ ضمن اجازه عبور به نشست‌های برقرارشده (`established,related`)، بسته‌های هندشیک WireGuard (`UDP/13231`) و دسترسی پنل WebFig منحصراً از طریق تونل VPN (`wg-Server`).

```routeros
/ip firewall filter
add action=accept chain=input comment="Accept Established & Related (Input)" connection-state=established,related
add action=drop chain=input comment="Drop Invalid Packets (Input)" connection-state=invalid
add action=accept chain=input comment="Allow WireGuard" dst-port=13231 in-interface=ether1-Uplink protocol=udp
add action=accept chain=input comment="Allow WebFig from WireGuard" dst-port=80 in-interface=wg-Server protocol=tcp
add action=drop chain=input comment="Drop All Unsolicited WAN Traffic" in-interface=ether1-Uplink
```

* **تصویر تایید عملکرد:** `screenshots/12-firewall-filter-security.png`

---

### مرحله ۷: فیلترینگ محتوا و اپلیکیشن در لایه ۷ (Layer 7)

پیکربندی تطبیق الگوی عبارات باقاعده (`L7-Block-Social`) جهت بازرسی ترافیک عبوری از شبکه `192.168.10.0/29` و مسدودسازی درخواست‌های مربوط به YouTube و Instagram.

```routeros
/ip firewall layer7-protocol
add name=L7-Block-Social regexp="^.+(youtube.com|instagram.com).*\$"

/ip firewall filter
add action=drop chain=forward comment="Block YouTube & Instagram via Layer 7" \
  layer7-protocol=L7-Block-Social src-address=192.168.10.0/29
```

* **تصویر تایید عملکرد:** `screenshots/13-firewall-layer7-filter.png`

---

### مرحله ۸: سخت‌سازی روتر و محدودسازی سرویس‌های مدیریتی

غیرفعال‌سازی سرویس‌های ناامن و قدیمی (`ftp` و `telnet`)، محدود کردن دسترسی مدیریتی Winbox به زیرشبکه مدیریتی `192.168.32.0/24` و سخت‌سازی دسترسی کاربران سیستم.

```routeros
/ip service
set ftp disabled=yes
set telnet disabled=yes
set winbox available-from=192.168.32.0/24
```

* **تصاویر تایید عملکرد:**
  * `screenshots/14-ip-services-hardening.png`
  * `screenshots/15-system-users-hardening.png`

---

### مرحله ۹: طبقه‌بندی ترافیک و کیفیت سرویس (Mangle, PCQ & Queue Tree)

نشانه‌گذاری اتصالات و بسته‌های جهت‌دار شبکه LAN در بخش Mangle و اعمال صف‌های عادلانه **Per Connection Queue (PCQ)** در ساختار سلسله‌مراتبی **Queue Tree** جهت تقسیم عادلانه پهنای باند بین کاربران فعال (`5M` دانلود و `2M` آپلود برای هر کلاینت در سقف کلی `10M` / `4M`).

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

* **تصاویر تایید عملکرد:**
  * `screenshots/11-firewall-mangle-marks.png`
  * `screenshots/17-qos-queue-tree-pcq.png`

---

### مرحله ۱۰: دسترسی امن از راه دور و مدیریت WebFig با WireGuard

راه‌اندازی سرور VPN پرسرعت **WireGuard** (`wg-Server`) روی RouterOS v7.24.8 جهت مدیریت رمزنگاری‌شده از راه دور توسط کلاینت iOS (`10.10.10.2/32`) بدون باز گذاشتن پورت‌های HTTP یا Winbox روی اینترفیس WAN.

#### مشخصات فنی تونل

| پارامتر | مقدار | توضیحات |
| :--- | :--- | :--- |
| **نام اینترفیس** | `wg-Server` | اینترفیس مجازی تونل WireGuard |
| **پورت شنود** | `13231/UDP` | پورت اختصاصی UDP بازشده روی `ether1-Uplink` |
| **مقدار MTU** | `1420` | تنظیم بهینه MTU تونل برای جلوگیری از تکه شدن بسته‌ها |
| **ساب‌نت VPN** | `10.10.10.0/29` | شبکه اختصاصی تونل VPN |
| **آی‌پی روتر در تونل** | `10.10.10.1/29` | آدرس دروازه داخلی روتر در بستر VPN |
| **آی‌پی کلاینت iOS** | `10.10.10.2/32` | آی‌پی استاتیک مجاز برای دستگاه موبایل (`peer1`) |

#### دستورات پیکربندی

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

#### خلاصه تست و اعتبارسنجی

* **تایید Handshake رمزنگاری:** برقراری موفق نشست بین سرور و کلاینت (`last-handshake < 30s`) و تبادل بسته‌ها (`Rx/Tx`) در بخش `/interface wireguard peers`.
* **تست دسترس‌پذیری تونل:** تایید ارتباط دوطرفه ICMP از ترمینال روتر با دستور `/ping 10.10.10.2`.
* **دسترسی امن به WebFig:** باز کردن داشبورد مدیریتی WebFig از طریق آدرس `http://10.10.10.1` در مرورگر Safari آیفون از بستر تونل WireGuard، در حالی که دسترسی مستقیم از سمت WAN مسدود باقی ماند.

* **تصاویر تایید عملکرد:**
  * `screenshots/18-vpn-wireguard-server.png`
  * `screenshots/19-vpn-wireguard-firewall.png`
  * `screenshots/20-vpn-wireguard-client-webfig.jpg`

---

## نقشه راه و توسعه‌های آتی آزمایشگاه

* افزودن قوانین زنجیره `forward` برای ایزوله‌سازی کامل ترافیک `vlan10-Guest` (`192.168.20.0/29`) از شبکه داخلی `bridge-LAN` (`192.168.10.0/29`)
* گسترش قوانین فیلترینگ لایه ۷ و صف‌های کیفیت سرویس PCQ Queue Tree برای پوشش زیرشبکه مهمان
* جایگزینی حساب کاربری پیش‌فرض `admin` با گروه‌های کاربری مبتنی بر سطح دسترسی (RBAC)
* پیکربندی همگام‌سازی زمان (NTP)، مانیتورینگ SNMPv2c و اسکریپت‌های پشتیبان‌گیری زمان‌بندی‌شده

---

## نویسنده

**مرتضی اکبری (Morteza Akbari)** — کارشناس شبکه و زیرساخت فناوری اطلاعات

گیت‌هاب: [@mortezaakbari2004](https://github.com/mortezaakbari2004)