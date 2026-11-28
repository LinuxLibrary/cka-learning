# Prerequisite DNS

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Networking/Prerequisite-DNS/page.md

> Introductory Linux DNS guide covering local hosts file, resolver configuration, lookup order, DNS hierarchy and record types, and testing with ping nslookup and dig

This lesson introduces DNS basics on Linux for absolute beginners. You’ll learn how name resolution works locally (with `/etc/hosts`), how to point systems at a central DNS server (`/etc/resolv.conf`), how lookup order is decided (`/etc/nsswitch.conf`), and how to test DNS using tools like `ping`, `nslookup`, and `dig`. The examples use two hosts on the same network:

* Host A: 192.168.1.10
* Host B: 192.168.1.11 (runs database services)

The goal: be able to reach the database by a memorable name (for example, `db`) instead of remembering an IP address.

## Local name resolution with /etc/hosts

On small networks you can map names to IPs in `/etc/hosts`. By default, Linux resolves names from the local hosts file first (depending on `nsswitch.conf`—see below).

Example: host A can ping host B by IP but cannot ping it by name until you map the name:

```bash theme={null}
$ ping 192.168.1.11
PING 192.168.1.11 (192.168.1.11) 56(84) bytes of data.
64 bytes from 192.168.1.11: icmp_seq=1 ttl=117 time=4 ms
64 bytes from 192.168.1.11: icmp_seq=2 ttl=117 time=4 ms

$ ping db
ping: unknown host db
```

Add a mapping on host A:

```bash theme={null}
$ sudo tee -a /etc/hosts <<'EOF'
192.168.1.11    db
EOF
```

Now the short name resolves locally:

```bash theme={null}
$ ping db
PING db (192.168.1.11) 56(84) bytes of data.
64 bytes from db (192.168.1.11): icmp_seq=1 ttl=64 time=0.052 ms
64 bytes from db (192.168.1.11): icmp_seq=2 ttl=64 time=0.079 ms
```

Important: `/etc/hosts` is local-only and is considered authoritative by the resolver on that machine. Host A will use the mapping you added even if the remote system’s own hostname (output of `hostname`) is different.

You can map any domain locally. For example, map `www.google.com` to the same IP for testing:

```bash theme={null}
$ sudo tee -a /etc/hosts <<'EOF'
192.168.1.11  db
192.168.1.11  www.google.com
EOF

$ hostname
host-2

$ ping db
PING db (192.168.1.11) 56(84) bytes of data.
64 bytes from db (192.168.1.11): icmp_seq=1 ttl=64 time=0.052 ms

$ ping www.google.com
PING www.google.com (192.168.1.11) 56(84) bytes of data.
64 bytes from www.google.com (192.168.1.11): icmp_seq=1 ttl=64 time=0.052 ms
```

You can maintain multiple entries in `/etc/hosts` for web, db, NFS, etc.:

```bash theme={null}
$ sudo tee -a /etc/hosts <<'EOF'
192.168.1.10    web
192.168.1.11    db
192.168.1.12    nfs
EOF

$ ping db
$ ssh db
$ curl http://www.google.com

$ hostname
host-2
```

Translating hostnames to IPs this way is called name resolution. For a few machines this is fine, but it doesn’t scale: any IP change must be applied to every hosts file.

## Centralized DNS with a nameserver

To manage names centrally, run a DNS server and point clients at it. Suppose your DNS server is at 192.168.1.100; configure each host to use it by writing `/etc/resolv.conf`:

```bash theme={null}
$ sudo tee /etc/resolv.conf <<'EOF'
nameserver 192.168.1.100
EOF
```

With this configuration:

* If a name is not found in `/etc/hosts`, the system queries the configured DNS server(s).
* If a service IP changes, update the DNS server and clients will resolve the new IP without editing `/etc/hosts`.

Editing `/etc/resolv.conf` directly may be temporary: many systems use DHCP, NetworkManager, or systemd-resolved which can overwrite that file. To make persistent changes, configure your network manager or DHCP client, or update the system resolver configuration according to your distribution. See the `resolv.conf` man page for details: [https://man7.org/linux/man-pages/man5/resolv.conf.5.html](https://man7.org/linux/man-pages/man5/resolv.conf.5.html)

You can still keep local `/etc/hosts` entries for temporary or lab-only names. Example:

```bash theme={null}
$ sudo tee -a /etc/hosts <<'EOF'
192.168.1.115    test
EOF

$ ping test
PING test (192.168.1.115) 56(84) bytes of data.
64 bytes from test (192.168.1.115): icmp_seq=1 ttl=64 time=0.052 ms
```

## Lookup order — /etc/nsswitch.conf

If the same name exists in both `/etc/hosts` and DNS with different IPs, the system consults `/etc/nsswitch.conf` to decide which source to check first. A common setting:

```conf theme={null}
hosts:      files dns
```

* `files` = `/etc/hosts`
* `dns` = DNS servers listed in `/etc/resolv.conf`

With `files dns`, `/etc/hosts` is consulted first; only if the name is not found locally will DNS be queried. You can change the order in `/etc/nsswitch.conf` if you want DNS to take precedence.

```bash theme={null}
# /etc/nsswitch.conf (excerpt)
...
hosts:       files dns
...
```

## DNS hierarchy and how resolution works

Domain names are hierarchical (labels separated by dots). The rightmost label is the top-level domain (TLD) like `.com`, `.org`, `.net`, etc. Example: `www.google.com` resolves through the DNS hierarchy:

* Root (implicit trailing dot)
* `.com` (TLD)
* `google` (second-level domain)
* `www` (subdomain)

Subdomains let organizations split services (for example, `maps.google.com`, `drive.google.com`, `mail.google.com`).

![A diagram showing the DNS hierarchy with a root (.), a top-level domain (.com), the second-level domain "google", and subdomains: mail, drive, www, maps, and apps. The nodes are displayed as blue boxes on a dark background.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/Prerequisite-DNS/dns-hierarchy-google-com-subdomains-diagram.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=4326bf15d37ecd517215db034928270a)

When your organization’s DNS server needs to resolve a name it’s not authoritative for, it can perform a recursive query up the DNS tree:

1. Query root servers → get `.com` nameservers.
2. Query the `.com` nameservers → get `google.com` nameservers.
3. Query `google.com` authoritative nameservers → get the IP for `apps.google.com`.
4. The organization’s DNS caches the answer for the TTL.

![An infographic titled "Domain Names" showing the DNS resolution path for apps.google.com, with the hierarchical labels (.com → google → apps) and DNS stages (Org DNS, Root DNS, .com DNS, Google DNS) resolving to IP 216.58.221.78.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/Prerequisite-DNS/dns-resolution-apps-google-infographic.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=e5325de171f4eb142b533f11b9aff108)

Many organizations run their own internal DNS (for example, `mycompany.com`) and create subdomains for services (`web.mycompany.com`, `db.mycompany.com`, etc.). To use short names like `web` instead of `web.mycompany.com`, add `search` domains in `/etc/resolv.conf`. The resolver appends each `search` domain and tries to resolve the short name.

Example:

```bash theme={null}
$ sudo tee /etc/resolv.conf <<'EOF'
nameserver 192.168.1.100
search mycompany.com prod.mycompany.com
EOF
```

With that configuration, `ping web` will try:

* `web.mycompany.com`
* `web.prod.mycompany.com`

If you provide a fully qualified domain name (FQDN) ending with a trailing dot (for example, `web.mycompany.com.`), the resolver treats it as absolute and will not append search domains. The resolver behavior can also be influenced by the `ndots` option in `/etc/resolv.conf`.

## Common DNS record types

DNS supports different record types. Use the table below as a quick reference:

| Record Type | Purpose | Example |
| - | - | - |
| A | Maps a hostname to an IPv4 address | `web.example.com → 192.0.2.10` |
| AAAA | Maps a hostname to an IPv6 address | `web.example.com → 2001:db8::1` |
| CNAME | Alias pointing to a canonical name (not an IP) | `www.example.com → web.example.com` |

![A presentation slide titled "Record Types" showing a table of DNS records (A, AAAA, CNAME) with example hostnames like "web-server" and "food.web-server" mapped to an IPv4 address, an IPv6 address, and alias names.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/Prerequisite-DNS/dns-record-types-table.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=2748fb3b9309a111857db389675d1370)

Notes:

* A and AAAA records map names directly to IP addresses.
* CNAME records create aliases to another name; the resolver must then resolve that canonical name to an A/AAAA record.

## Testing DNS: ping, nslookup, dig

* `ping` uses the system resolver stack (consults `/etc/hosts`, follows `nsswitch.conf`, and queries DNS servers in `/etc/resolv.conf`).
* `nslookup` queries DNS servers directly and ignores `/etc/hosts`. It’s useful to ask specific DNS servers for answers or to verify what DNS returns.
* `dig` provides detailed DNS query results and is commonly used for troubleshooting and viewing record data.

Example `nslookup`:

```bash theme={null}
$ nslookup www.google.com
Server:         8.8.8.8
Address:        8.8.8.8#53

Non-authoritative answer:
Name:    www.google.com
Address: 172.217.0.132
```

Example `dig`:

```bash theme={null}
$ dig www.google.com
; <<>> DiG 9.10.3-P4-Ubuntu <<>> www.google.com
;; global options: +cmd
;; Got answer:
;; ->>HEADER<<- opcode: QUERY, status: NOERROR, id: 28065
;; flags: qr rd ra; QUERY: 1, ANSWER: 6, AUTHORITY: 0, ADDITIONAL: 1

;; OPT PSEUDOSECTION:
;; EDNS: version: 0, flags:; udp: 512
;; QUESTION SECTION:
;;www.google.com.            IN      A

;; ANSWER SECTION:
www.google.com.        245     IN      A       64.233.177.103
www.google.com.        245     IN      A       64.233.177.105
www.google.com.        245     IN      A       64.233.177.147
www.google.com.        245     IN      A       64.233.177.106
www.google.com.        245     IN      A       64.233.177.104
www.google.com.        245     IN      A       64.233.177.99

;; Query time: 5 msec
;; SERVER: 8.8.8.8#53(8.8.8.8)
;; WHEN: Sun Mar 24 04:34:33 UTC 2019
;; MSG SIZE  rcvd: 139
```

If a name resolves locally via `/etc/hosts` but `nslookup`/`dig` returns nothing, the name is local-only and not present in DNS.

## Practical tips and next steps

* Use `/etc/hosts` for quick, local mappings or lab testing.
* Use a central DNS server for scalable name management in production.
* Make persistent resolver changes using your system’s network configuration tools (NetworkManager, systemd-resolved, DHCP client configuration, etc.).
* Practice with `dig` and `nslookup` to inspect authoritative vs. cached DNS answers.
* Later in this series you’ll deploy a DNS server (CoreDNS) and create records so hosts can resolve names via DNS.

Further reading and references:

* resolv.conf man page: [https://man7.org/linux/man-pages/man5/resolv.conf.5.html](https://man7.org/linux/man-pages/man5/resolv.conf.5.html)
* nsswitch.conf man page: [https://man7.org/linux/man-pages/man5/nsswitch.conf.5.html](https://man7.org/linux/man-pages/man5/nsswitch.conf.5.html)
* DNS RFCs and authoritative guides (for deeper study).

You can practice these commands and configurations in a lab environment on real or virtual machines. Thank you for reading.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/44bc9a9f-319c-40ee-babd-0f7b53a70de7/lesson/28fe5d3d-b043-4be4-95fc-cb72476f446c)
