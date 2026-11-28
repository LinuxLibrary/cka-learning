# ipam

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Networking/ipam/page.md

> Explains Kubernetes Pod IP address management, how CNI plugins allocate and store IPs, typical flows, storage patterns, and best practices recommending host-local IPAM

Hello, and welcome to this lesson.

In this article we cover IP Address Management (IPAM) in Kubernetes: how Pod IPs are allocated, where allocation state is kept, and who ensures there are no duplicate IPs. This is focused on Pod/network IPs, not the node host addresses.

## Scope

* This article does not cover the IP addresses assigned to cluster nodes (those are usually managed by your cloud provider, DHCP, or other infrastructure tooling).
* We focus on how the per-node virtual bridge networks receive subnets, how Pods obtain IPs, where that allocation state lives, and who prevents duplicates.

## Who is responsible?

CNI (Container Network Interface) defines the standard: the CNI plugin (the network implementation) is responsible for assigning IPs to containers (Pods). The plugin must allocate IPs and ensure uniqueness.

CNI plugins are responsible for Pod IP allocation. Kubernetes itself does not perform the actual IP assignment — the active CNI plugin does.

![An infographic about the Container Network Interface (CNI) showing plugin responsibilities. To the right is a network diagram of three nodes, each with a bridge (v-net-0) assigning pod IPs in the 10.244.x.x ranges and a shared LAN (192.168.1.0).](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Networking/ipam/cni-plugin-bridge-podips-10244-lan192168.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=e897dc1388784b69c03513172177b63c)

## Typical CNI IPAM flow (simple plugin)

In a minimal CNI implementation, IP allocation happens during the ADD lifecycle. The simplified flow:

* ADD
  * Create a veth pair on the host and move the container side into the container network namespace
  * Assign the IP address inside the container netns
  * Add any required routes (default gateway, host routes)
  * Bring interfaces up
* DEL
  * Remove the veth and clean up the allocated IP

Example pseudocode for a simple script-style CNI plugin:

```bash theme={null}
# ADD)
# - create veth pair
# - attach peer to container netns
# - assign IP address in container netns
# - add routes (if any)
# Example commands:
ip link add veth0 type veth peer name cni0
ip link set veth0 up
ip netns exec <container-netns> ip link set cni0 up
ip netns exec <container-netns> ip addr add <IP>/<CIDR> dev cni0
ip netns exec <container-netns> ip route add default via <GATEWAY>

# DEL)
# - delete veth pair and cleanup
ip link del veth0
```

## Where to store allocation state?

Kubernetes does not mandate how a plugin must store IP allocation state. The only requirement is that the plugin must not hand out duplicate IPs. Common approaches:

* Local per-host storage (e.g., a file or a small local datastore). The plugin reads/updates this during ADD and DEL.
* Centralized allocator (external service) which tracks all allocations and answers allocation/free requests.
* Use a standard IPAM plugin (recommended) so you don't need to re-implement allocation/persistence logic.

Table: Common IPAM storage patterns

| Pattern | Use case | Example |
| - | - | - |
| Local per-host | Simple clusters, plugin-local allocations | `host-local` IPAM (stores state on the node) |
| Central allocator | Multi-node/global allocation consistency | External IPAM service with API |
| Standard plugin | Reuse battle-tested allocator logic | Invoke `host-local` or other ipam plugin from your CNI |

CNI provides standard IPAM plugins so you don't have to implement allocation from scratch. A popular choice for local per-host allocation is the host-local IPAM plugin.

* host-local IPAM: [https://github.com/containernetworking/plugins/tree/main/plugins/ipam/host-local](https://github.com/containernetworking/plugins/tree/main/plugins/ipam/host-local)

Using a standard IPAM simplifies your plugin: you call the IPAM plugin to obtain a free IP, then configure the container interface with that IP.

Example plugin pseudocode that delegates to host-local:

```python theme={null}
# Read CNI config (JSON) from stdin or file to discover ipam type and config
# If ipam.type == "host-local", invoke the host-local binary with the same CNI stdin
# Example:
# result contains allocated IP, gateway, routes etc:
# Configure the container network namespace
# ip netns exec <container-netns> ip addr add <ip>/<mask> dev <ifname>
# On DEL, call the ipam plugin to free the IP:
# run_ipam_plugin("host-local", cni_input_json_for_del)
```

## CNI configuration: the ipam section

CNI network configuration (typically under `/etc/cni/net.d/`) contains an `ipam` block. Your CNI plugin should parse this block to determine which IPAM implementation to call and what parameters (subnet, routes, ranges) to pass.

Example CNI file that uses `host-local` IPAM:

```json theme={null}
$ cat /etc/cni/net.d/net-script.conf
{
  "cniVersion": "0.2.0",
  "name": "mynet",
  "type": "net-script",
  "bridge": "cni0",
  "isGateway": true,
  "ipMasq": true,
  "ipam": {
    "type": "host-local",
    "subnet": "10.244.0.0/16",
    "routes": [
      { "dst": "0.0.0.0/0" }
    ]
  }
}
```

Notes:

* Parse the `ipam.type` field to decide which IPAM plugin to invoke.
* Pass the full CNI input JSON to the IPAM plugin (so it has tenant/pod info and the same config).
* The IPAM plugin returns an allocation result (IP + gateway + routes) in JSON; use it to configure the container.

## How your plugin should use IPAM

* Parse the CNI config to discover `ipam.type` and parameters.
* If `type` is `host-local` (or another known plugin), invoke that plugin/binary with the same CNI input to obtain a free IP.
* Configure the container namespace with the returned IP, gateway, and any routes.
* On DEL, call the IPAM plugin to release the IP and clean up local state.

If you implement local allocation logic, be careful about concurrency and persistence. Ensure atomic allocation and durable state to avoid IP duplication after crashes or restarts.

## Best practices

* Prefer standard, well-tested IPAM plugins (like `host-local`) unless you have specific needs.
* If you implement your own allocator:
  * Use locks or atomic operations for concurrent allocations.
  * Persist allocation state to survive restarts.
  * Reconcile state periodically to detect leaks.
* Understand whether your network model requires per-host subnets (e.g., Flannel host-gw) or a cluster-wide allocator.

## Quick summary table

| Question | Short answer |
| - | - |
| Who assigns Pod IPs? | The active CNI plugin |
| Where is allocation state stored? | Depends on plugin: local node store or external allocator |
| Recommended approach | Use a standard IPAM plugin (e.g., `host-local`) |
| Where to configure IPAM? | In the CNI config (`/etc/cni/net.d/*.conf`) under `ipam` |

## Closing

You can either:

* Implement IP allocation directly in your plugin (requires careful concurrency and persistence handling), or
* Delegate allocation to a standard IPAM plugin like `host-local` (recommended for simplicity and reliability).

Try hands-on practice: install a CNI plugin that uses host-local IPAM and observe ADD/DEL lifecycle logs to see allocations and releases in action.

## Links and references

* [CNI project - Container Network Interface](https://github.com/containernetworking/cni)
* host-local IPAM: [https://github.com/containernetworking/plugins/tree/main/plugins/ipam/host-local](https://github.com/containernetworking/plugins/tree/main/plugins/ipam/host-local)
* [Kubernetes Networking Concepts](https://kubernetes.io/docs/concepts/cluster-administration/networking/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/44bc9a9f-319c-40ee-babd-0f7b53a70de7/lesson/35de6ad0-5403-4fbe-b3e7-a2126c033abf)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/44bc9a9f-319c-40ee-babd-0f7b53a70de7/lesson/1137c9ea-52ae-457f-8273-2a2ba1d12653)
