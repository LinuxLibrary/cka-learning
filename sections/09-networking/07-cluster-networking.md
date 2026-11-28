# Cluster Networking

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Networking/Cluster-Networking/page.md

> Kubernetes cluster networking checklist covering interfaces, IPs, unique hostnames and MACs, required control plane and node ports, firewall checks and troubleshooting commands

In this lesson we cover the essential networking requirements and checks for Kubernetes master (control plane) and worker nodes. This includes interface and address requirements, hostname and MAC address considerations, and the ports that must be reachable between components to ensure healthy cluster operation.

Cluster networking fundamentals

* Each node (master or worker) must have at least one functional network interface (for example `eth0`).
* That interface must be assigned an IP address reachable from other nodes that need to communicate with it.
* Each node must have a unique hostname.
* Each node must have a unique MAC address — especially important when virtual machines are created from cloned images or templates.

![A diagram titled "IP and FQDN" showing three nodes — master-01 (192.168.1.10) and two workers (192.168.1.11 and 192.168.1.12) — each with a MAC address and an eth0 interface. All three connect to a central network cloud labeled 192.168.1.0.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/Cluster-Networking/ip-fqdn-master-workers-network.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=09a9b767cd06dd7c8e59066332624415)

If you create VMs from templates or snapshots, always assign a unique hostname and regenerate or reassign MAC addresses before joining them to a cluster. Duplicate hostnames or MACs can cause network and cluster membership problems.

Ports required for control plane and node communication
Below is a concise reference table for the core Kubernetes ports you must allow between control-plane nodes, kubelets, and external clients. Open these ports on firewalls, host-based firewalls, cloud security groups, and network ACLs as appropriate for your environment.

| Component | Protocol | Port(s) | Purpose / Notes |
| - | - | -: | - |
| kube-apiserver (control plane) | TCP | `6443` | All control-plane components, kubelets (masters and workers), and external clients (kubectl, controllers) connect here. |
| kubelet (on all nodes) | TCP | `10250` | Kubelet API; used by control plane components and kubectl exec/attach/port-forward operations. |
| kube-scheduler (control plane) | TCP | `10259` | Scheduler's secure port. |
| kube-controller-manager (control plane) | TCP | `10257` | Controller-manager secure port. |
| etcd (client) | TCP | `2379` | etcd client communication (apiserver → etcd). |
| etcd (peer) | TCP | `2380` | etcd peer replication (required between multi-master etcd members). |
| NodePort service range | TCP | `30000–32767` | Exposes services on each node for external access via NodePort. |

![A screenshot of documentation showing a "Control plane" and "Worker node(s)" table listing protocols, directions, port ranges and purposes for Kubernetes components. A blue link to the kubernetes.io networking ports page appears at the bottom.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/Cluster-Networking/kubernetes-control-plane-worker-ports-table.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=0523fe6fad882ca5e2c9ac07f1c0e04c)

If you run multiple control-plane nodes, ensure etcd peer port `2380` is open between every etcd member. Blocking this port prevents etcd quorum and can break the control plane.

Network reachability and firewall considerations
When troubleshooting, check:

* Host-based firewalls (iptables, nftables, firewalld, ufw).
* Cloud provider security rules (for example AWS Security Groups, GCP firewall rules, Azure NSGs).
* Any network ACLs or external firewalls that sit between nodes.

Useful commands to inspect node and cluster networking
Run these commands from the control plane or any machine with kubeconfig for cluster-level checks, or directly on each node for host-level checks.

Cluster / node summary

```bash theme={null}
# List nodes with internal IPs and other details:
kubectl get nodes -o wide
```

Inspect interfaces, IP addresses, and MAC addresses on a node

```bash theme={null}
# Show all addresses and interfaces:
ip addr show

# Show link/interface details (including MACs):
ip link show
# Or for a single interface:
ip link show eth0

# Read the MAC address directly:
cat /sys/class/net/eth0/address
```

Check hostnames

```bash theme={null}
# Show static/pretty/pretty-hostname info:
hostnamectl status

# Or simply:
hostname
```

Check which ports are listening and associated processes

```bash theme={null}
# Show listening TCP sockets and the processes that own them:
sudo ss -ltnp

# Filter for common Kubernetes ports:
sudo ss -ltnp | egrep '6443|10250|10259|10257|2379|2380'
```

Inspect firewall rules

```bash theme={null}
# nftables:
sudo nft list ruleset

# legacy iptables:
sudo iptables -L -n -v

# ufw:
sudo ufw status

# firewalld:
sudo firewall-cmd --list-all
```

Troubleshooting checklist

* Verify node IPs and hostnames: ensure they are unique and resolvable (DNS or /etc/hosts).
* Confirm MAC addresses for VMs: cloned VMs must have unique MACs.
* Ensure required ports are open and reachable from the appropriate sources:
  * From workers to control plane: `TCP 6443`
  * Between control-plane nodes: `TCP 2380` (etcd peer), `TCP 2379` (etcd client as needed)
  * From control plane to kubelets: `TCP 10250`
* Check cloud provider firewall or security groups in addition to host-based firewalls.
* Use `ss`, `telnet`/`nc` (netcat), or `curl` (for HTTP endpoints) to test TCP reachability.

Next steps / practice

* Run the commands above to map your cluster: list nodes, view interfaces, capture MAC addresses, and confirm listening ports.
* From a worker node, verify you can reach `TCP 6443` on your control plane IP(s).
* If using multiple control-plane nodes, validate etcd peer connectivity on `TCP 2380`.
* Move on to advanced network troubleshooting (CNI plugin checks, service IP routing, and overlay network diagnostics) once these host-level validations are complete.

Links and references

* Kubernetes ports and protocols: [https://kubernetes.io/docs/reference/ports-and-protocols/](https://kubernetes.io/docs/reference/ports-and-protocols/)
* AWS Security Groups: [https://docs.aws.amazon.com/vpc/latest/userguide/VPC\_SecurityGroups.html](https://docs.aws.amazon.com/vpc/latest/userguide/VPC_SecurityGroups.html)
* GCP VPC firewall rules: [https://cloud.google.com/vpc/docs/firewalls](https://cloud.google.com/vpc/docs/firewalls)
* Azure Network Security Groups (NSGs): [https://learn.microsoft.com/azure/virtual-network/network-security-groups-overview](https://learn.microsoft.com/azure/virtual-network/network-security-groups-overview)

Keep this guide as a quick checklist when setting up or troubleshooting cluster networking — it covers the most common causes of connectivity problems and the relevant commands to diagnose them.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/44bc9a9f-319c-40ee-babd-0f7b53a70de7/lesson/3a7f7b48-3cfb-46ee-af8f-1f49af8125d5)
