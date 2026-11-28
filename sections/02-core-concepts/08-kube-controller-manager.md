# Kube Controller Manager

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Kube-Controller-Manager/page.md

> Explains the kube-controller-manager which runs Kubernetes controllers that monitor cluster state, reconcile desired state, configurable via flags, and can run as static pods or systemd services.

In this lesson we cover the kube-controller-manager: the process that runs the controllers implementing Kubernetes' control loops. Each controller watches the cluster state and takes corrective actions via the API server to drive the system toward the declared (desired) state. Think of a controller as a department on the control plane with a focused responsibility—node health, ReplicaSets, PersistentVolumes binding, and so on.

How controllers work

* A controller is a loop: it monitors one or more resource types, evaluates the current state against the desired state, then issues API calls to reconcile differences.
* Controllers continuously run inside the kube-controller-manager process (or can be managed separately in very custom setups).
* Examples include: NodeController, ReplicaSet (and ReplicationController), Deployment controller, PV binder, Job controller, Namespace controller, and many others.

![A stylized diagram titled "Controller" showing multiple Kubernetes controller components (Deployment‑Controller, Namespace‑Controller, Job‑Controller, ReplicaSet, Node‑Controller, PV‑Binder‑Controller, etc.) arranged inside a framed area. To the right are control buttons and settings like "Watch Status", "Remediate Situation", "Node Monitor Period = 5s", "Node Monitor Grace Period = 40s", and "POD Eviction Timeout = 5m".](https://mintcdn.com/kodekloud-c4ac6d9a/0v7s6RCSVXZEBeeP/images/Certified-Kubernetes-Administrator-CKA/Core-Concepts/Kube-Controller-Manager/kubernetes-controller-components-diagram-controls.jpg?fit=max\&auto=format\&n=0v7s6RCSVXZEBeeP\&q=85\&s=0d7a09af8e8742f59f6e498d05964f51)

Key controller examples

Node controller

* The node controller monitors node health and takes action so workloads keep running.
* Default timing behavior:
  * It checks node status periodically (`node-monitor-period`).
  * If heartbeats/conditions stop, the node is marked unreachable after the grace period (`node-monitor-grace-period`).
  * After a node is marked unreachable, pods on that node get a pod eviction timeout (`pod-eviction-timeout`) before they are evicted and, if managed by a controller (ReplicaSet/Deployment), recreated elsewhere.

Defaults and common timing flags:

| Setting | Typical default |
| - | - |
| `--node-monitor-period` | `5s` |
| `--node-monitor-grace-period` | `40s` |
| `--pod-eviction-timeout` | `5m` |

Healthy nodes example:

```bash theme={null}
$ kubectl get nodes
NAME       STATUS   ROLES    AGE   VERSION
worker-1   Ready    <none>   8d    v1.13.0
worker-2   Ready    <none>   8d    v1.13.0
```

If a node stops responding it may appear as:

```bash theme={null}
$ kubectl get nodes
NAME       STATUS     ROLES    AGE    VERSION
worker-1   Ready      <none>   8d     v1.13.0
worker-2   NotReady   <none>   8d     v1.13.0
```

Replication Controller / ReplicaSet

* The ReplicationController (and its successor ReplicaSet) ensures a specified number of pod replicas run.
* If a pod fails or is deleted, the controller creates a replacement to maintain the declared replica count.

These are representative examples—many Kubernetes features (Deployments, Services, Namespaces, PersistentVolumes, Jobs, StatefulSets, etc.) rely on controllers to implement their behavior.

Where are these controllers located?

* Controllers are packaged together into a single binary/process: kube-controller-manager.
* When kube-controller-manager starts, it runs multiple controller loops inside the same process.
* The binary can be downloaded from the Kubernetes release page and run as a service or as a static pod depending on how your cluster is installed.

Example: running kube-controller-manager (download + systemd ExecStart snippet)

```bash theme={null}
$ wget https://storage.googleapis.com/kubernetes-release/release/v1.xx.0/bin/linux/amd64/kube-controller-manager

# Example systemd unit ExecStart:
ExecStart=/usr/local/bin/kube-controller-manager \
  --address=0.0.0.0 \
  --cluster-cidr=10.200.0.0/16 \
  --cluster-name=kubernetes \
  --cluster-signing-cert-file=/var/lib/kubernetes/ca.pem \
  --cluster-signing-key-file=/var/lib/kubernetes/ca-key.pem \
  --kubeconfig=/var/lib/kubernetes/kube-controller-manager.kubeconfig \
  --leader-elect=true \
  --root-ca-file=/var/lib/kubernetes/ca.pem \
  --service-account-private-key-file=/var/lib/kubernetes/service-account-key.pem \
  --service-cluster-ip-range=10.32.0.0/24 \
  --use-service-account-credentials=true \
  --node-monitor-period=5s \
  --node-monitor-grace-period=40s \
  --pod-eviction-timeout=5m0s \
  --v=2
```

Controlling which controllers run

* One important flag is `--controllers`. It controls which controllers are enabled or disabled.
* The default enables all on-by-default controllers (`[*]`). You can enable a specific controller by its name or disable one by prefixing with `-`.

You can restrict which controllers run by using `--controllers`. The default is `[*]` (all on-by-default controllers). Enable a controller with its name (e.g., `replicaset`) or disable it by prefixing with `-` (e.g., `-replicaset`).

Illustrative description for `--controllers`:

```text theme={null}
--controllers stringSlice    Default: [*]
A list of controllers to enable. '*' enables all on-by-default controllers, 'foo' enables the controller named 'foo', '-foo' disables the controller named 'foo'.
All controllers: attachdetach, bootstrapsigner, clusterrole-aggregation, cronjob, csrapproving, csrcleaner, csrsigning, daemonset, deployment, disruption, endpoint, garbagecollector, horizontalpodautoscaling, job, namespace, nodeipam, nodelifecycle, persistentvolume-binder, persistentvolume-expander, podgc, pv-protection, pvc-protection, replicaset, replicationcontroller, resourcequota, root-ca-cert-publisher, route, service, serviceaccount, serviceaccount-token, statefulset, tokencleaner, ttl, ttl-after-finished
Disabled-by-default controllers: bootstrapsigner, tokencleaner
```

How to view kube-controller-manager options in a running cluster

With kubeadm

* kubeadm deploys kube-controller-manager as a static pod in the `kube-system` namespace on the control plane node. You can list pods and inspect the static pod manifest to view flags.

Example pod listing:

```bash theme={null}
$ kubectl get pods -n kube-system
NAMESPACE     NAME                                   READY   STATUS    RESTARTS   AGE
kube-system   coredns-78fcdf6894-hwrq9               1/1     Running   0          16m
kube-system   coredns-78fcdf6894-rzhjn               1/1     Running   0          16m
kube-system   etcd-master                            1/1     Running   0          15m
kube-system   kube-apiserver-master                  1/1     Running   0          15m
kube-system   kube-controller-manager-master         1/1     Running   0          15m
kube-system   kube-proxy-lzt6f                       1/1     Running   0          16m
kube-system   kube-proxy-zm5qd                       1/1     Running   0          16m
kube-system   kube-scheduler-master                  1/1     Running   0          15m
kube-system   weave-net-29z42                        2/2     Running   1          16m
kube-system   weave-net-snmdl                        2/2     Running   1          16m
```

Static pod manifest location (on control plane host):

```bash theme={null}
$ cat /etc/kubernetes/manifests/kube-controller-manager.yaml
spec:
  containers:
  - command:
    - kube-controller-manager
    - --address=127.0.0.1
    - --cluster-signing-cert-file=/etc/kubernetes/pki/ca.crt
    - --cluster-signing-key-file=/etc/kubernetes/pki/ca.key
    - --controllers=*,bootstrapsigner,tokencleaner
    - --kubeconfig=/etc/kubernetes/controller-manager.conf
    - --leader-elect=true
    - --root-ca-file=/etc/kubernetes/pki/ca.crt
    - --service-account-private-key-file=/etc/kubernetes/pki/sa.key
    - --use-service-account-credentials=true
```

Non-kubeadm / systemd-run clusters

* Some installations run kube-controller-manager as a systemd service. Inspect the systemd unit file (commonly under `/etc/systemd/system/`) to review `ExecStart` and flags.

Example systemd unit snippet:

```bash theme={null}
$ cat /etc/systemd/system/kube-controller-manager.service
[Service]
ExecStart=/usr/local/bin/kube-controller-manager \
  --address=0.0.0.0 \
  --cluster-cidr=10.200.0.0/16 \
  --cluster-name=kubernetes \
  --cluster-signing-cert-file=/var/lib/kubernetes/ca.pem \
  --cluster-signing-key-file=/var/lib/kubernetes/ca-key.pem \
  --kubeconfig=/var/lib/kubernetes/kube-controller-manager.kubeconfig \
  --leader-elect=true \
  --root-ca-file=/var/lib/kubernetes/ca.pem \
  --service-account-private-key-file=/var/lib/kubernetes/service-account-key.pem \
  --service-cluster-ip-range=10.32.0.0/24 \
  --use-service-account-credentials=true \
  --v=2
Restart=on-failure
RestartSec=5
```

Inspecting the running process

* You can also run `ps aux | grep kube-controller-manager` on the control plane host to see the runtime arguments actually in use.

Summary

* The kube-controller-manager runs controllers that implement Kubernetes control loops.
* Controllers monitor resources and reconcile state via the API server.
* You can configure which controllers run with `--controllers` and tune controller behavior with flags like `--node-monitor-period`, `--node-monitor-grace-period`, and `--pod-eviction-timeout`.
* Inspect manifests (static pods) or systemd units to verify the flags active in your environment.

Links and references

* [Kubernetes releases](https://github.com/kubernetes/kubernetes/releases)
* [kubeadm documentation](https://kubernetes.io/docs/reference/setup-tools/kubeadm/)
* [Kubernetes Concepts — Controllers](https://kubernetes.io/docs/concepts/overview/controllers/)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/c6d2ac7d-8192-4cff-aa54-e36d888c5bd9/lesson/bc592fc3-8645-4c16-a189-7132c6c357e4)
