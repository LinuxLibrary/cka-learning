# Docker Storage Introduction

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Storage/Docker-Storage-Introduction/page.md

> Explains Docker storage drivers and volume plugins and how they relate to Kubernetes PV PVC and CSI for managing persistent container storage.

In this lesson we'll cover the storage fundamentals you need to run stateful workloads with containers and Kubernetes. Understanding Docker storage concepts first makes it much easier to follow how Kubernetes extends those ideas with the Container Storage Interface (CSI), PersistentVolumes (PV), and PersistentVolumeClaims (PVC).

Two core concepts define storage for containers:

* Storage drivers — implement how a container's writable layer and image layers are managed on the host filesystem (examples: overlay2, aufs, devicemapper). Storage drivers operate at the container runtime level and determine how container filesystem changes are isolated and persisted on the host.
* Volume driver plugins — provide integration with external or specialized storage backends (examples: NFS, cloud block storage, third-party plugins). Volume drivers enable containers to use persistent storage that outlives the container process and can be shared, mounted, or managed by external systems.

We focus on Docker storage drivers here as a foundation. If you already completed the [Docker Training Course for the Absolute Beginner](https://learn.kodekloud.com/user/courses/docker-training-course-for-the-absolute-beginner), you may want to skip this section; otherwise, this will help you later when learning Kubernetes storage patterns such as CSI, PV, and PVC.

![A dark presentation slide titled "Docker Storage" showing two rounded boxes labeled "Storage Drivers" (left) and "Volume Drivers" (right).](https://mintcdn.com/kodekloud-c4ac6d9a/tjRpKfuaPvPcAVKO/images/Certified-Kubernetes-Administrator-CKA/Storage/Docker-Storage-Introduction/docker-storage-drivers-volume-drivers.jpg?fit=max\&auto=format\&n=tjRpKfuaPvPcAVKO\&q=85\&s=f3c9c0c6ccbc2fee3a3f7affa6010221)

If you already know Docker's storage drivers and volume plugins, you can skip this lesson. Otherwise, continue — understanding these concepts will make Kubernetes storage much clearer.

## How storage drivers and volume plugins differ

* Storage drivers (runtime-level) manage the container image layers and the container's writable layer. They determine copy-on-write behavior, layer merging, and how changed files are stored on the host.
* Volume plugins (external backends) expose persistent mounts to containers and let you attach storage that survives container restarts, can be shared between containers, or implemented by remote systems.

Key examples:

* Storage drivers: overlay2, aufs, devicemapper
* Volume plugins/backends: NFS, Amazon EBS, Google Persistent Disk, GlusterFS

## Quick comparison

| Concern | Storage Drivers (runtime) | Volume Plugins (external) |
| - | - | - |
| Purpose | Manage image & writable container layers on host | Provide persistent, shareable mounts from external storage |
| Examples | `overlay2`, `aufs`, `devicemapper` | `NFS`, cloud block storage (EBS/GPD), third-party drivers |
| Scope | Per-host, container runtime behavior | Cluster or host-level persistent storage, shareable |
| Lifespan | Tied to images/containers on host | Outlives containers and can be attached/detached |

## Inspecting Docker storage on a host

To see which storage driver Docker is using:

* Run:

```bash theme={null}
docker info
```

* Or to print only the storage driver:

```bash theme={null}
docker info --format '{{json .Driver}}'
```

(Use the above command to parse the `Driver` field programmatically.)

## Why this matters for Kubernetes

Kubernetes separates concerns further:

* Container runtimes still use storage drivers to manage image and writable layers on nodes.
* Kubernetes uses PersistentVolumes (PV) and PersistentVolumeClaims (PVC) to provide portable, declarative, and managed storage for workloads.
* The Container Storage Interface (CSI) standardizes plugin development so external storage can be used consistently across container orchestrators.

If you understand how Docker storage drivers isolate and persist changes, it becomes straightforward to map those behaviors to Kubernetes PV/PVC semantics and CSI-based storage drivers.

## Further reading and references

* [Kubernetes: Persistent Volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/)
* [Kubernetes: Container Storage Interface (CSI)](https://kubernetes.io/docs/concepts/storage/volume-plugin-deprecated/#csi)
* [Docker Storage Drivers](https://docs.docker.com/storage/storagedriver/)

Next, we'll dive into how Kubernetes uses these abstractions and how CSI plugins connect cluster workloads to persistent storage backends.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/883f0aa9-3aa9-45a6-bd26-3a87ded1e00e/lesson/84190679-209c-4424-ae9f-cb85dbe95766)
