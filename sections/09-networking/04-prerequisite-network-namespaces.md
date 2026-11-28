# Prerequisite Network Namespaces

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Networking/Prerequisite-Network-Namespaces/page.md

> Explains Linux network namespaces, connecting them with veth pairs and bridges, and enabling host and external access using routing, IP forwarding, NAT and port forwarding

In this lesson we introduce Linux network namespaces — the fundamental building blocks that provide network isolation for containers (for example, Docker containers — see [Docker Training Course for the Absolute Beginner](https://learn.kodekloud.com/user/courses/docker-training-course-for-the-absolute-beginner)). We start with the host and progressively build namespaces, connect them with virtual links, and enable external access using routing and NAT.

If your host is a house, namespaces are the rooms you assign to each child. A room provides privacy: each child sees only what is inside their room and thinks they are the only person in the house. The parent (the host) still has visibility into all rooms and the rest of the house.

![A dark slide titled "Namespaces" showing a house-shaped container with colorful rounded-square user icons and a larger white person icon standing on a pedestal inside. The image has a deep blue background and a small "© Copyright KodeKloud" label in the corner.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/Prerequisite-Network-Namespaces/namespaces-house-user-icons-pedestal.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=c22b4bd5e4f71b770df9cd4011e10fdf)

When you create a container, the runtime creates a network namespace for it. Inside that namespace the container sees only the processes and network devices assigned to it and behaves as if it runs on a private host. The underlying host still sees all processes and interfaces.

Example: process list inside a container versus on the host

Inside the container:

```bash theme={null}
$ ps aux
USER       PID %CPU %MEM    VSZ   RSS TTY      STAT START   TIME COMMAND
root         1  0.0  0.0   4528   828 ?        Ss   03:06   0:00 nginx
```

Same process from the host (PID differs and appears among other host processes):

```bash theme={null}
$ ps aux
USER       PID %CPU %MEM    VSZ   RSS TTY      STAT START   TIME COMMAND
project   3720  0.1  0.1  95500  4916 ?        R    06:06   0:00 sshd: project@pts/0
project   3725  0.0  0.1  95196  4132 ?        S    06:06   0:00 sshd: project@notty
project   3727  0.2  0.1  21352  5340 pts/0    S    06:06   0:00 -bash
root      3802  0.0  0.0   8924  3616 ?       Sl   06:06   0:00 docker-containerd-shim -
root      3816  0.0  0.0   4528   828 ?       Ss   06:06   0:00 nginx
```

Network namespaces also separate interfaces, ARP tables, and routing tables. The host keeps its own network stack (interfaces, routes, ARP), while each namespace can have independent virtual interfaces, ARP entries, and routing.

![A diagram titled "Network Namespace" showing a host with an eth0 interface (192.168.1.2) linked to a LAN cloud labeled 192.168.1.0, with routing and ARP tables depicted at the host.](https://mintcdn.com/kodekloud-c4ac6d9a/pXrdl7vTZCGrBGHr/images/Certified-Kubernetes-Administrator-CKA/Networking/Prerequisite-Network-Namespaces/network-namespace-host-eth0-arp-routing.jpg?fit=max\&auto=format\&n=pXrdl7vTZCGrBGHr\&q=85\&s=09567afbda58684e8377b36aff564b2e)

Network namespaces, veth pairs, moving interfaces, and iptables changes require root privileges. Prepend `sudo` to commands or run as root.

## Create and inspect namespaces

Create namespaces and inspect them using `ip`:

```bash theme={null}
# Create two namespaces
ip netns add red
ip netns add blue

# List namespaces
ip netns list

# View host interfaces
ip link
```

Run commands inside a namespace using `ip netns exec` or `ip -n`:

```bash theme={null}
ip netns exec red ip link
# or equivalently
ip -n red link
```

Typical output:

```bash theme={null}
# On the host
$ ip link
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 ...
2: eth0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 ...

# Inside namespace 'red'
$ ip -n red link
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 ...
```

Note how `red` only shows the loopback interface; it cannot see the host's `eth0`. Each namespace maintains its own ARP (`arp -n`) and routing table (`ip route`).

## Virtual Ethernet pairs (veth) — connect two namespaces

A veth pair acts like a virtual cable with two ends. To directly connect two namespaces:

```bash theme={null}
# Create a veth pair and move each end to a different namespace
ip link add veth-red type veth peer name veth-blue
ip link set veth-red netns red
ip link set veth-blue netns blue
```

Assign IPs and bring interfaces up inside each namespace:

```bash theme={null}
ip -n red addr add 192.168.15.1/24 dev veth-red
ip -n blue addr add 192.168.15.2/24 dev veth-blue
ip -n red link set veth-red up
ip -n blue link set veth-blue up
```

Test connectivity:

```bash theme={null}
ip netns exec red ping -c 1 192.168.15.2
```

Check ARP tables inside namespaces:

```bash theme={null}
ip netns exec red arp -n
# Address          HWtype  HWaddress           Flags Iface
ip netns exec blue arp -n
# Address          HWtype  HWaddress           Flags Iface
# 192.168.15.1     ether   de:ad:be:ef:00:01   C     veth-blue
```

The host ARP table does not include these entries because the veth interfaces are private to namespaces.

## From point-to-point to a virtual network: Linux bridge

Direct veth pairs are fine for two endpoints. To connect multiple namespaces to the same Layer 2 network, create a Linux bridge on the host and attach each namespace via a veth peer.

![A stylized network diagram showing a Linux bridge linking virtual Ethernet interfaces (veth-red at 192.168.15.1 and veth-blue at 192.168.15.2) on the 192.168.15.0 network, with an eth0 connection.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/Prerequisite-Network-Namespaces/linux-bridge-veth-red-blue-eth0.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=b5a61d588c416c6446f2544bdc3a3e39)

Create and enable the bridge on the host:

```bash theme={null}
ip link add v-net-0 type bridge
ip link set dev v-net-0 up
ip link    # v-net-0 appears as an interface on the host
```

If you created a direct veth pair earlier and want to switch to a bridged network, delete the direct pair (note: deleting one end removes both):

```bash theme={null}
ip link delete veth-red
```

Create veth pairs for each namespace where one side stays in the namespace and the other attaches to the bridge:

```bash theme={null}
ip link add veth-red type veth peer name veth-red-br
ip link add veth-blue type veth peer name veth-blue-br

# Move namespace-side interfaces into namespaces
ip link set veth-red netns red
ip link set veth-blue netns blue

# Attach host-side peers to the bridge and bring them up
ip link set veth-red-br master v-net-0
ip link set veth-blue-br master v-net-0
ip link set veth-red-br up
ip link set veth-blue-br up
```

Inside each namespace, assign IPs and bring interfaces up:

```bash theme={null}
ip -n red addr add 192.168.15.1/24 dev veth-red
ip -n blue addr add 192.168.15.2/24 dev veth-blue
ip -n red link set veth-red up
ip -n blue link set veth-blue up
```

All namespaces connected to `v-net-0` can communicate at Layer 2 through the bridge.

## Host access to the bridge network

The bridge is a host interface. Assign an IP address to the bridge so the host can reach the namespace network:

```bash theme={null}
ip addr add 192.168.15.5/24 dev v-net-0
```

Without an IP on `v-net-0`, the host cannot reach 192.168.15.x addresses. After assigning `192.168.15.5/24`, the host can communicate with namespaces:

```bash theme={null}
ping -c 1 192.168.15.1
```

## Allowing namespaces to reach external networks (routing + NAT)

Namespaces on the bridge can talk to each other and the host, but they cannot reach the external LAN or internet until you provide routing and NAT.

Example scenario:

* Host external interface: `eth0` = `192.168.1.2`
* Bridge interface: `v-net-0` = `192.168.15.5`
* Namespace `blue` = `192.168.15.2`

Add a route inside the namespace so it uses the host as a gateway:

```bash theme={null}
ip netns exec blue ip route add 192.168.1.0/24 via 192.168.15.5
# Or set a default route:
ip netns exec blue ip route add default via 192.168.15.5
```

Enable IP forwarding on the host:

```bash theme={null}
sysctl -w net.ipv4.ip_forward=1
# To persist, add to /etc/sysctl.conf:
# net.ipv4.ip_forward = 1
```

Set up NAT (masquerading) so replies from the external network are correctly routed back through the host:

```bash theme={null}
iptables -t nat -A POSTROUTING -s 192.168.15.0/24 -j MASQUERADE
# Optional: limit to a specific outgoing interface:
# iptables -t nat -A POSTROUTING -s 192.168.15.0/24 -o eth0 -j MASQUERADE
```

Now namespaces can reach external IPs:

```bash theme={null}
ip netns exec blue ping -c 1 8.8.8.8
```

## Exposing a service running in a namespace to the LAN

Two common approaches to make a namespace service reachable from other hosts on the LAN:

1. Add routing on remote hosts so they know the private network is reachable via your host (often impractical).
2. Use port forwarding (DNAT) on the host to map a host port to the namespace IP:port.

Example: forward host TCP port 80 to `blue` namespace port 80 and also apply masquerade:

```bash theme={null}
# Forward incoming port 80 to 192.168.15.2:80
iptables -t nat -A PREROUTING -p tcp --dport 80 -j DNAT --to-destination 192.168.15.2:80

# Ensure outbound packets are masqueraded (so return traffic is routed correctly)
iptables -t nat -A POSTROUTING -s 192.168.15.0/24 -j MASQUERADE
```

Also ensure the filter table allows forwarding and the FORWARD chain accepts the forwarded packets as needed.

Deleting one end of a veth pair removes both ends. Be careful when deleting interfaces and ensure important iptables rules are saved if you want persistence across reboots.

## Quick reference — common commands

| Task | Command / Example |
| - | - |
| Create namespaces | `ip netns add red` |
| List namespaces | `ip netns list` |
| Run command in namespace | `ip netns exec red ip link` or `ip -n red link` |
| Create veth pair | `ip link add veth-red type veth peer name veth-blue` |
| Move interface into namespace | `ip link set veth-red netns red` |
| Create bridge | `ip link add v-net-0 type bridge` |
| Attach interface to bridge | `ip link set veth-red-br master v-net-0` |
| Bring an interface up | `ip link set v-net-0 up` or `ip -n red link set veth-red up` |
| Add IP route | `ip -n blue route add default via 192.168.15.5` |
| Enable IP forwarding | `sysctl -w net.ipv4.ip_forward=1` |
| NAT (masquerade) | `iptables -t nat -A POSTROUTING -s 192.168.15.0/24 -j MASQUERADE` |
| DNAT (port forward) | `iptables -t nat -A PREROUTING -p tcp --dport 80 -j DNAT --to-destination 192.168.15.2:80` |

## Links and references

* [Linux ip(8) manual](https://man7.org/linux/man-pages/man8/ip.8.html) — `ip` commands, `ip netns`
* [iptables Tutorial](https://www.netfilter.org/documentation/HOWTO//iptables-HOWTO.html)
* [Kubernetes Networking concepts](https://kubernetes.io/docs/concepts/cluster-administration/networking/)

That's it for this lesson — you now know how to create network namespaces, connect them with veth pairs and bridges, enable host access, and expose namespace services to the outside world.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/44bc9a9f-319c-40ee-babd-0f7b53a70de7/lesson/b7a442f3-8099-409c-9175-6b6e274faaff)
