# آزمایشگاه زیرساخت، امنیت و دروازه شبکه MikroTik

![RouterOS](https://img.shields.io/badge/RouterOS-7.24.8-blue)
![Platform](https://img.shields.io/badge/Platform-MikroTik%20CHR-orange)
![Virtualization](https://img.shields.io/badge/Lab-VMware%20Workstation-informational)
![License](https://img.shields.io/badge/License-Not%20specified-lightgrey)

این پروژه یک آزمایشگاه عملی مبتنی بر **MikroTik CHR و RouterOS 7.24.8** در محیط **VMware Workstation Pro** است که راه‌اندازی سرویس‌های Gateway، تفکیک شبکه، کنترل دسترسی، مدیریت پهنای باند و دسترسی از راه دور با WireGuard را مستند می‌کند.

**زبان:** [English](readme.md) | **فارسی**

## فهرست مطالب

۱. [معرفی پروژه](#۱-معرفی-پروژه)  
۲. [قابلیت‌های اصلی](#۲-قابلیتهای-اصلی)  
۳. [توپولوژی شبکه](#۳-توپولوژی-شبکه)  
۴. [محیط آزمایشگاه و پیش‌نیازها](#۴-محیط-آزمایشگاه-و-پیشنیازها)  
۵. [راهنمای پیاده‌سازی](#۵-راهنمای-پیادهسازی)  
۶. [اعتبارسنجی و تست](#۶-اعتبارسنجی-و-تست)  
۷. [ملاحظات امنیتی](#۷-ملاحظات-امنیتی)  
۸. [محدودیت‌های شناخته‌شده](#۸-محدودیتهای-شناختهشده)  
۹. [توسعه‌های آینده](#۹-توسعههای-آینده)  
۱۰. [ساختار مخزن](#۱۰-ساختار-مخزن)  
۱۱. [مهارت‌های نمایش‌داده‌شده](#۱۱-مهارتهای-نمایشدادهشده)  
۱۲. [نویسنده](#۱۲-نویسنده)  
۱۳. [مجوز](#۱۳-مجوز)

## ۱. معرفی پروژه

این مخزن مستندات یک زیرساخت شبکه مجازی را ارائه می‌کند که بر پایه MikroTik Cloud Hosted Router (CHR) ساخته شده است. هدف آزمایشگاه، تمرین پیکربندی و عیب‌یابی سرویس‌های رایج شبکه‌های کوچک در یک محیط ایزوله VMware است.

تمرکز پروژه بر اتصال WAN، شبکه LAN مبتنی بر Bridge، شبکه مهمان مبتنی بر VLAN، سرویس DHCP، NAT، احراز هویت Hotspot، سیاست‌های Firewall، مدیریت پهنای باند با QoS و تونل WireGuard برای مدیریت از راه دور است.

دستورات این مستند نمونه‌های CLI برای پیاده‌سازی سناریو هستند و اسکریپت کامل Import محسوب نمی‌شوند. پیش از اجرا در محیط دیگر، نام اینترفیس‌ها و طرح آدرس‌دهی را متناسب‌سازی کنید.

## ۲. قابلیت‌های اصلی

- اتصال WAN از طریق DHCP Client.
- ایجاد Bridge برای شبکه LAN و تخصیص آدرس از طریق DHCP.
- شبکه Guest روی VLAN ID 10 و آزمایش جداسازی آن از LAN.
- اشتراک اینترنت با Source NAT از نوع Masquerade.
- راه‌اندازی Hotspot و پروفایل محدودیت سرعت کاربران.
- کنترل ترافیک با Firewall و مسدودسازی دامنه Digikala با TLS Host.
- مدیریت پهنای باند با PCQ و Queue Tree.
- دسترسی مدیریتی از راه دور با WireGuard.
- مدیریت روتر از طریق Winbox و WebFig و غیرفعال بودن SSH و Telnet در نسخه تست‌شده.

## ۳. توپولوژی شبکه

![اتصال کارت‌های شبکه مجازی در VMware Workstation](screenshots/01-vmware-network-adapters.png)

*شکل ۱ — کارت‌های شبکه مجازی مورد استفاده برای اتصال WAN و شبکه داخلی آزمایشگاه.*

~~~text
                    اینترنت
                       |
                 شبکه NAT در VMware
                       |
                 ether1-Uplink
                       |
              +-------------------+
              |    MikroTik CHR   |
              |  RouterOS 7.24.8  |
              |                   |
              | bridge-LAN        |---- ether2-LAN
              | 192.168.10.1/29   |     کاربران LAN / Hotspot
              |                   |
              | vlan10-Guest      |     VLAN ID 10
              | 192.168.20.1/29   |     کاربران Guest
              |                   |
              | wg-Server         |---- کلاینت WireGuard
              | 10.10.10.1/29     |     10.10.10.2/32
              +-------------------+
~~~

### طرح آدرس‌دهی

| بخش / اینترفیس | آدرس یا روش دریافت | کاربرد |
|---|---|---|
| **ether1-Uplink** | DHCP Client | اتصال به WAN |
| **bridge-LAN** | 192.168.10.1/29 | دروازه شبکه LAN و Hotspot |
| **vlan10-Guest** | 192.168.20.1/29، VLAN 10 | دروازه شبکه مهمان |
| **wg-Server** | 10.10.10.1/29، UDP 13231 | دروازه WireGuard |
| کلاینت WireGuard | 10.10.10.2/32 | کلاینت راه دور |

برای کوچک نگه‌داشتن طرح آدرس‌دهی، در این آزمایشگاه از Subnetهای کوچک /29 استفاده شده است. ترافیک Guest روی لینک آزمایشگاه به‌صورت Tagged منتقل می‌شود؛ بنابراین سوئیچ یا شبکه مجازی متصل به آن لینک نیز باید متناسب با همین سناریو تنظیم شود.

![وضعیت DHCP Client سمت WAN](screenshots/02-wan-dhcp-client.png)

*شکل ۲ — تنظیمات و وضعیت DHCP Client روی اینترفیس WAN.*

![تست ارتباط WAN](screenshots/03-wan-ping-verification.png)

*شکل ۳ — بررسی ارتباط روتر با یک IP خارج از شبکه آزمایشگاه.*

![پورت‌های Bridge شبکه LAN](screenshots/04-lan-bridge-ports.png)

*شکل ۴ — عضویت اینترفیس LAN در Bridge.*

![آدرس‌دهی LAN و DHCP Server](screenshots/05-lan-ip-dhcp-server.png)

*شکل ۵ — آدرس Gateway و سرویس DHCP شبکه داخلی.*

## ۴. محیط آزمایشگاه و پیش‌نیازها

| مؤلفه | مقدار |
|---|---|
| پلتفرم روتر | MikroTik Cloud Hosted Router (CHR) |
| نسخه RouterOS | 7.24.8 |
| مجازی‌ساز | VMware Workstation Pro |
| شبکه مجازی WAN | VMware NAT |
| شبکه مجازی LAN | VMware LAN Segment یا شبکه ایزوله معادل |
| ابزار مدیریت | Winbox، WebFig و RouterOS Terminal |
| کلاینت VPN | برنامه WireGuard روی iOS یا پلتفرم پشتیبانی‌شده دیگر |

CHR یک روتر مجازی است و رادیوی فیزیکی Wi-Fi ندارد. آبجکت‌های Wi-Fi در تنظیمات صرفاً پروفایل و الگوی پیکربندی هستند و به معنی فعال بودن Access Point بی‌سیم نیستند.

![پروفایل‌های امنیتی و پیکربندی Wi-Fi](screenshots/06-virtual-wifi-config.png)

*شکل ۶ — پروفایل‌های امنیتی و تنظیمات Wi-Fi به‌عنوان نمونه پیکربندی؛ CHR رادیوی فیزیکی ندارد.*

## ۵. راهنمای پیاده‌سازی

دستورات این بخش، نمونه‌های اصلی سناریوی آزمایشگاه هستند و اسکریپت کامل Import نیستند. آن‌ها را با رعایت ترتیب وابستگی‌ها اجرا کنید و پیش از افزودن آبجکت‌ها، وجود تنظیمات مشابه را بررسی کنید.

### ۵.۱. اینترفیس‌های WAN و LAN

**هدف:** برقراری ارتباط بالادستی از طریق DHCP و ایجاد Bridge شبکه داخلی.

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

- ether1-Uplink از شبکه NAT در VMware آدرس WAN دریافت می‌کند.
- bridge-LAN یک رابط منطقی لایه ۲ برای شبکه داخلی فراهم می‌کند.
- آدرس 192.168.10.1/29 به‌عنوان Gateway شبکه LAN استفاده می‌شود.

![دریافت آدرس WAN از DHCP](screenshots/02-wan-dhcp-client.png)

*دریافت تنظیمات WAN از DHCP بالادستی.*

### ۵.۲. DHCP و DNS

**هدف:** تخصیص آدرس مجزا به کاربران LAN و Guest و استفاده از روتر به‌عنوان DNS Forwarder.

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

- Poolهای جداگانه، تخصیص آدرس شبکه LAN و Guest را از هم تفکیک می‌کنند.
- با allow-remote-requests=yes روتر به درخواست‌های DNS کلاینت‌ها پاسخ می‌دهد؛ دسترسی DNS باید در Firewall به اینترفیس‌های موردنیاز محدود شود.
- آدرس DNSهای بالادستی در این مثال قابل تغییر و متناسب‌سازی با محیط آزمایشگاه هستند.

![تنظیم آدرس و DHCP شبکه LAN](screenshots/05-lan-ip-dhcp-server.png)

*آدرس Gateway و تنظیمات DHCP در RouterOS.*

### ۵.۳. VLAN 10 و جداسازی شبکه Guest

**هدف:** انتقال شبکه مهمان روی VLAN ID 10 و جلوگیری از دسترسی آن به Subnet شبکه LAN.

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

- رابط VLAN دروازه لایه ۳ شبکه Guest را فراهم می‌کند.
- برای اعمال VLAN در لایه ۲، فعال بودن Bridge VLAN Filtering و تعریف عضویت پورت‌ها در VLAN ضروری است.
- قانون Forward، دسترسی مسیریابی‌شده Guest به LAN را مسدود می‌کند. قوانین موردنیاز DHCP، DNS و اینترنت باید با ترتیب صحیح در Firewall قرار بگیرند.

![تنظیمات VLAN شبکه مهمان](screenshots/16-vlan-segmentation.png)

*رابط VLAN مهمان و تنظیمات تفکیک شبکه.*

### ۵.۴. NAT و اشتراک اینترنت

**هدف:** ترجمه آدرس مبدأ ترافیک خروجی از رابط WAN.

~~~routeros
/ip firewall nat
add chain=srcnat out-interface=ether1-Uplink action=masquerade \
    comment="LAN and Guest outbound NAT"
~~~

Action از نوع masquerade برای WAN با آدرس متغیر DHCP مناسب است؛ زیرا آدرس فعلی رابط WAN را در ترجمه آدرس مبدأ در نظر می‌گیرد.

![قانون NAT از نوع Masquerade](screenshots/10-firewall-nat-masquerade.png)

*قانون Source NAT برای برقراری ارتباط خروجی.*

### ۵.۵. Hotspot

**هدف:** احراز هویت کاربران شبکه LAN و اعمال محدودیت پهنای باند برای هر کاربر.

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

نام lab-user را با یک حساب آزمایشگاهی جایگزین کنید و گذرواژه را به‌صورت تعاملی تنظیم کنید؛ اطلاعات ورود واقعی را در مخزن قرار ندهید. قالب rate-limit در Hotspot RouterOS به‌صورت نرخ Upload/Download کلاینت است.

![سرویس Hotspot](screenshots/07-hotspot-server.png)

*راه‌اندازی سرویس Hotspot روی Bridge شبکه LAN.*

![پروفایل کاربران Hotspot](screenshots/08-hotspot-user-profiles.png)

*پروفایل محدودیت پهنای باند کاربران.*

![فهرست کاربران Hotspot](screenshots/09-hotspot-users.png)

*تنظیم حساب‌های Hotspot؛ پیش از انتشار عمومی، نام کاربری و شناسه حساب‌ها را محو کنید.*

### ۵.۶. Firewall و فیلترینگ دامنه

**هدف:** محافظت از ترافیک ورودی روتر، مجازسازی WireGuard، محدودسازی مدیریت و مسدودسازی دامنه آزمایش‌شده Digikala.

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

- زنجیره Input از سرویس‌هایی محافظت می‌کند که روی خود روتر اجرا می‌شوند؛ زنجیره Forward ترافیک عبوری از روتر را کنترل می‌کند.
- تطبیق tls-host به قابل مشاهده بودن نام میزبان در TLS Handshake وابسته است و فیلتر عمومی تمام URLها یا محتوا نیست.
- سیاست نهایی آزمایشگاه مسدودسازی Digikala است؛ Instagram و YouTube نباید با این سیاست مسدود شوند.

![قواعد Firewall Filter](screenshots/12-firewall-filter-security.png)

*قواعد Firewall برای کنترل ترافیک ورودی روتر و ترافیک عبوری.*

**تصویر قدیمی Layer 7:** فایل screenshots/13-firewall-layer7-filter.png به‌عنوان مدرک سیاست نهایی فقط-Digikala استفاده نشده است؛ زیرا آزمایش قبلی فیلترینگ شبکه‌های اجتماعی با سیاست نهایی یکسان نیست.

### ۵.۷. سخت‌سازی سرویس‌های مدیریتی

**هدف:** محدود کردن سرویس‌های مدیریتی به مسیرهای مجاز.

~~~routeros
/ip service
set ftp disabled=yes
set telnet disabled=yes
set ssh disabled=yes
set winbox address=192.168.10.0/29
set www address=10.10.10.0/29
~~~

در تست آزمایشگاه، مدیریت روتر از طریق Winbox و WebFig انجام شده و دسترسی WebFig از مسیر WireGuard برقرار بوده است. پیش از اعمال محدودیت سرویس‌ها، محدوده‌های مجاز را با مسیر واقعی مدیریت تطبیق دهید و هنگام تغییرات، دسترسی کنسول را حفظ کنید.

![تنظیمات سرویس‌های IP](screenshots/14-ip-services-hardening.png)

*وضعیت سرویس‌های مدیریتی و محدودیت دسترسی.*

![تنظیمات کاربران روتر](screenshots/15-system-users-hardening.png)

*تنظیمات کاربران و دسترسی روتر؛ پیش از انتشار عمومی نام حساب‌ها و شناسه‌ها را محو کنید.*

### ۵.۸. QoS با Mangle، PCQ و Queue Tree

**هدف:** علامت‌گذاری ترافیک LAN و اعمال سقف پهنای باند کلی و به‌ازای هر میزبان.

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

مقادیر هدف در آزمایشگاه:

| صف | محدودیت |
|---|---:|
| سقف کلی دانلود LAN | 10 Mbps |
| سقف کلی آپلود LAN | 4 Mbps |
| نرخ PCQ دانلود هر میزبان | 5 Mbps |
| نرخ PCQ آپلود هر میزبان | 2 Mbps |

جهت صف‌ها و شمارنده‌ها باید با مسیر واقعی عبور بسته‌ها بررسی شوند. در زمان اعتبارسنجی QoS، اثر FastTrack بر عبور ترافیک از Queueها نیز باید در نظر گرفته شود.

![علامت‌گذاری بسته‌ها و اتصال‌ها در Mangle](screenshots/11-firewall-mangle-marks.png)

*علامت‌گذاری Packet و Connection برای استفاده در صف‌ها.*

![Queue Tree و PCQ](screenshots/17-qos-queue-tree-pcq.png)

*سقف کلی Queue Tree و انواع صف PCQ.*

### ۵.۹. دسترسی از راه دور با WireGuard

**هدف:** ایجاد تونل مسیریابی‌شده برای مدیریت امن روتر از راه دور.

~~~routeros
/interface wireguard
add name=wg-Server listen-port=13231 mtu=1420

/ip address
add address=10.10.10.1/29 interface=wg-Server

/interface wireguard peers
add interface=wg-Server public-key="<CLIENT_PUBLIC_KEY>" \
    allowed-address=10.10.10.2/32 comment="Remote mobile client"
~~~

کلید عمومی Peer در این نمونه مقدار جایگزین دارد. کلید خصوصی باید روی کلاینت تولید و نگهداری شود و نباید منتشر شود. آدرس کلاینت موبایل 10.10.10.2/32 و آدرس روتر 10.10.10.1/29 است.

![اینترفیس سرور WireGuard](screenshots/18-vpn-wireguard-server.png)

*اینترفیس WireGuard و پارامترهای تونل.*

![قانون Firewall مربوط به WireGuard](screenshots/19-vpn-wireguard-firewall.png)

*مجوز Firewall برای پورت UDP وایرگارد و مسیر مدیریت تونلی.*

![دسترسی WebFig از کلاینت WireGuard](screenshots/20-vpn-wireguard-client-webfig.jpg)

*دسترسی کلاینت موبایل به WebFig از طریق تونل WireGuard؛ آدرس Endpoint، QR Code، کلیدها و اطلاعات حساب را پیش از انتشار محو کنید.*

## ۶. اعتبارسنجی و تست

دستورات زیر برای بررسی وضعیت پیکربندی و شمارنده‌ها در روتر فعال کاربرد دارند:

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

### مراحل تست

| تست | روش بررسی | نتیجه مورد انتظار |
|---|---|---|
| WAN | /ip dhcp-client print detail | دریافت آدرس و وضعیت Bound |
| اینترنت | /ping 1.1.1.1 | دریافت پاسخ از IP عمومی |
| DHCP شبکه LAN | /ip dhcp-server lease print | دریافت آدرس از Pool شبکه LAN |
| DHCP شبکه Guest | بررسی Lease کلاینت Guest | دریافت آدرس از Pool شبکه VLAN |
| جداسازی Guest | تلاش برای دسترسی از Guest به LAN | عدم دسترسی به LAN و حفظ اینترنت مجاز |
| Hotspot | اتصال کلاینت LAN | نمایش صفحه ورود و احراز هویت |
| فیلترینگ Digikala | تست دامنه از کلاینت LAN | مسدود شدن دسترسی طبق Rule |
| سایر سرویس‌ها | تست Instagram و YouTube | مسدود نشدن توسط سیاست نهایی |
| QoS | /queue tree print stats | افزایش شمارنده‌ها و مشاهده محدودیت‌ها |
| WireGuard | /interface wireguard peers print detail | مشاهده Handshake و شمارنده ترافیک |
| مدیریت | اتصال از مسیرهای مجاز Winbox/WebFig | برقراری دسترسی از مسیر مدیریت |
| سخت‌سازی سرویس‌ها | /ip service print | غیرفعال بودن SSH، Telnet و FTP |

بر اساس نتایج تست گزارش‌شده برای این پروژه، اتصال WAN/LAN، جداسازی Guest، مسدودسازی Digikala، اتصال WireGuard و دسترسی از تونل، احراز هویت Hotspot، دسترسی مدیریتی و QoS با موفقیت آزمایش شده‌اند. خروجی دستورات باید پس از جایگزینی فایل کانفیگ نهایی از روتر فعال ثبت شود.

## ۷. ملاحظات امنیتی

- برای حساب‌های روتر و Hotspot از گذرواژه‌های یکتا استفاده کنید.
- کلید خصوصی WireGuard و فایل‌های پیکربندی کلاینت را در مخزن قرار ندهید.
- IP عمومی WAN، MAC Address، Serial Number، System ID، نام کاربری، گذرواژه و QR Code را منتشر نکنید.
- دسترسی Winbox و WebFig را به شبکه مدیریت مورد اعتماد یا تونل WireGuard محدود کنید.
- سیاست‌های زنجیره‌های Input و Forward را جداگانه و شفاف تعریف کنید.
- خروجی پاک‌سازی‌شده را با hide-sensitive تهیه کنید و پیش از Commit، محتوای فایل را بررسی کنید.
- تصاویر 09-hotspot-users.png، 15-system-users-hardening.png و 20-vpn-wireguard-client-webfig.jpg باید پیش از انتشار عمومی از نظر حریم خصوصی بازبینی شوند. در صورت نمایش نام حساب، اطلاعات Endpoint، کلید، QR Code یا شناسه دستگاه، تصویر را محو یا دوباره تهیه کنید.

## ۸. محدودیت‌های شناخته‌شده

- CHR رادیوی فیزیکی Wi-Fi ندارد؛ تصویر Wi-Fi فقط پروفایل‌های تنظیمات را نشان می‌دهد.
- فیلترینگ TLS Host بر قابل مشاهده بودن نام میزبان در TLS متکی است. VPN، دامنه جایگزین، ECH و ترافیک غیر TLS می‌توانند کارایی آن را محدود کنند.
- جداسازی VLAN به Bridge VLAN Filtering، عضویت صحیح VLAN، تنظیم Tagged/PVID پورت‌ها و سیاست Firewall وابسته است. ساخت یک VLAN Interface به‌تنهایی کافی نیست.
- نتیجه QoS به جهت Packet Mark، اینترفیس Parent صف‌ها، وضعیت FastTrack و مسیر واقعی ترافیک وابسته است.
- پروژه در محیط مجازی و با اینترفیس‌های VMware اجرا می‌شود؛ رفتار سوئیچ فیزیکی ممکن است متفاوت باشد.
- این پروژه یک آزمایشگاه آموزشی است و به‌عنوان الگوی امنیتی آماده بهره‌برداری سازمانی معرفی نمی‌شود.

## ۹. توسعه‌های آینده

- ایجاد VLAN مدیریتی مستقل و مستندسازی سیاست دسترسی آن.
- افزودن مانیتورینگ، ثبت رخداد و هشدار.
- تهیه Backup زمان‌بندی‌شده و رمزنگاری‌شده از پیکربندی.
- مستندسازی پورت‌های Tagged/Untagged سوئیچ و آزمایش VLAN با چند کلاینت.
- افزودن گزارش تکرارپذیر تست همراه با خروجی پاک‌سازی‌شده دستورات.
- بررسی سیاست Firewall مربوط به IPv6 در صورت فعال بودن IPv6 در آزمایشگاه.

## ۱۰. ساختار مخزن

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

## ۱۱. مهارت‌های نمایش‌داده‌شده

- پیکربندی و عیب‌یابی RouterOS از طریق CLI.
- راه‌اندازی Gateway شبکه WAN/LAN، DHCP، DNS و NAT.
- پیکربندی VLAN و مفاهیم جداسازی شبکه.
- طراحی قواعد Firewall و کنترل دسترسی به Management Plane.
- راه‌اندازی Hotspot و مدیریت پروفایل کاربران.
- پیکربندی PCQ، Mangle و Queue Tree.
- راه‌اندازی WireGuard و مدیریت از راه دور.
- طراحی آزمایشگاه شبکه در VMware، تست عملکرد و مستندسازی فنی.

## ۱۲. نویسنده

**مرتضی اکبری (Morteza Akbari)**  
Junior Network Technician | IT Infrastructure

گیت‌هاب: [@mortezaakbari2004](https://github.com/mortezaakbari2004)

## ۱۳. مجوز

در حال حاضر فایل LICENSE در این مخزن وجود ندارد؛ بنابراین مجوز صریحی برای استفاده مجدد از محتوای پروژه به‌صورت متن‌باز اعلام نشده است.
