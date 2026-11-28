# Lab Solution Explore CNI optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Networking/Lab-Solution-Explore-CNI-optional/page.md

> Guide to inspecting kubelet and CNI setup to find the container runtime endpoint, CNI binary path, missing plugins, and configured plugins flannel and portmap.

In this lesson we inspect the kubelet process to discover the container runtime endpoint, locate the installed CNI plugin binaries, identify any missing plugins from the available list, and determine which CNI plugin(s) the cluster is configured to invoke to implement pod networking.

## 1) Inspect the kubelet service to find the container runtime endpoint

Show the kubelet process line and filter for the container runtime flag:

```bash theme={null}
ps aux | grep -i kubelet | grep container-runtime
```

Example output (trimmed to the relevant kubelet process line):

```bash theme={null}
root 4312 0.0 0.0 3865156 98512 ? Ssl 01:05 0:09 /usr/bin/kubelet --bootstrap-kubeconfig=/etc/kubernetes/bootstrap-kubelet.conf --kubeconfig=/etc/kubernetes/kubelet.conf --config=/var/lib/kubelet/config.yaml --container-runtime-endpoint=unix:///var/run/containerd/containerd.sock --pod-infra-container-image=registry.k8s.io/pause:3.9
```

Answer:

* The container runtime endpoint configured for this cluster is:
  `unix:///var/run/containerd/containerd.sock`

You can also inspect the kubelet systemd unit or the kubelet config file (`/var/lib/kubelet/config.yaml`) to confirm the `container-runtime-endpoint` value.

***

## 2) Path containing CNI plugin binaries

CNI plugin binaries are typically stored in `/opt/cni/bin`. List the directory to view the installed plugin binaries:

```bash theme={null}
ls /opt/cni/bin
```

Example output:

```bash theme={null}
bandwidth  dhcp       firewall    host-device  ipvlan   macvlan  ptp    static  vlan
bridge      dummy      flannel     host-local   loopback portmap  sbr    tuning  vrf
```

Answer:

* The path configured for CNI plugin binaries is:
  `/opt/cni/bin`

***

## 3) Identify which plugin from the list is not available

From the `/opt/cni/bin` listing above, many common plugins are present such as `bridge`, `flannel`, `portmap`, and `vlan`. The plugin named `cisco` is not present in the listing.

Answer:

* The plugin that is not available on the host is: `cisco`

If a plugin referenced in your network configuration conflist is missing from `/opt/cni/bin`, pod networking may fail. Ensure required binaries are installed and have executable permissions.

***

## 4) Determine which CNI plugin is configured for the cluster

Check the CNI network configuration directory:

```bash theme={null}
ls /etc/cni/net.d/
```

Example output:

```bash theme={null}
10-flannel.conflist
```

View the configured conflist:

```bash theme={null}
cat /etc/cni/net.d/10-flannel.conflist
```

Contents (JSON):

```json theme={null}
{
  "name": "cbr0",
  "cniVersion": "0.3.1",
  "plugins": [
    {
      "type": "flannel",
      "delegate": {
        "hairpinMode": true,
        "isDefaultGateway": true
      }
    },
    {
      "type": "portmap",
      "capabilities": {
        "portMappings": true
      }
    }
  ]
}
```

Answer:

* The CNI plugin configured for this Kubernetes cluster is `flannel`. The conflist also includes the `portmap` plugin to support port mappings.

Which binary executable(s) will be invoked to set up the pod network?

* When a pod sandbox is created, the container runtime (via the kubelet and CRI) will invoke the CNI plugin binaries listed in the conflist, in order. For this conflist the runtime will execute:
  * `/opt/cni/bin/flannel`
  * then `/opt/cni/bin/portmap` (to handle container port mappings)

These binaries correspond directly to the `"type"` entries in the conflist and must be present in `/opt/cni/bin` for CNI setup to succeed.

***

## Quick summary

| Item | Value |
| - | - |
| Container runtime endpoint | `unix:///var/run/containerd/containerd.sock` |
| CNI plugin binary path | `/opt/cni/bin` |
| Missing plugin (from listing) | `cisco` |
| Configured CNI conflist | `/etc/cni/net.d/10-flannel.conflist` |
| Plugins invoked for pod networking | `/opt/cni/bin/flannel`, `/opt/cni/bin/portmap` |

## Links and references

* [kubelet reference — Kubernetes documentation](https://kubernetes.io/docs/reference/command-line-tools-reference/kubelet/)
* [Container Network Interface (CNI) specification](https://github.com/containernetworking/cni/blob/main/SPEC.md)
* [Flannel GitHub repository](https://github.com/flannel-io/flannel)
* [ContainerD project](https://containerd.io/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/44bc9a9f-319c-40ee-babd-0f7b53a70de7/lesson/e407aade-4765-44a3-a873-e44b25b5864d)
