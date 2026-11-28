# Lab Solution Persistent Volumes and Persistent Volume Claims optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Storage/Lab-Solution-Persistent-Volumes-and-Persistent-Volume-Claims-optional/page.md

> Guide to persisting Pod logs using hostPath then migrating to PersistentVolume and PersistentVolumeClaim, resolving accessMode mismatches and PVC deletion and reclaim policy behavior

In this walkthrough you'll persist application logs for a running Pod using a node `hostPath` and then migrate that storage to a Kubernetes `PersistentVolume` (PV) and `PersistentVolumeClaim` (PVC). Steps include inspecting the Pod and logs, adding a `hostPath` volume, creating a PV and PVC, resolving an accessMode mismatch, switching the Pod to use the PVC, and understanding reclaim policies and PVC termination behavior.

Table of contents

* Inspect the Pod and view logs
* Add a hostPath volume to persist logs on the host
* Create a PersistentVolume (PV)
* Create a PersistentVolumeClaim (PVC)
* Resolve accessMode mismatch and bind PVC to PV
* Update the Pod to use the PVC
* Reclaim policy and PVC deletion behavior
* Links and references

## Inspect the Pod and view logs

First confirm the Pod is Running:

```bash theme={null}
kubectl get pods
```

Example output:

```text theme={null}
NAME       READY   STATUS    RESTARTS   AGE
webapp     1/1     Running   0          51s
```

The application in this example writes logs to `/log/app.log` inside the container. View the file directly from the Pod:

```bash theme={null}
kubectl exec webapp -- cat /log/app.log
```

Sample log output:

```text theme={null}
[2022-04-18 21:44:51,766] INFO in event-simulator: USER1 logged out
[2022-04-18 21:44:52,767] INFO in event-simulator: USER1 is viewing page1
[2022-04-18 21:44:53,768] WARNING in event-simulator: USER5 Failed to Login as the account is locked due to MANY FAILED ATTEMPTS.
...
```

Inspect the Pod to see configured volumes and mounts:

```bash theme={null}
kubectl describe pod webapp
```

Relevant excerpt (volume section):

```text theme={null}
Mounts:
  /var/run/secrets/kubernetes.io/serviceaccount from kube-api-access-lmntb (ro)

Volumes:
  kube-api-access-lmntb:
    Type: Projected (a volume that contains injected data from multiple sources)
    ...
```

There are no application volumes configured—only the default kube-api-access. Because logs live inside the container filesystem, deleting the Pod will delete the logs.

`hostPath` persists data only on the node where the Pod runs. In multi-node clusters a `hostPath` is tied to that specific node and is not portable; prefer network-backed storage (NFS, cloud volumes, CSI drivers) for production workloads.

***

## Add a hostPath volume to persist logs on the host

To persist logs on the node, add a `hostPath` volume to the Pod spec and mount it to the container path where the application writes logs (`/log`).

Pod YAML fragment (container + volumeMount):

```yaml theme={null}
containers:
  - name: event-simulator
    image: kodekloud/event-simulator
    volumeMounts:
      - mountPath: /var/run/secrets/kubernetes.io/serviceaccount
        name: kube-api-access-lmntb
        readOnly: true
      - mountPath: /log
        name: log-volume
volumes:
  - name: log-volume
    hostPath:
      path: /var/log/webapp
  - name: kube-api-access-lmntb
    projected:
      defaultMode: 420
```

Because Pods are immutable for many fields, recreate the Pod to apply the change:

```bash theme={null}
kubectl replace --force -f webapp-pod.yaml
# OR if you edited with kubectl edit:
kubectl replace --force -f /tmp/kubectl-edit-XXXX.yaml
```

After the Pod restarts, logs written to `/log/app.log` inside the container are persisted on the host at `/var/log/webapp/app.log`:

```bash theme={null}
ls /var/log/webapp
cat /var/log/webapp/app.log
```

Sample output:

```text theme={null}
[2022-04-18 21:50:47,283] INFO in event-simulator: USER2 is viewing page1
...
```

***

## Create a PersistentVolume (PV)

Next create a `PersistentVolume` to back storage. For demo purposes this PV uses `hostPath`, but in production use a network or cloud-backed storage class.

`pv.yaml`

```yaml theme={null}
apiVersion: v1
kind: PersistentVolume
metadata:
  name: pv-log
spec:
  capacity:
    storage: 100Mi
  accessModes:
    - ReadWriteMany
  persistentVolumeReclaimPolicy: Retain
  hostPath:
    path: /pv/log
```

Create and verify the PV:

```bash theme={null}
kubectl create -f pv.yaml
kubectl get pv
```

Example output:

```text theme={null}
NAME      CAPACITY   ACCESS MODES   RECLAIM POLICY   STATUS      CLAIM   STORAGECLASS   AGE
pv-log    100Mi      RWX            Retain           Available
```

***

## Create a PersistentVolumeClaim (PVC)

Create a PVC that requests storage for application logs. This example intentionally starts with an accessMode mismatch to illustrate binding behavior.

Initial `pvc.yaml`:

```yaml theme={null}
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: claim-log-1
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 50Mi
```

Create the PVC and check status:

```bash theme={null}
kubectl create -f pvc.yaml
kubectl get pvc
```

You may see the PVC in `Pending` state because the PV's `accessModes` (RWX) do not match the PVC's `accessModes` (RWO). Kubernetes only binds PVs to PVCs when capacity, access modes, and selectors match.

***

## Resolve accessMode mismatch and bind PVC to PV

To bind the PVC to the PV, update the PVC to request `ReadWriteMany` (RWX) to match the PV. Some Pod/PVC fields cannot be modified in place, so we replace the PVC after editing.

Updated `pvc.yaml`:

```yaml theme={null}
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: claim-log-1
spec:
  accessModes:
    - ReadWriteMany
  resources:
    requests:
      storage: 50Mi
```

Replace the PVC:

```bash theme={null}
kubectl replace --force -f pvc.yaml
```

Check binding status:

```bash theme={null}
kubectl get pv
kubectl get pvc
```

Example output:

```text theme={null}
# PV
NAME      CAPACITY   ACCESS MODES   RECLAIM POLICY   STATUS   CLAIM
pv-log    100Mi      RWX            Retain           Bound    default/claim-log-1

# PVC
NAME         STATUS  VOLUME  CAPACITY  ACCESS MODES
claim-log-1  Bound   pv-log  100Mi     RWX
```

Observe that once bound the PVC reports the PV's capacity (`100Mi`) and access modes.

***

## Update the Pod to use the PVC

Replace the previous `hostPath` volume in the Pod with a `persistentVolumeClaim` volume that references `claim-log-1`.

Pod YAML fragment using the claim:

```yaml theme={null}
containers:
  - name: event-simulator
    image: kodekloud/event-simulator
    volumeMounts:
      - mountPath: /log
        name: log-volume
volumes:
  - name: log-volume
    persistentVolumeClaim:
      claimName: claim-log-1
```

Recreate or replace the Pod to apply the volume change:

```bash theme={null}
kubectl replace --force -f webapp-pod.yaml
```

Now the container's `/log/app.log` is backed by the PV/PVC and the underlying host path `/pv/log` (from the PV) will contain the log file:

```bash theme={null}
ls /pv/log
cat /pv/log/app.log
```

Sample content:

```text theme={null}
[2022-04-18 22:01:50,986] INFO in event-simulator: USER4 is viewing page2
...
```

***

## Reclaim policy and PVC deletion behavior

Check the PV's reclaim policy:

```bash theme={null}
kubectl get pv pv-log -o yaml
```

You should see:

```yaml theme={null}
persistentVolumeReclaimPolicy: Retain
```

With `Retain`, deleting the PVC does not remove the underlying storage — the PV moves to `Released` and the data remains in place. An administrator must manually clean or recycle the storage before the PV can be reused.

If you attempt to delete a PVC that is still in use by a Pod, PVC deletion can hang in `Terminating` because of the `kubernetes.io/pvc-protection` finalizer, which prevents accidental data loss.

Example of a stuck PVC:

```bash theme={null}
kubectl delete pvc claim-log-1
kubectl get pvc
```

You may see:

```text theme={null}
NAME           STATUS        VOLUME   CAPACITY  ACCESS MODES
claim-log-1    Terminating   pv-log   100Mi     RWX
```

Describe the PVC to see the finalizer and the Pod that is using it:

```bash theme={null}
kubectl describe pvc claim-log-1
```

Relevant excerpt:

```text theme={null}
Finalizers:    [kubernetes.io/pvc-protection]
Capacity:      100Mi
Access Modes:  RWX
Used By:       webapp
```

Because the PVC is still in use by the `webapp` Pod, the finalizer prevents deletion. Delete the Pod first, then the PVC deletion will complete and the PV will transition to `Released` (since reclaimPolicy is `Retain`):

```bash theme={null}
kubectl delete pod webapp
kubectl get pvc
kubectl get pv pv-log
```

Example PV state after PVC deletion:

```text theme={null}
NAME     CAPACITY  ACCESS MODES  RECLAIM POLICY  STATUS
pv-log   100Mi     RWX           Retain          Released
```

At this point the underlying data remains at `/pv/log` on the host. An administrator must manually clean up or change the PV to make it Available again.

Do not forcibly remove PVCs that are in use. The `kubernetes.io/pvc-protection` finalizer prevents deletion while a Pod references the PVC to protect data integrity. Always delete or update consuming Pods first, then delete the PVC if appropriate.

***

## Quick reference: PV vs PVC

| Resource | Purpose | Example / Use |
| - | - | - |
| PersistentVolume (PV) | Cluster resource representing physical storage | `pv-log` with `hostPath: /pv/log` |
| PersistentVolumeClaim (PVC) | User/request for storage that binds to a PV | `claim-log-1` requesting `50Mi`, `RWX` |
| Pod volume | Mount a PV via a PVC into a Pod | `persistentVolumeClaim.claimName: claim-log-1` |

***

This completes the steps to persist logs first with `hostPath`, then with a PV/PVC, and explains common gotchas such as accessMode mismatches and PVC protection finalizers.

## Links and References

* [Kubernetes Persistent Volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/)
* [PersistentVolume and PersistentVolumeClaim](https://kubernetes.io/docs/concepts/storage/persistent-volumes/#persistentvolumeclaims)
* [Access Modes for Volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/#access-modes)
* [Reclaim Policy](https://kubernetes.io/docs/concepts/storage/persistent-volumes/#reclaiming)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/883f0aa9-3aa9-45a6-bd26-3a87ded1e00e/lesson/3c8f7c4f-f459-44dc-ae0a-af927dd42e79)
