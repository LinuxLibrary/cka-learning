# Lab Solution Manual Scheduling optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Scheduling/Lab-Solution-Manual-Scheduling-optional/page.md

> Guidance for manually scheduling a Kubernetes Pod when kube-scheduler is unavailable by adding spec.nodeName, recreating the Pod, and verifying it runs on the chosen node.

In this lesson you will practice manual scheduling in Kubernetes. A Pod manifest file (`nginx.yaml`) is provided; you will create the Pod, diagnose why it remains Pending, and then manually schedule it to a specific node.

## Goals

* Inspect the cluster and the provided Pod manifest.
* Create the Pod and determine why it is stuck in Pending.
* Manually schedule the Pod using `spec.nodeName`.
* Verify the Pod is running on the chosen node.

## Environment overview

| Resource | Details |
| - | - |
| Nodes | `controlplane` (Ready), `node01` (Ready) |
| Pod manifest | `nginx.yaml` (uses `nginx` image) |
| Scheduler behavior | kube-scheduler assigns Pods to nodes unless `spec.nodeName` is set |

## Inspect nodes and the manifest

Check the nodes and list files on the control plane:

```bash theme={null}
root@controlplane:~# kubectl get nodes
NAME             STATUS   ROLES                  AGE   VERSION
controlplane     Ready    control-plane,master  14m   v1.20.0
node01           Ready    <none>                14m   v1.20.0

root@controlplane:~# ls
nginx.yaml  sample.yaml
```

Open the provided Pod manifest:

```bash theme={null}
root@controlplane:~# cat nginx.yaml
---
apiVersion: v1
kind: Pod
metadata:
  name: nginx
spec:
  containers:
  - image: nginx
    name: nginx
```

## Create the Pod

Create the Pod from the manifest:

```bash theme={null}
root@controlplane:~# kubectl create -f nginx.yaml
pod/nginx created
```

Check Pod status:

```bash theme={null}
root@controlplane:~# kubectl get pods
NAME    READY   STATUS    RESTARTS   AGE
nginx   0/1     Pending   0          12s
```

## Why is the Pod Pending?

* Normally, the kube-scheduler watches for unscheduled Pods and assigns them to nodes. If a Pod has no `spec.nodeName`, the scheduler should place it on a suitable node.
* If the kube-scheduler is not running or not available, newly created Pods will remain Pending with `Node: <none>`.

Inspect the Pod to confirm no node is assigned:

```bash theme={null}
root@controlplane:~# kubectl describe pod nginx
Name:           nginx
Namespace:      default
Priority:       0
Node:           <none>
Labels:         <none>
Annotations:    <none>
Status:         Pending
IP:
IPs:            <none>
Containers:
  nginx:
    Image:        nginx
    Port:         <none>
    Host Port:    <none>
    Environment:  <none>
    Mounts:
      /var/run/secrets/kubernetes.io/serviceaccount from default-token-kpdm6 (ro)

Volumes:
  default-token-kpdm6:
    Type:        Secret (a volume populated by a Secret)
    SecretName:  default-token-kpdm6
    Optional:    false
QoS Class:      BestEffort
Node-Selectors: <none>
Tolerations:    node.kubernetes.io/not-ready:NoExecute op=Exists for 300s
                node.kubernetes.io/unreachable:NoExecute op=Exists for 300s
Events:         <none>
```

List control plane components in `kube-system` to verify whether the scheduler Pod exists:

```bash theme={null}
root@controlplane:~# kubectl get pods -n kube-system
NAME                                       READY   STATUS    RESTARTS   AGE
coredns-74ff55c5b-csz5x                    1/1     Running   0          16m
coredns-74ff55c5b-vzlnv                    1/1     Running   0          16m
etcd-controlplane                          1/1     Running   0          16m
kube-apiserver-controlplane                1/1     Running   0          16m
kube-controller-manager-controlplane       1/1     Running   0          16m
kube-flannel-ds-9pcnm                      1/1     Running   0          16m
kube-flannel-ds-nzbns                      1/1     Running   0          16m
# Note: kube-scheduler Pod is not listed above — this explains why the scheduler did not assign the Pod to a node.
```

The kube-scheduler normally runs as a Pod (in `kube-system`). If it is absent or not functioning, newly created Pods that rely on the scheduler will remain Pending unless they already have `spec.nodeName` set.

## Manually schedule the Pod to node01

Since the scheduler is not available, you can force scheduling by setting `spec.nodeName` in the Pod manifest.

Edit `nginx.yaml` and add `nodeName: node01` under `spec:`. Example updated manifest:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: nginx
spec:
  nodeName: node01
  containers:
  - image: nginx
    name: nginx
```

Apply the change by replacing the existing Pod. `kubectl replace --force -f` deletes and recreates the object:

```bash theme={null}
root@controlplane:~# kubectl replace --force -f nginx.yaml
pod "nginx" deleted
pod/nginx replaced
```

Monitor the Pod status as it progresses:

```bash theme={null}
root@controlplane:~# kubectl get pods --watch
NAME    READY   STATUS              RESTARTS   AGE
nginx   0/1     ContainerCreating   0          8s
nginx   1/1     Running             0          19s
```

## (Optional) Schedule the Pod on the control plane node

To run the Pod on the control plane node, change `nodeName` to `controlplane`, then recreate the Pod. Remember: you cannot move a running Pod between nodes; you must delete and recreate it.

Kubernetes does not migrate a running Pod (a running process) from one node to another. To change the node, delete the Pod and recreate it (for example by changing `spec.nodeName` and recreating the Pod).

## Notes about deletion timing

When a Pod is deleted, Kubernetes signals the container runtime to terminate the container. Depending on the process handling of termination signals and the Pod’s `terminationGracePeriodSeconds`, the Pod may take several seconds (or longer) to shut down. This is expected behavior.

## Verify where the Pod is running

Use `-o wide` to show the node the Pod is scheduled on:

```bash theme={null}
root@controlplane:~# kubectl get pods -o wide
NAME    READY   STATUS    RESTARTS   AGE   IP           NODE          NOMINATED NODE   READINESS GATES
nginx   1/1     Running   0          2m    10.244.1.5   controlplane   <none>           <none>
```

## Summary

* A Pod in Pending with `Node: <none>` and without `spec.nodeName` generally indicates the kube-scheduler did not assign it (scheduler absent or unavailable).
* You can manually schedule a Pod by adding `spec.nodeName` to the Pod manifest and recreating the Pod.
* Pods cannot be live-migrated between nodes; you must delete and recreate the Pod on the target node.

## Links and references

* [Kubernetes: kube-scheduler](https://kubernetes.io/docs/reference/command-line-tools-reference/kube-scheduler/)
* [Kubernetes: Pods](https://kubernetes.io/docs/concepts/workloads/pods/)
* [kubectl cheat sheet](https://kubernetes.io/docs/reference/kubectl/cheatsheet/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/2ed5e46b-50bc-43bf-bb38-3c2ad9f00030)
