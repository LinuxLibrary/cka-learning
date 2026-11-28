# Lab Solution Static Pods Optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Scheduling/Lab-Solution-Static-Pods-Optional/page.md

> Practical lab walkthrough for Kubernetes static pods covering identification, ownership inspection, kubelet manifest path, creating, updating, and permanently removing static pods by deleting their manifests.

This lesson walks through a practical lab for static pods: how to identify them, inspect their ownership, find the kubelet manifest path, create a static pod, update its image, and permanently remove a static pod by deleting its manifest. The step-by-step walkthrough below preserves the original sequence while clarifying commands, YAML excerpts, and expected outputs.

Useful links and references

* [Kubernetes Pods](https://kubernetes.io/docs/concepts/workloads/pods/)
* [Static Pods documentation (kubelet)](https://kubernetes.io/docs/tasks/configure-pod-container/static-pod/)
* [Kubelet Configuration reference](https://kubernetes.io/docs/reference/config-api/kubelet-config.v1/)

***

## 1) How many static pods exist in the cluster (across all namespaces)?

First, list all pods across all namespaces:

```bash theme={null}
root@controlplane:~# kubectl get pods -A
NAMESPACE     NAME                                        READY   STATUS    RESTARTS   AGE
kube-system   coredns-74ff55c5b-brwnd                    1/1     Running   0          12m
kube-system   coredns-74ff55c5b-nfg4f                    1/1     Running   0          12m
kube-system   etcd-controlplane                           1/1     Running   0          13m
kube-system   kube-apiserver-controlplane                1/1     Running   0          13m
kube-system   kube-controller-manager-controlplane       1/1     Running   0          13m
kube-system   kube-flannel-ds-95zmd                      1/1     Running   0          12m
kube-system   kube-flannel-ds-ct7qn                      1/1     Running   0          12m
kube-system   kube-proxy-c5zpk                           1/1     Running   0          12m
kube-system   kube-proxy-wclgr                           1/1     Running   0          12m
kube-system   kube-scheduler-controlplane                1/1     Running   0          13m
```

A quick heuristic: static pod names often include the node name suffix (for example, `kube-apiserver-controlplane`). To confirm, inspect the pod YAML and examine the `ownerReferences` field. If the owner `kind` is `Node`, the pod is a static pod created by the kubelet.

Inspect the kube-apiserver pod (namespace `kube-system`):

```bash theme={null}
root@controlplane:~# kubectl get pod kube-apiserver-controlplane -n kube-system -o yaml
```

Excerpt showing ownerReferences:

```yaml theme={null}
ownerReferences:
- apiVersion: v1
  controller: true
  kind: Node
  name: controlplane
```

Compare with a non-static pod (CoreDNS), which is typically owned by a ReplicaSet:

```bash theme={null}
root@controlplane:~# kubectl get pod coredns-74ff55c5b-brwnd -n kube-system -o yaml
```

Excerpt showing ownerReferences:

```yaml theme={null}
metadata:
  labels:
    k8s-app: kube-dns
    pod-template-hash: 74ff55c5b
  ...
  ownerReferences:
  - apiVersion: apps/v1
    kind: ReplicaSet
    name: coredns-74ff55c5b
    ...
```

Using this method we confirm there are four static pods on the `controlplane` node:

* etcd
* kube-apiserver
* kube-controller-manager
* kube-scheduler

Tip: static pods are created and managed by the kubelet from manifest files on the node's filesystem. Always check the `ownerReferences` field — `kind: Node` indicates a static pod.

***

## 2) Which components are not deployed as static pods?

From the pod list above:

* Not static: CoreDNS, kube-proxy (deployed via Deployment / DaemonSet)
* Static: etcd, kube-apiserver, kube-controller-manager, kube-scheduler

In a typical cluster, control plane components are static pods (manifests on the control plane node) while cluster services like DNS and networking run as regular Kubernetes workloads (Deployments or DaemonSets).

***

## 3) On which node(s) are the static pods created?

The static pods include the node name in their resource name and the `ownerReferences` shows `name: controlplane`, so they are created on the `controlplane` node.

***

## 4) What is the path of the directory holding the static pod manifest files?

The kubelet configuration specifies the static pod manifest path. Inspect the kubelet config file:

```bash theme={null}
root@controlplane:~# cat /var/lib/kubelet/config.yaml
```

Look for the `staticPodPath` setting in the KubeletConfiguration:

```yaml theme={null}
kind: KubeletConfiguration
...
staticPodPath: /etc/kubernetes/manifests
...
```

List the directory to see manifest files:

```bash theme={null}
root@controlplane:~# ls /etc/kubernetes/manifests
etcd.yaml  kube-apiserver.yaml  kube-controller-manager.yaml  kube-scheduler.yaml
```

Therefore, the static pod manifest directory is `/etc/kubernetes/manifests` (unless your kubelet config uses a different path).

***

## 5) How many pod definition files are present in the manifests folder?

Listing the manifest directory shows four files:

* etcd.yaml
* kube-apiserver.yaml
* kube-controller-manager.yaml
* kube-scheduler.yaml

So there are 4 pod definition files in `/etc/kubernetes/manifests` — matching the four static pods observed.

You can summarize static vs non-static components:

| Component | Deployed as | Manifest / Controller |
| -: | -: | - |
| etcd | Static pod | `/etc/kubernetes/manifests/etcd.yaml` |
| kube-apiserver | Static pod | `/etc/kubernetes/manifests/kube-apiserver.yaml` |
| kube-controller-manager | Static pod | `/etc/kubernetes/manifests/kube-controller-manager.yaml` |
| kube-scheduler | Static pod | `/etc/kubernetes/manifests/kube-scheduler.yaml` |
| coredns | Deployment | `apps/v1` ReplicaSet / Deployment |
| kube-proxy | DaemonSet | `apps/v1` DaemonSet |

***

## 6) What Docker image is used to deploy the kube-apiserver static pod?

Inspect the kube-apiserver manifest or the pod YAML to read the image field. Example excerpt from `kube-apiserver.yaml`:

```yaml theme={null}
image: k8s.gcr.io/kube-apiserver:v1.20.0
imagePullPolicy: IfNotPresent
```

Note: the image tag shown above is the environment's example. Use the image tag present in your cluster when documenting or auditing.

***

## 7) Create a static pod named `static-busybox` using the busybox image and the sleep command

To create a static pod, generate a pod manifest and place it in the kubelet's `staticPodPath`. Do not use `kubectl create` directly against the API for this purpose. Use `kubectl run` to generate the YAML and redirect to a file:

Important: put kubectl options before the `--` and the container command after `--`.

```bash theme={null}
root@controlplane:~# kubectl run static-busybox --image=busybox --restart=Never --dry-run=client -o yaml --command -- sleep 1000 > static-busybox.yaml
```

This will generate `static-busybox.yaml`, for example:

```yaml theme={null}
apiVersion: v1
kind: Pod
metadata:
  name: static-busybox
  labels:
    run: static-busybox
spec:
  containers:
  - name: static-busybox
    image: busybox
    command: ["sleep", "1000"]
  restartPolicy: Never
```

Move the manifest into the static pod path so kubelet creates it:

```bash theme={null}
root@controlplane:~# cp static-busybox.yaml /etc/kubernetes/manifests/
```

After copying, kubelet will create the pod. The created pod will include the node suffix, for example `static-busybox-controlplane`:

```bash theme={null}
root@controlplane:~# kubectl get pods
NAME                          READY   STATUS    RESTARTS   AGE
static-busybox-controlplane   1/1     Running   0          30s
```

***

## 8) Change the image used by the static pod to `busybox:1.28.4`

Edit the manifest file on the node at `/etc/kubernetes/manifests/static-busybox.yaml` and update the `image` field:

```yaml theme={null}
spec:
  containers:
  - name: static-busybox
    image: busybox:1.28.4
    command: ["sleep", "1000"]
```

Save the file. Kubelet monitors the manifest directory and will update the pod accordingly. While the new image is pulled you may see transient statuses such as `ErrImagePull` or `ImagePullBackOff`. Eventually the pod should transition to `Running`:

```bash theme={null}
root@controlplane:~# kubectl get pods --watch
NAME                          READY   STATUS           RESTARTS   AGE
static-busybox-controlplane   0/1     ErrImagePull     0          12s
static-busybox-controlplane   0/1     ImagePullBackOff 0          20s
static-busybox-controlplane   1/1     Running          0          35s
^C
```

Always verify the pod's final state after editing static pod manifests. A mistyped image name or tag causes image pull failures and pod restart loops.

***

## 9) Remove a static pod named `static-greenbox`

Deleting the Pod resource with `kubectl delete pod` is temporary for static pods because the kubelet recreates them from the manifest. To permanently remove a static pod, delete its manifest file from the node's static pod path.

Example flow:

1. Confirm the pod location and node:

```bash theme={null}
root@controlplane:~# kubectl get pods -o wide
NAME                         READY   STATUS    RESTARTS   AGE    NODE
static-greenbox-node01       1/1     Running   0          3m    node01
```

2. SSH to the node (or access it directly):

```bash theme={null}
root@controlplane:~# ssh root@10.38.102.8   # example IP for node01
```

3. Check kubelet's `staticPodPath` (if not default):

```bash theme={null}
root@node01:~# cat /var/lib/kubelet/config.yaml | grep staticPodPath -A1
staticPodPath: /etc/just-to-mess-with-you
```

(Example shows a non-standard path `/etc/just-to-mess-with-you` used in the lab.)

4. Inspect the manifest directory and remove the manifest:

```bash theme={null}
root@node01:~# ls /etc/just-to-mess-with-you
greenbox.yaml

root@node01:~# rm /etc/just-to-mess-with-you/greenbox.yaml
```

5. Back on the control plane, observe the pod terminating and disappearing once the kubelet stops recreating it:

```bash theme={null}
root@controlplane:~# kubectl get pods --watch
NAME                         READY   STATUS        RESTARTS   AGE
static-greenbox-node01       1/1     Terminating   0          3m
# eventually disappears
^C
root@controlplane:~# kubectl get pods
NAME                         READY   STATUS    RESTARTS   AGE
static-busybox-controlplane  1/1     Running   0          4m50s
```

Warning: Removing or modifying static pod manifests directly affects the node and the cluster control plane. Only delete or change manifest files when you intend to permanently remove or modify the static pod.

***

This completes the walkthrough: identifying static pods, locating the kubelet static pod manifest path, creating and editing a static pod manifest, and permanently removing a static pod by deleting its manifest on the node.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/a7b15bd3-346a-4830-9657-d91ced5d2880)
