# Lab Solution Explore Environment optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Networking/Lab-Solution-Explore-Environment-optional/page.md

> A hands-on lab guiding users to inspect Kubernetes cluster nodes and host network interfaces using commands to find IPs, MACs, bridge interfaces, routes, and scheduler ports.

In this lab you will inspect the Kubernetes cluster nodes and the host network interfaces to extract the answers required. For each question below you’ll find the command to run, trimmed example outputs (cleaned for readability), and guidance on how to read the required value.

Useful references:

* [kubectl reference](https://kubernetes.io/docs/reference/kubectl/)
* [iproute2 (`ip`) man page](https://man7.org/linux/man-pages/man8/ip.8.html)
* [ss utility documentation](https://linux.die.net/man/8/ss)

1. How many nodes are part of this cluster?

Run:

```bash theme={null}
kubectl get nodes
```

Example output:

```console theme={null}
NAME         STATUS   ROLES          AGE   VERSION
controlplane Ready    control-plane  20m   v1.26.0
node01       Ready    <none>         19m   v1.26.0
```

Interpretation:

* Count the lines (excluding the header) to get the node count.
* In the example above there are 2 nodes: `controlplane` and `node01`.

2. What is the internal IP address of the control plane node in the cluster?

Run:

```bash theme={null}
kubectl get nodes -o wide
```

Example output (trimmed to relevant columns):

```console theme={null}
NAME         STATUS   ROLES          AGE   VERSION   INTERNAL-IP    EXTERNAL-IP   OS-IMAGE               KERNEL-VERSION   CONTAINER-RUNTIME
controlplane Ready    control-plane  20m   v1.26.0  192.5.114.3    <none>        Ubuntu 20.04.5 LTS     5.4.0-1100-gcp   containerd://1.6.6
node01       Ready    <none>         19m   v1.26.0  192.5.114.6    <none>        Ubuntu 20.04.5 LTS     5.4.0-1100-gcp   containerd://1.6.6
```

Interpretation:

* The `INTERNAL-IP` column shows each node’s host network address.
* Control plane internal IP (example): `192.5.114.3`

Note: `kubectl get nodes -o wide` reports the node’s host (node) IP in the `INTERNAL-IP` column. Pod/CNI network addresses (for example `10.244.x.x`) are assigned to CNI interfaces such as `cni0` and are separate from the node IP.

3. What is the network interface configured for cluster connectivity on the control plane node?

SSH to the control plane node (or run locally on that host), then list interfaces:

```bash theme={null}
ip address show
```

Look for the interface that holds the node IP (the `INTERNAL-IP` from step 2). Example excerpt:

```console theme={null}
2: eth0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc mq state UP group default qlen 1000
    link/ether 52:54:00:72:06:aa brd ff:ff:ff:ff:ff:ff
    inet 192.5.114.3/24 brd 192.5.114.255 scope global eth0
    ...
4: cni0: <NO-CARRIER,BROADCAST,MULTICAST,UP> mtu 1500 qdisc noqueue state UP group default
    link/ether 0a:58:0a:f4:00:03 brd ff:ff:ff:ff:ff:ff
    inet 10.244.0.1/16 scope global cni0
    ...
```

Interpretation:

* The interface with the node IP `192.5.114.3` is `eth0`, so `eth0` is used for node/cluster connectivity.

4. What is the MAC address of the interface on the control plane?

Show details for that interface:

```bash theme={null}
ip address show eth0
```

Look for the `link/ether` line. In the example above:

```console theme={null}
link/ether 52:54:00:72:06:aa brd ff:ff:ff:ff:ff:ff
```

Interpretation:

* The MAC for `eth0` on the control plane (example) is `52:54:00:72:06:aa`.
* Use the MAC printed by `ip address show eth0` on your control plane node.

5. What is the IP address assigned to node01?

Run:

```bash theme={null}
kubectl get nodes -o wide
```

From the example output above, `node01` INTERNAL-IP is `192.5.114.6`.

6. What is the MAC address assigned to node01?

SSH to `node01` and run:

```bash theme={null}
ip address show eth0
```

Look for the `link/ether` line on node01 and copy it exactly. Example output will look similar to:

```console theme={null}
link/ether aa:bb:cc:11:22:33 brd ff:ff:ff:ff:ff:ff
```

7. The cluster uses containerd as a container runtime — what bridge interface is created on that host?

Container runtimes and CNIs create bridge interfaces for pod networks. List bridge interfaces:

```bash theme={null}
ip -d link show type bridge
```

Example output showing the CNI bridge:

```console theme={null}
4: cni0: <NO-CARRIER,BROADCAST,MULTICAST,UP> mtu 1500 qdisc noqueue state UP mode DEFAULT group default qlen 1000
    link/ether 0a:58:0a:f4:00:03 brd ff:ff:ff:ff:ff:ff
    ...
```

Interpretation:

* The CNI/container runtime bridge interface in the example is `cni0`.

8. What is the state of interface cni0?

From the example above, note the `state` field:

* Example state: `UP`

9. If you ping Google from the control plane node, what route does it take? (What is the IP address of the default gateway?)

List the routing table:

```bash theme={null}
ip route
```

Example output:

```console theme={null}
default via 172.25.0.1 dev eth1 proto static
172.25.0.0/24 dev eth1 proto kernel scope link src 172.25.0.10
192.5.114.0/24 dev eth0 proto kernel scope link src 192.5.114.3
10.244.0.0/16 dev cni0 proto kernel scope link src 10.244.0.1
```

Interpretation:

* The `default via` line shows the gateway used for outbound internet traffic.
* Example default gateway: `172.25.0.1` (outbound via `eth1`).

10. What port is kube-scheduler listening on in the control plane?

To find listening ports for kube-scheduler use `ss` (or `netstat` if you prefer):

```bash theme={null}
sudo ss -ltnp | grep kube-scheduler
```

Example output:

```console theme={null}
LISTEN 0      128         127.0.0.1:10259        *:*      users:(("kube-scheduler",pid=1234,fd=7))
```

Interpretation:

* In this example kube-scheduler is listening on `127.0.0.1:10259`.
* Typical ports: `10259` (secure) or older setups may show `10251` (insecure). Verify the PID/process output on your control plane.

Summary of answers (from the example outputs above)

| Question | Command | Example / How to read |
| - | - | - |
| Node count | `kubectl get nodes` | 2 (controlplane, node01) |
| Control plane Internal IP | `kubectl get nodes -o wide` | `192.5.114.3` |
| Control plane network interface | `ip address show` on control plane | `eth0` (interface with node IP) |
| Control plane eth0 MAC | `ip address show eth0` on control plane | `52:54:00:72:06:aa` (example) |
| node01 Internal IP | `kubectl get nodes -o wide` | `192.5.114.6` |
| node01 eth0 MAC | `ip address show eth0` on node01 | Copy `link/ether` value from node01 |
| Container runtime / CNI bridge | `ip -d link show type bridge` | `cni0` |
| State of cni0 | `ip address show cni0` | `UP` (example) |
| Default gateway (route to internet) | `ip route` | `172.25.0.1` (default via) |
| kube-scheduler listening port | `sudo ss -ltnp \| grep kube-scheduler` | `10259` (verify on your control plane) |

If you want, paste the exact outputs you see from the commands above and I will point out precisely which values to submit for your lab.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/44bc9a9f-319c-40ee-babd-0f7b53a70de7/lesson/c2aca0e1-b344-4507-ad33-535c6833cc28)
