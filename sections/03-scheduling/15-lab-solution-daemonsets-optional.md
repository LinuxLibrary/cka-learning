# Lab Solution DaemonSets optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Scheduling/Lab-Solution-DaemonSets-optional/page.md

> Overview of Kubernetes DaemonSets, how to inspect them in a cluster, and how to deploy a fluentd DaemonSet for node logging with example manifest and guidance

This lesson reviews Kubernetes DaemonSets, inspects existing DaemonSets in the cluster, and shows how to deploy a simple fluentd DaemonSet for cluster logging.

## 1) How many DaemonSets exist in the cluster (all namespaces)?

Run:

```bash theme={null}
kubectl get daemonsets --all-namespaces
# or short:
kubectl get ds -A
```

Sample output from the cluster used for this lesson:

```bash theme={null}
NAMESPACE     NAME               DESIRED   CURRENT   READY   UP-TO-DATE   AVAILABLE   NODE SELECTOR
kube-system   kube-flannel-ds    1         1         1       1            1           <none>
kube-system   kube-proxy         1         1         1       1            1           kubernetes.io/os=linux
```

From the sample output above there are two DaemonSets:

* `kube-flannel-ds`
* `kube-proxy`

Summary table (quick reference):

| Namespace | DaemonSet Name | Desired | Current | Node Selector |
| - | - | - | - | - |
| `kube-system` | `kube-flannel-ds` | 1 | 1 | `<none>` |
| `kube-system` | `kube-proxy` | 1 | 1 | `kubernetes.io/os=linux` |

## 2) Which namespace are the DaemonSets created in?

Check the `NAMESPACE` column in the `kubectl get ds -A` output: both DaemonSets in this example are in the `kube-system` namespace.

## 3) Which of the following are DaemonSets?

From the items shown in this cluster:

* `kube-flannel-ds` — DaemonSet
* `kube-proxy` — DaemonSet

Other components you might see in a cluster—such as `kube-scheduler`, `coredns`, `etcd-master`—are not DaemonSets in this example.

## 4) On how many nodes are the pods scheduled by the `kube-proxy` DaemonSet?

Describe the DaemonSet (note use of singular resource name):

```bash theme={null}
kubectl describe daemonset kube-proxy -n kube-system
```

Relevant excerpt:

```bash theme={null}
Name:           kube-proxy
Selector:       k8s-app=kube-proxy
Node-Selector:  kubernetes.io/os=linux
Labels:         k8s-app=kube-proxy
Desired Number of Nodes Scheduled: 1
Current Number of Nodes Scheduled: 1
Number of Nodes Scheduled with Up-to-date Pods: 1
Number of Nodes Scheduled with Available Pods: 1
Number of Nodes Misscheduled: 0
Pods Status: 1 Running / 0 Waiting / 0 Succeeded / 0 Failed
...
Containers:
  kube-proxy:
    Image:      k8s.gcr.io/kube-proxy:v1.20.0
    Command:
      /usr/local/bin/kube-proxy
      --config=/var/lib/kube-proxy/config.conf
      --hostname-override=$(NODE_NAME)
    Environment:
      NODE_NAME:   (v1:spec.nodeName)
    Mounts:
      /lib/modules from lib-modules (ro)
      /run/xtables.lock from xtables-lock (rw)
```

This DaemonSet reports `Desired Number of Nodes Scheduled: 1` and `Current Number of Nodes Scheduled: 1`, so the DaemonSet is scheduled on a single node in this cluster.

To confirm the cluster node count:

```bash theme={null}
kubectl get nodes
```

Sample output:

```bash theme={null}
NAME            STATUS   ROLES                 AGE   VERSION
controlplane    Ready    control-plane,master  26m   v1.20.0
```

Because this example cluster has a single node, a DaemonSet configured to run on all matching nodes results in one pod per DaemonSet (one per node).

## 5) What image does the `kube-flannel-ds` DaemonSet use?

Describe the flannel DaemonSet:

```bash theme={null}
kubectl describe daemonset kube-flannel-ds -n kube-system
```

Excerpt showing init container and main container images:

```bash theme={null}
Init Containers:
  install-cni:
    Image:       quay.io/coreos/flannel:v0.13.1-rc1
...
Containers:
  kube-flannel:
    Image:    quay.io/coreos/flannel:v0.13.1-rc1
    Command:
      /opt/bin/flanneld
```

In this example, the `kube-flannel-ds` DaemonSet uses `quay.io/coreos/flannel:v0.13.1-rc1` for both its init container and the flannel container.

## 6) Deploy a DaemonSet for fluentd logging

Below is a straightforward DaemonSet manifest that runs fluentd on each node in the `kube-system` namespace. It includes a toleration so pods can be scheduled on master nodes; remove the toleration if you do not want to run logging pods on control-plane nodes.

```yaml theme={null}
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: fluentd-elasticsearch
  namespace: kube-system
  labels:
    k8s-app: fluentd-logging
spec:
  selector:
    matchLabels:
      name: fluentd-elasticsearch
  template:
    metadata:
      labels:
        name: fluentd-elasticsearch
    spec:
      tolerations:
      # this toleration is to have the daemonset runnable on master nodes
      # remove it if your masters can't run pods
      - key: node-role.kubernetes.io/master
        operator: Exists
        effect: NoSchedule
      containers:
      - name: fluentd-elasticsearch
        image: quay.io/fluentd_elasticsearch/fluentd:v2.5.2
        resources:
          limits:
            memory: 200Mi
          requests:
            cpu: 100m
            memory: 200Mi
        volumeMounts:
        - name: varlog
          mountPath: /var/log
        - name: varlibdockercontainers
          mountPath: /var/lib/docker/containers
          readOnly: true
      volumes:
      - name: varlog
        hostPath:
          path: /var/log
      - name: varlibdockercontainers
        hostPath:
          path: /var/lib/docker/containers
```

Warning: running daemon pods on control-plane nodes can affect cluster stability or security. Ensure you understand tolerations and node roles before scheduling logging agents on master/control-plane nodes.

This DaemonSet manifest is a minimal example for demonstration. For production you should add RBAC rules, a ConfigMap for fluentd configuration, proper volume permissions, and node selectors/affinity as required.

Two practical ways to obtain or author this manifest:

* Save the YAML above to a file and apply it directly:

```bash theme={null}
kubectl apply -f fluentd-daemonset.yaml
```

* Or generate a starting YAML with kubectl and edit it into a DaemonSet:

```bash theme={null}
kubectl create deployment fluentd-elasticsearch \
  -n kube-system \
  --image=quay.io/fluentd_elasticsearch/fluentd:v2.5.2 \
  --dry-run=client -o yaml > fluentd.yaml
```

Then edit `fluentd.yaml`:

* Change `kind: Deployment` to `kind: DaemonSet`.
* Remove `replicas:` and any `strategy:` entries (DaemonSets don't use `replicas`).
* Add tolerations, volume mounts, and `volumes:` for host log paths as required.
* Save and apply:

```bash theme={null}
kubectl apply -f fluentd.yaml
kubectl get daemonsets -n kube-system
```

Sample apply result:

```bash theme={null}
daemonset.apps/fluentd-elasticsearch created
```

If your kubectl or cluster tooling doesn't include a direct `kubectl create daemonset` subcommand, generate YAML with `kubectl create --dry-run=client -o yaml` and edit it into a DaemonSet manifest, or simply apply a prepared manifest with `kubectl apply -f`.

This example demonstrates the basic DaemonSet pattern for running a logging agent on every node. For production readiness, extend it with configuration management, RBAC, security contexts, resource tuning, and node affinity.

## Links and References

* [Kubernetes DaemonSet docs](https://kubernetes.io/docs/concepts/workloads/controllers/daemonset/)
* [kubectl reference](https://kubernetes.io/docs/reference/kubectl/)
* [fluentd Docker images on Quay](https://quay.io/repository/fluentd_elasticsearch/fluentd)

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/c349185b-5deb-4001-83ad-e41c1634fd35)
