# Persistent Volumes

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Storage/Persistent-Volumes/page.md

> Explains Kubernetes PersistentVolumes, PersistentVolumeClaims and StorageClasses for provisioning and managing cluster-scoped persistent storage, access modes, binding, and production best practices.

This lesson builds on the basic concept of volumes and explains how Kubernetes provides cluster-scoped storage that can outlive individual Pods.

When you declare volumes directly inside a Pod spec, the storage configuration (volume type, IDs, filesystem, etc.) is embedded in each Pod manifest:

```yaml theme={null}
volumes:
- name: data-volume
  awsElasticBlockStore:
    volumeID: <volume-id>
    fsType: ext4
```

In small examples this works, but in larger clusters this approach is hard to manage: every Pod author must know and repeat the storage configuration, and any change to the storage backend requires updating many manifests.

PersistentVolumes (PVs) solve this by enabling central storage management at the cluster level. An administrator provisions a pool of storage as PVs (or enables dynamic provisioning via a StorageClass). Users request storage by creating PersistentVolumeClaims (PVCs). The Kubernetes control plane will bind PVCs to matching PVs based on capacity, access modes, and other constraints.

![A diagram titled "Persistent Volume" illustrating a PVC block on the left connected to a row of pods, with multiple circular "data-volume" icons above representing storage volumes. The graphic visualizes how persistent volumes are attached to containers/pods.](https://mintcdn.com/kodekloud-c4ac6d9a/tjRpKfuaPvPcAVKO/images/Certified-Kubernetes-Administrator-CKA/Storage/Persistent-Volumes/persistent-volume-pvc-pods-diagram.jpg?fit=max\&auto=format\&n=tjRpKfuaPvPcAVKO\&q=85\&s=959bf100c7142790ca494077d218b995)

Key concepts at a glance:

* PersistentVolume (PV): a cluster-scoped resource representing a piece of storage.
* PersistentVolumeClaim (PVC): a user request for storage that gets bound to a PV.
* StorageClass: optional resource to enable dynamic provisioning of PVs.
* Binding: the process that matches PVCs to available PVs based on size, access mode, and selectors.

Access modes determine how a volume can be mounted by Pods. Common modes include `ReadWriteOnce`, `ReadOnlyMany`, and `ReadWriteMany`. See the table below for concise descriptions and typical use cases.

| Access Mode | Description | Typical use case |
| - | - | - |
| `ReadWriteOnce` | Mounted as read-write by a single node | Block storage (AWS EBS, GCE PD) used by one Pod at a time per node |
| `ReadOnlyMany` | Mounted read-only by many nodes | Shared read-only content (e.g., shared config or static data) |
| `ReadWriteMany` | Mounted read-write by many nodes | Networked file systems (NFS, some CSI plugins) for shared writable access |

Let’s create a simple PV manifest to see the structure. This example uses `hostPath` for demonstration:

```yaml theme={null}
apiVersion: v1
kind: PersistentVolume
metadata:
  name: pv-vol1
spec:
  accessModes:
    - ReadWriteOnce
  capacity:
    storage: 1Gi
  hostPath:
    path: /tmp/data
```

Important notes about `hostPath`:

`hostPath` mounts storage from the node's local filesystem. It's useful for local development or single-node clusters. For production, use a networked or cloud-backed volume type (for example, AWS EBS, GCE Persistent Disk, NFS, or a CSI-backed driver configured via a `StorageClass`).

For safety in production environments:

Do not use `hostPath` in multi-node or production clusters—data will not be portable between nodes and can be lost if the Pod is rescheduled to a different node. Use a networked volume or a CSI driver for durability and portability.

Create the PV from a file (for example `pv-definition.yaml`) with kubectl:

```bash theme={null}
kubectl create -f pv-definition.yaml
```

List PVs in the cluster:

```bash theme={null}
kubectl get persistentvolumes
# or the shorthand
kubectl get pv
```

Common PV provisioning approaches:

| Provisioning type | Description | Typical plugins/examples |
| - | - | - |
| Static provisioning | Admin creates PV objects that map to existing storage | `hostPath`, pre-provisioned NFS, cloud volumes (manually created EBS/GCE PD) |
| Dynamic provisioning | Kubernetes creates PVs on demand via a `StorageClass` | CSI drivers, `kubernetes.io/aws-ebs`, `kubernetes.io/gce-pd` (prefer CSI drivers) |

Next steps

* Create a PersistentVolumeClaim (PVC) to request storage from the cluster pool.
* Observe the PV/PVC binding process and how Pods mount the resulting volume.
* Consider using a `StorageClass` and a CSI driver for dynamic provisioning in production.

References

* [Kubernetes Persistent Volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/)
* [Storage Classes](https://kubernetes.io/docs/concepts/storage/storage-classes/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/883f0aa9-3aa9-45a6-bd26-3a87ded1e00e/lesson/361e35e6-8b34-489b-a839-f094545ba32e)
