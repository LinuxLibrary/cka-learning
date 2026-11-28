# Persistent Volume Claims

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Storage/Persistent-Volume-Claims/page.md

> Explains Kubernetes PersistentVolumeClaims, binding to PersistentVolumes, creation, deletion, reclaim policies, and recommending StorageClass and CSI dynamic provisioning

This lesson assumes a PersistentVolume (PV) already exists in the cluster. Here we create a PersistentVolumeClaim (PVC) to request and consume that storage from a Pod.

PersistentVolumes and PersistentVolumeClaims are separate Kubernetes objects with distinct responsibilities:

* Administrators create and manage PersistentVolumes (PV).
* Users create PersistentVolumeClaims (PVC) to request storage.
* Kubernetes binds a PVC to a matching PV based on capacity, access modes, storage class, and other properties.

## How binding works

A PVC is bound to a single PV. During binding, Kubernetes searches for a PV that:

* Has sufficient capacity for the requested storage.
* Supports the requested `accessModes`.
* Matches other requested properties such as `volumeMode` and `storageClass`.

If multiple PVs match, Kubernetes picks one automatically. If you must bind a PVC to a specific PV, use labels on the PV and a selector on the PVC:

PV (metadata.labels) example:

```yaml theme={null}
metadata:
  labels:
    name: my-pv
```

PVC (spec.selector) example:

```yaml theme={null}
spec:
  selector:
    matchLabels:
      name: my-pv
```

![A presentation slide titled "Binding" showing several colorful rounded rectangles labeled "PVC" and "PV" (with small database icons) illustrating persistent volume claim-to-volume bindings. Four buttons at the bottom read "Sufficient Capacity", "Access Modes", "Volume Modes", and "Storage Class."](https://mintcdn.com/kodekloud-c4ac6d9a/tjRpKfuaPvPcAVKO/images/Certified-Kubernetes-Administrator-CKA/Storage/Persistent-Volume-Claims/pvc-pv-binding-slide.jpg?fit=max\&auto=format\&n=tjRpKfuaPvPcAVKO\&q=85\&s=4a8fda9059488281e5b65e4ad5fac89b)

Kubernetes will bind a smaller claim to a larger PV if all other criteria match and there are no better-fitting PVs. There is a strict one-to-one relationship between a bound PVC and a PV — remaining capacity on a PV is not shared with other claims.

If no suitable PV exists, the PVC remains in the `Pending` state until a matching PV is created or dynamically provisioned.

## Creating a PersistentVolumeClaim

Steps to create a PVC:

1. Create a new YAML file for the PVC.
2. Set `apiVersion: v1` and `kind: PersistentVolumeClaim`.
3. Provide `metadata.name` (for example `myclaim`).
4. Under `spec`, set `accessModes` and `resources.requests.storage`.

Example PVC definition (`pvc-definition.yaml`):

```yaml theme={null}
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: myclaim
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 500Mi
```

Create the PVC and inspect it:

```bash theme={null}
kubectl create -f pvc-definition.yaml
kubectl get pvc
# or target the claim directly:
kubectl get pvc myclaim
```

If a matching PV exists (for example, a PV with `1Gi` and `ReadWriteOnce`), Kubernetes will bind the PVC to that PV even though the PV is larger than the requested `500Mi`.

Example PV definition (previously created as `pv-definition.yaml`):

```yaml theme={null}
apiVersion: v1
kind: PersistentVolume
metadata:
  name: pv-vol1
spec:
  capacity:
    storage: 1Gi
  accessModes:
    - ReadWriteOnce
  persistentVolumeReclaimPolicy: Retain
  awsElasticBlockStore:
    volumeID: "<volume-id>"
    fsType: ext4
```

Note: `persistentVolumeReclaimPolicy` is set on the PV (not the PVC) and controls what happens to the PV after its bound PVC is deleted.

Also note: The `awsElasticBlockStore` example above is an in-tree volume plugin example. Many in-tree cloud plugins have been superseded by CSI drivers and dynamic provisioning through StorageClasses. Prefer CSI-backed volumes or dynamically provisioned PVs when possible.

After binding, confirm status:

```bash theme={null}
kubectl get pv
kubectl get pvc
```

## Deleting a PVC and reclaim policy behavior

To delete a claim:

```bash theme={null}
kubectl delete pvc myclaim
```

What happens to the underlying PV depends on its `persistentVolumeReclaimPolicy`. Common policies:

| Reclaim Policy | What happens | Notes |
| - | -: | - |
| `Retain` | PV object and the underlying storage remain; PV is not automatically available for new claims. | Manual administrator intervention is required to reuse or delete the volume. This is the safe default for many static PVs. |
| `Delete` | The underlying storage (cloud volume or provisioned resource) is deleted when the PVC is deleted. | Supported when the PV was dynamically provisioned and the provisioner supports deletion (e.g., via CSI). |
| `Recycle` | Attempted simple file-level scrub (deprecated). | Deprecated — did not provide secure/portable cleanup across volume types. |

Recycle is deprecated. Use dynamic provisioning with StorageClasses and CSI drivers for provider-supported lifecycle and cleanup operations instead of relying on the old recycle behavior.

### Why `recycle` was deprecated

* The old recycler performed a best-effort file delete and could not guarantee secure erasure.
* It did not handle snapshots, provider metadata, or encrypted volumes correctly.
* It worked only for some in-tree volume plugins.
* Proper cleanup typically requires unmount/detach, filesystem reformat, snapshot handling, or provider-level deletes — operations the recycler did not perform reliably.

## Recommended modern approach

Use StorageClasses and CSI drivers for dynamic provisioning and lifecycle management:

* StorageClasses let Kubernetes dynamically create PVs with specified parameters.
* CSI drivers (or cloud provisioners) handle creation, deletion, and advanced lifecycle operations such as snapshots, encryption, and resizing.
* Dynamic provisioning avoids manual PV creation and reduces administrative overhead.

## Quick reference & next steps

* Use a selector if you must bind a PVC to a specific PV by label.
* Prefer dynamic provisioning via StorageClass + CSI for cloud or production workloads.
* Inspect `kubectl get pv,pvc` and `kubectl describe pv <name>` / `kubectl describe pvc <name>` when troubleshooting binding problems.

Links and references

* [Kubernetes Persistent Volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/)
* [Kubernetes Storage Classes](https://kubernetes.io/docs/concepts/storage/storage-classes/)
* [Container Storage Interface (CSI) Overview](https://kubernetes-csi.github.io/docs/)

That's it for this lesson. Practice creating, binding, and deleting PVCs and PVs in a test cluster to become familiar with lifecycle behavior and troubleshooting.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/883f0aa9-3aa9-45a6-bd26-3a87ded1e00e/lesson/21cb2898-344d-4a35-a834-0682358f6c3a)
