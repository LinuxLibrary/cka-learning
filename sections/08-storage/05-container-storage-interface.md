# Container Storage Interface

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Storage/Container-Storage-Interface/page.md

> Explains the Container Storage Interface standard that enables vendor-neutral, pluggable storage drivers for container orchestrators, defining gRPC RPCs for provisioning, attaching, mounting, and lifecycle management.

The Container Storage Interface (CSI) standardizes how container orchestrators (like Kubernetes) interact with external storage systems. CSI decouples storage plugins from the core orchestrator code so vendors can write a single driver that works across multiple platforms.

Originally, Kubernetes embedded Docker-specific runtime logic in the kubelet. As alternative runtimes such as rkt, containerd, and CRI-O became widely used, Kubernetes introduced the Container Runtime Interface (CRI) to provide a stable, pluggable runtime API.

![A presentation slide titled "Container Runtime Interface" showing the Kubernetes logo in a large rounded box on the right and three runtime logos (rkt, containerd, cri-o) on the left with a vertical "CRI" label between them. The slide has a dark blue background.](https://mintcdn.com/kodekloud-c4ac6d9a/tjRpKfuaPvPcAVKO/images/Certified-Kubernetes-Administrator-CKA/Storage/Container-Storage-Interface/container-runtime-interface-kubernetes-cri.jpg?fit=max\&auto=format\&n=tjRpKfuaPvPcAVKO\&q=85\&s=85ef4a0631feb62f7c6912ede0ecb410)

Likewise, Kubernetes adopted the Container Network Interface (CNI) to enable pluggable networking solutions. Network vendors implement the CNI spec so their plugins (Calico, Flannel, Cilium, etc.) integrate with Kubernetes without changing its core.

![A diagram titled "Container Network Interface" with a Kubernetes logo in the center. On the left are container runtimes (rkt, containerd, cri-o) labeled under CRI, and along the bottom are CNI plugins like Project Calico, Flannel, and Cilium.](https://mintcdn.com/kodekloud-c4ac6d9a/tjRpKfuaPvPcAVKO/images/Certified-Kubernetes-Administrator-CKA/Storage/Container-Storage-Interface/container-network-interface-kubernetes-cri-cni.jpg?fit=max\&auto=format\&n=tjRpKfuaPvPcAVKO\&q=85\&s=7f235be9177010b3be0ed61185599309)

CSI follows the same pluggable pattern for storage. It defines a vendor-neutral RPC (gRPC) API that orchestrators call and that CSI drivers implement. Because CSI is not Kubernetes-specific, a single driver implementation can support Kubernetes, Cloud Foundry, Mesos, and other orchestrators that implement the CSI spec.

![A diagram titled "Container Storage Interface" with the Kubernetes logo in the center. It shows CRI (rkt, containerd, cri-o) on the left, CSI storage drivers (Portworx, Amazon EBS, Managed Disk, Dell EMC, GlusterFS) on the right, and CNI network plugins (Calico, Flannel, Cilium) along the bottom.](https://mintcdn.com/kodekloud-c4ac6d9a/iXPD-mlT91ZNL1uK/images/Certified-Kubernetes-Administrator-CKA/Storage/Container-Storage-Interface/container-storage-interface-kubernetes-csi-diagram.jpg?fit=max\&auto=format\&n=iXPD-mlT91ZNL1uK\&q=85\&s=586044fb08a700f9349036a38fd2662d)

Common CSI drivers available from storage vendors include Portworx, Amazon EBS, Azure Disk, Dell EMC, NetApp, Pure Storage, HPE, Nutanix, and many others. Because CSI is an open spec, vendors can expose the same capabilities across multiple orchestration platforms.

CSI is a vendor-neutral specification. Implementing the CSI API lets a storage vendor support multiple orchestrators with a single driver implementation.

## CSI RPCs and the Volume Lifecycle

The CSI specification defines two logical groups of RPCs: controller-side (cluster-level) and node-side (per-node) calls. The orchestrator (for example, Kubernetes) invokes these RPCs to provision, attach, mount, and delete volumes.

Key controller RPCs:

* `CreateVolume` — provision a new backend volume
* `DeleteVolume` — remove a backend volume
* `ControllerPublishVolume` — controller-side attach (if the backend requires it)
* `ControllerUnpublishVolume` — controller-side detach

Key node RPCs:

* `NodeStageVolume` — prepare a volume on the node (optional staging mount)
* `NodePublishVolume` — make the staged volume available to the container (bind-mount, mount)
* `NodeUnpublishVolume` — unmount from container path
* `NodeUnstageVolume` — undo staging on the node (if staged)

Table: Common CSI RPCs and their responsibilities

| RPC | Scope | Purpose |
| - | - | - |
| `CreateVolume` | Controller | Provision storage on the backend (capacity, parameters, volume name) |
| `DeleteVolume` | Controller | Delete the backend volume |
| `ControllerPublishVolume` | Controller | Attach the volume to a specific node (controller-side attach) |
| `ControllerUnpublishVolume` | Controller | Detach the volume from a node |
| `NodeStageVolume` | Node | Perform node-level setup (format, mount to a staging path) |
| `NodePublishVolume` | Node | Bind or mount the staged volume into the Pod's filesystem |
| `NodeUnpublishVolume` | Node | Unmount from the Pod's path |
| `NodeUnstageVolume` | Node | Cleanup staging (unmount, remove temp dirs) |

Typical call sequence when a Pod requests a PersistentVolume (simplified):

1. If dynamic provisioning is needed: orchestrator calls `CreateVolume`.
2. If attach is required by the backend: `ControllerPublishVolume`.
3. On the target node: `NodeStageVolume` (optional).
4. On the target node: `NodePublishVolume`.
5. When Pod terminates or PVC deleted: `NodeUnpublishVolume`, `NodeUnstageVolume`, `ControllerUnpublishVolume`, `DeleteVolume` (depending on reclaim policy).

![A dark-themed diagram of the Container Storage Interface (CSI) showing orchestration platforms (Kubernetes, Cloud Foundry, Mesos) on the left, storage providers (Portworx, Amazon EBS, Dell EMC, GlusterFS, etc.) on the right, and RPC controller calls (CreateVolume, DeleteVolume, ControllerPublishVolume) in the center. Checklist items on each side list expected "SHOULD" behaviors for provisioning, deleting, and attaching volumes.](https://mintcdn.com/kodekloud-c4ac6d9a/tjRpKfuaPvPcAVKO/images/Certified-Kubernetes-Administrator-CKA/Storage/Container-Storage-Interface/csi-controller-rpc-orchestrators-storage-providers.jpg?fit=max\&auto=format\&n=tjRpKfuaPvPcAVKO\&q=85\&s=025a164119e407d01490b547fde47a5b)

## Interoperability and Specifications

The CSI spec defines the exact RPC signatures, expected responses, error codes, and versioning rules to ensure reliable interoperability between orchestrators and drivers. For full details—including gRPC method definitions and capabilities—see the official CSI repository:

* CSI specification on GitHub: [https://github.com/container-storage-interface/spec](https://github.com/container-storage-interface/spec)

Further reading and references:

* Kubernetes CRI: [https://kubernetes.io/docs/concepts/architecture/cri/](https://kubernetes.io/docs/concepts/architecture/cri/)
* Container Network Interface (CNI): [https://github.com/containernetworking/cni](https://github.com/containernetworking/cni)
* CSI project and implementations: [https://kubernetes-csi.github.io/](https://kubernetes-csi.github.io/) (community resources)

That covers the high-level overview of the Container Storage Interface and how it fits into the cloud-native storage ecosystem.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/883f0aa9-3aa9-45a6-bd26-3a87ded1e00e/lesson/ac655f21-6c54-469d-aa97-7d196eb148e0)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/883f0aa9-3aa9-45a6-bd26-3a87ded1e00e/lesson/f711c390-dd53-4b84-a928-cf9b952eb47e)
