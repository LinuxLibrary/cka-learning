# Lab Solution Storage Class

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Storage/Lab-Solution-Storage-Class/page.md

> Explains Kubernetes StorageClass, PersistentVolume, and PersistentVolumeClaim behavior, emphasizing WaitForFirstConsumer delayed binding, dynamic versus no-provisioner static provisioning, and triggering binding via a Pod

This lab reviews Kubernetes StorageClass, PersistentVolume (PV), and PersistentVolumeClaim (PVC) behaviors—especially how `volumeBindingMode` affects when a PVC is bound. We'll inspect StorageClasses, identify which support dynamic provisioning, create a PVC that remains pending due to delayed binding, create a Pod to trigger binding, and then create a `no-provisioner` StorageClass with delayed binding.

Keywords: Kubernetes StorageClass, PersistentVolume, PersistentVolumeClaim, WaitForFirstConsumer, dynamic provisioning, no-provisioner.

## 1) How many StorageClasses exist in the cluster?

Check the cluster's StorageClasses:

```bash theme={null}
controlplane ~ ➜ kubectl get storageclass
NAME                    PROVISIONER                    RECLAIMPOLICY   VOLUMEBINDINGMODE       ALLOWVOLUMEEXPANSION   AGE
local-path (default)    rancher.io/local-path          Delete          WaitForFirstConsumer    false                  15m
```

You can use the short alias:

```bash theme={null}
controlplane ~ ➜ kubectl get sc
NAME                    PROVISIONER                    RECLAIMPOLICY   VOLUMEBINDINGMODE       ALLOWVOLUMEEXPANSION   AGE
local-path (default)    rancher.io/local-path          Delete          WaitForFirstConsumer    false                  15m
```

At this point the cluster has one StorageClass: `local-path`.

## 2) Which StorageClass does not support dynamic provisioning?

After creating more StorageClasses, list them again:

```bash theme={null}
controlplane ~ ➜ kubectl get sc
NAME                          PROVISIONER                      RECLAIMPOLICY   VOLUMEBINDINGMODE       ALLOWVOLUMEEXPANSION   AGE
local-path (default)          rancher.io/local-path            Delete          WaitForFirstConsumer    false                  15m
local-storage                 kubernetes.io/no-provisioner     Delete          WaitForFirstConsumer    false                  6s
portworx-io-priority-high     kubernetes.io/portworx-volume    Delete          Immediate               false                  6s
```

The `kubernetes.io/no-provisioner` provisioner indicates a StorageClass that does **not** support dynamic provisioning. In this example, `local-storage` is configured for static provisioning—meaning PVs must be pre-provisioned.

StorageClass quick reference:

| StorageClass name | Provisioner | volumeBindingMode | Notes |
| - | - | - | - |
| `local-path` (default) | `rancher.io/local-path` | `WaitForFirstConsumer` | Typical dynamic local-path provisioner |
| `local-storage` | `kubernetes.io/no-provisioner` | `WaitForFirstConsumer` | No dynamic provisioning (static PVs expected) |
| `portworx-io-priority-high` | `kubernetes.io/portworx-volume` | `Immediate` | Third-party dynamic provisioner (Portworx) |

## 3) What is the volumeBindingMode used for the `local-storage` StorageClass?

From the output above, `local-storage` has:

* `VOLUMEBINDINGMODE`: `WaitForFirstConsumer`

Meaning: binding (and provisioning when applicable) is delayed until a Pod that consumes the PVC is scheduled. This ensures the PV is bound on a node where the Pod can actually run and access the storage.

## 4) What is the provisioner for `portworx-io-priority-high`?

From the same output:

* `PROVISIONER` for `portworx-io-priority-high` is `kubernetes.io/portworx-volume`.

This indicates Portworx is responsible for dynamic provisioning for that StorageClass.

## 5) Is there a PVC consuming the PV named `local-pv`?

Inspect PVs and PVCs:

```bash theme={null}
controlplane ~ ➜ kubectl get pv
NAME        CAPACITY   ACCESS MODES   RECLAIM POLICY   STATUS      CLAIM   STORAGECLASS    AGE
local-pv    500Mi      RWO            Retain           Available           local-storage    110s

controlplane ~ ➜ kubectl get pvc
No resources found in default namespace.
```

No PVCs are claiming `local-pv` at this time; `local-pv` is `Available`.

## 6) Create a PersistentVolumeClaim named `local-pvc` that should bind to `local-pv`

To bind a PVC to an existing PV you must match capacity, access modes, and `storageClassName`. Create `pvc.yaml`:

```yaml theme={null}
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: local-pvc
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 500Mi
  storageClassName: local-storage
```

Create the PVC:

```bash theme={null}
controlplane ~ ➜ kubectl create -f pvc.yaml
persistentvolumeclaim/local-pvc created
```

Check PVC status:

```bash theme={null}
controlplane ~ ➜ kubectl get pvc
NAME        STATUS    VOLUME   CAPACITY   ACCESS MODES   STORAGECLASS    AGE
local-pvc   Pending             <none>                   local-storage   4s
```

The PVC is `Pending`. Describe it to see why:

```bash theme={null}
controlplane ~ ➜ kubectl describe pvc local-pvc
Name:          local-pvc
Namespace:     default
StorageClass:  local-storage
Status:        Pending
Volume:
Labels:        <none>
Annotations:   <none>
Finalizers:    [kubernetes.io/pvc-protection]
Capacity:
Access Modes:
VolumeMode:    Filesystem
Used By:       <none>
Events:
  Type    Reason                Age                 From                         Message
  ----    ------                ----                ----                         -------
  Normal  WaitForFirstConsumer  6s (x4 over 49s)    persistentvolume-controller  waiting for first consumer to be created before binding
```

Why is it Pending? Because the StorageClass `local-storage` uses `volumeBindingMode: WaitForFirstConsumer`. Binding is intentionally delayed until a Pod that consumes the PVC is scheduled.

StorageClasses with `volumeBindingMode: WaitForFirstConsumer` delay the PV/PVC binding until a Pod that uses the PVC is created and scheduled. This is commonly used for local volumes so the scheduler can place the Pod on a node that has access to the PV.

## 7) Create a Pod that consumes the PVC (so the PVC can bind)

Create `nginx-pod.yaml` which mounts the `local-pvc` at `/var/www/html`:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: nginx
  labels:
    run: nginx
spec:
  containers:
  - name: nginx
    image: nginx:alpine
    volumeMounts:
    - name: local-pvc-volume
      mountPath: /var/www/html
  restartPolicy: Always
  volumes:
  - name: local-pvc-volume
    persistentVolumeClaim:
      claimName: local-pvc
```

Create the Pod:

```bash theme={null}
controlplane ~ ➜ kubectl create -f nginx-pod.yaml
pod/nginx created
```

Check the Pod status:

```bash theme={null}
controlplane ~ ➜ kubectl get pod nginx
NAME    READY   STATUS    RESTARTS   AGE
nginx   1/1     Running   0          10s
```

Now re-check the PVC:

```bash theme={null}
controlplane ~ ➜ kubectl get pvc
NAME        STATUS   VOLUME     CAPACITY  ACCESS MODES  STORAGECLASS    AGE
local-pvc   Bound    local-pv   500Mi     RWO           local-storage   4m47s
```

The PVC is now `Bound` to `local-pv`. Creating the Pod triggered the binding because of `WaitForFirstConsumer`. The scheduler decided the Pod's node and the persistentvolume-controller completed the binding.

## 8) Create a StorageClass named `delayed-volume-sc` with `no-provisioner` and `WaitForFirstConsumer`

Create `delayed-volume-sc.yaml`:

```yaml theme={null}
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: delayed-volume-sc
provisioner: kubernetes.io/no-provisioner
volumeBindingMode: WaitForFirstConsumer
reclaimPolicy: Delete
```

Create the StorageClass:

```bash theme={null}
controlplane ~ ➜ kubectl create -f delayed-volume-sc.yaml
storageclass.storage.k8s.io/delayed-volume-sc created
```

Verify StorageClasses:

```bash theme={null}
controlplane ~ ➜ kubectl get sc
NAME                             PROVISIONER                      RECLAIMPOLICY  VOLUMEBINDINGMODE       ALLOWVOLUMEEXPANSION  AGE
local-path (default)             rancher.io/local-path            Delete          WaitForFirstConsumer    false                 26m
local-storage                    kubernetes.io/no-provisioner     Delete          WaitForFirstConsumer    false                 10m
portworx-io-priority-high        kubernetes.io/portworx-volume    Delete          Immediate               false                 10m
delayed-volume-sc                kubernetes.io/no-provisioner     Delete          WaitForFirstConsumer    false                 3s
```

`delayed-volume-sc` is created with `provisioner: kubernetes.io/no-provisioner` and `volumeBindingMode: WaitForFirstConsumer`. It expects statically provisioned PVs and will delay binding until a consuming Pod is scheduled.

***

Summary

* Use `kubectl get sc` to list StorageClasses and inspect `PROVISIONER` and `VOLUMEBINDINGMODE`.
* `kubernetes.io/no-provisioner` indicates static provisioning (no dynamic provisioning).
* `WaitForFirstConsumer` delays binding until a Pod using the PVC is scheduled—useful for local volumes.
* Creating a Pod that references a PVC using a `WaitForFirstConsumer` StorageClass triggers binding to a matching PV.

Further reading and references

* [Kubernetes StorageClasses](https://kubernetes.io/docs/concepts/storage/storage-classes/)
* [Persistent Volumes and Claims](https://kubernetes.io/docs/concepts/storage/persistent-volumes/)
* [Local Persistent Volumes](https://kubernetes.io/docs/concepts/storage/volumes/#local)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/883f0aa9-3aa9-45a6-bd26-3a87ded1e00e/lesson/77c85389-075e-49f3-bc26-69774bdbe46d)
