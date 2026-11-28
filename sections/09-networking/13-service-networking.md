# Service Networking

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Networking/Service-Networking/page.md

> Explains Kubernetes service networking including pod IP allocation, Service ClusterIP types, kube-proxy forwarding with iptables or IPVS, and NodePort and LoadBalancer exposure.

This lesson explains how Kubernetes implements service networking: how Pods get IPs, how Services provide stable network endpoints, and how traffic to Service IPs/ports is forwarded to backing Pods across nodes.

At the Pod level, each node typically creates a bridge or uses a CNI plugin to attach Pods into a virtual network. Each Pod receives its own network namespace, veth pair, and an IP from the node’s pod-subnet. Routing or overlay mechanisms (VXLAN, IP-in-IP, etc.) allow Pods on different nodes to communicate so the cluster forms a single routable pod network.

![A network topology diagram showing three nodes with bridge v-net-0 subnets (10.244.1.0/24, 10.244.2.0/24, 10.244.3.0/24) and their gateway IPs on the 192.168.1.0 LAN. Each node displays container IPs and CNI/bridge details.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/Service-Networking/three-node-vnet0-bridge-subnets-lan.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=70810d6c2a53ea8cb782234a9913c96f)

Instead of calling Pods by IP, you normally expose an application using a Kubernetes Service. A Service gives a stable virtual IP and a DNS name that other Pods (or external clients, depending on type) can use to reach the application.

Quick example: to let the orange pod serve the blue pod, you create an orange Service. The Service is cluster-scoped (not tied to one node) and provides a stable ClusterIP and DNS name. Any Pod in the cluster can reach the orange application using that IP/name (unless network policies block access).

## Common Service types

| Service type | Visibility | Typical use case |
| - | - | - |
| `ClusterIP` | Internal only | Internal services (databases, internal APIs) |
| `NodePort` | External via node IPs | Basic external access; opens same port on every node |
| `LoadBalancer` | External via cloud LB | Cloud-managed load balancer (provisions external LB) |
| `ExternalName` | DNS CNAME | Map service name to external DNS name |

The simplest and most common type is `ClusterIP`. It exposes the Service only inside the cluster — a good fit for internal databases or microservices.

![A diagram titled "ClusterIP" showing three Kubernetes node boxes with colored pod icons and their pod IPs. A dotted line links the pods to a cluster IP (10.99.13.178) and node IPs (192.168.1.11, .12, .13) are shown at the bottom.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/Service-Networking/kubernetes-clusterip-pods-node-ips.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=c7703927fdda77809e49998d6dfcb8d0)

If you must expose an application outside the cluster without a cloud load balancer, `NodePort` extends `ClusterIP` by opening a port on every node. External clients can connect to any node IP and the allocated NodePort to reach the Service.

![A stylized "NodePort" diagram of a Kubernetes cluster with three nodes (Node 1–3) each exposing port 30080. It shows node IPs (192.168.1.x), pod IPs (10.244.x.x) and cluster-service IPs (10.99.13.x) with arrows indicating traffic flow.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/Service-Networking/kubernetes-nodeport-3-nodes-30080-ips.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=16fb0c04d966f404b4652898622268ed)

## How Services get IPs and forward traffic

Services are logical, cluster-scoped objects stored in the API server. There is no real process listening on the Service IP — the address is virtual. When you create a Service, the API server assigns an IP from the configured service CIDR (controlled by the API server option `--service-cluster-ip-range`).

Each node runs two components relevant to Service networking:

* kubelet — manages Pods on the node and interacts with the CNI to configure Pod networking.
* kube-proxy — watches the API server for Services and Endpoints and programs forwarding rules on the node to map a Service IP:port to one of the backend Pod IP:ports.

![A Kubernetes cluster diagram showing the kube-apiserver connected to three nodes. Each node displays kubelet and kube-proxy components and illustrates service IP:port forwarding to pod IPs.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/Service-Networking/kubernetes-apiserver-three-nodes-kubelet-proxy.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=f6ec29d33f1d2102d063ad1a74ff1320)

kube-proxy implements this mapping using different proxy modes:

* userspace (legacy)
* `iptables` (widely used default)
* IPVS (high-performance alternative)

The proxy mode is configured when kube-proxy starts. If not set explicitly, many distros use the `iptables` proxier.

![A dark-themed diagram titled "Kube-proxy" with the "iptables" mode highlighted and a small table showing IP:Port 10.99.13.178:80 being forwarded to 10.244.1.2.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/Service-Networking/kube-proxy-iptables-forwarding.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=10fd4a679d81d10b66ab42c15ca49f95)

When a Service is added:

1. The API server assigns a ClusterIP from the Service CIDR.
2. kube-proxy on every node sees the new Service and programs kernel-level rules (iptables or IPVS) so traffic to that virtual IP:port is NATed to one of the endpoint Pod IPs:ports.

Example scenario

* Pod `db` runs on `node-1` with IP `10.244.1.2`.
* You create a `ClusterIP` Service named `db-service`; the API assigns `10.103.132.104` and the Service exposes port `3306`.
* kube-proxy on each node programs rules to DNAT traffic destined for `10.103.132.104:3306` to the backend pod `10.244.1.2:3306`.

Commands and sample output:

```bash theme={null}
$ kubectl get pods -o wide
NAME  READY  STATUS   RESTARTS  AGE   IP           NODE
db    1/1    Running  0         14h   10.244.1.2   node-1

$ kubectl get service
NAME         TYPE       CLUSTER-IP        PORT(S)     AGE
db-service   ClusterIP  10.103.132.104    3306/TCP    12h

# Show the kube-apiserver option that controls the service CIDR
$ ps aux | grep kube-apiserver
kube-apiserver --authorization-mode=Node,RBAC --service-cluster-ip-range=10.96.0.0/12
```

Always allocate separate, non-overlapping CIDR ranges for Pod networks and Service networks (for example, Pod network `10.244.0.0/16` and Service CIDR `10.96.0.0/12`). Overlapping CIDRs break routing and NAT, causing traffic to be misrouted.

## Inspecting kube-proxy / iptables behavior

In `iptables` mode, kube-proxy inserts rules in the `nat` table so packets destined for the ClusterIP are DNATed to backend Pods. On a node you can list these rules:

```bash theme={null}
$ sudo iptables -t nat -L | grep db-service
KUBE-SVC-XA5OGUC7YRHOS3PU  tcp  --  anywhere             10.103.132.104      /* default/db-service: cluster IP */ tcp dpt:3306
DNAT                       tcp  --  anywhere             anywhere              /* default/db-service: */ tcp to:10.244.1.2:3306
KUBE-SEP-JBWCWHHQM57V2WN7  all  --  anywhere             anywhere              /* default/db-service: */
```

How to read this:

* The `KUBE-SVC` chain matches traffic to the Service IP `10.103.132.104` on port `3306`.
* A DNAT rule rewrites the destination to a selected backend pod IP `10.244.1.2:3306`.
* kube-proxy creates and manages these chains, adding comments with the Service name for identification.

If you do not see expected rules:

* Confirm kube-proxy is running and connected to the API server.
* Verify kube-proxy’s log output and configured proxy mode.
* Check that Services and Endpoints exist (`kubectl get svc`, `kubectl get endpoints`).

## kube-proxy logs

kube-proxy logs which proxier it uses and when it adds/removes Services or Endpoints. Example:

```bash theme={null}
$ sudo cat /var/log/kube-proxy.log
I0307 04:29:29.883941 1 server_others.go:140] Using iptables Proxier.
I0307 04:29:29.912037 1 server_others.go:174] Tearing down inactive rules.
I0307 04:29:30.027360 1 server.go:448] Version: v1.11.8
I0307 04:29:30.049773 1 conntrack.go:98] Set sysctl 'net/netfilter/nf_conntrack_max' to 131072
I0307 04:29:30.050701 1 proxier.go:294] Adding new service "default/db-service:3306" at 10.103.132.104:3306/TCP
```

Notes:

* kube-proxy log location depends on the distribution and deployment method (systemd, static Pod manifest, or DaemonSet). Adjust the path as needed.
* Increase kube-proxy verbosity for troubleshooting (via `--v` flag) if necessary.

## Summary

* Services are virtual, cluster-scoped objects that receive an IP from the Service CIDR.
* kube-proxy on each node programs kernel-level forwarding (iptables or IPVS) so traffic to a Service IP:port is DNATed to a backend Pod IP:port.
* `NodePort` extends `ClusterIP` to make a Service reachable via any node IP and a fixed node port.
* Ensure Pod and Service CIDRs do not overlap to avoid routing/NAT issues.

## Links and references

* Kubernetes Services: [https://kubernetes.io/docs/concepts/services-networking/service/](https://kubernetes.io/docs/concepts/services-networking/service/)
* kube-proxy modes (iptables, IPVS): [https://kubernetes.io/docs/concepts/services-networking/service/#proxy-mode-iptables](https://kubernetes.io/docs/concepts/services-networking/service/#proxy-mode-iptables)
* Kubernetes networking basics: [https://kubernetes.io/docs/concepts/cluster-administration/networking/](https://kubernetes.io/docs/concepts/cluster-administration/networking/)

That's it for service networking.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/44bc9a9f-319c-40ee-babd-0f7b53a70de7/lesson/c922842b-be83-4736-a5bf-d0162fc86ec7)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/44bc9a9f-319c-40ee-babd-0f7b53a70de7/lesson/56ec7b47-1c89-484b-b9bb-5b0e97ee2d3d)
