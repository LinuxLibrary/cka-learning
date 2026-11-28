# DaemonSets

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Scheduling/DaemonSets/page.md

> Explains Kubernetes DaemonSets, their purpose, common use cases, manifests, commands, and scheduling behavior

In this lesson we cover DaemonSets in Kubernetes: what they are, when to use them, how to define them, and how they schedule Pods across nodes.

A DaemonSet ensures that a copy of a Pod runs on every node (or on a subset of nodes) in your cluster. Unlike ReplicaSets or Deployments, which focus on the number of Pod replicas, a DaemonSet focuses on node coverage—one Pod per node.

![A dark-themed infographic titled "DaemonSets" showing five phone-shaped nodes with colored circles representing pods. A left legend compares DaemonSets, ReplicaSets, and Deployments across the nodes.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Scheduling/DaemonSets/daemonsets-phone-nodes-pods-replicasets-deployments.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=23b727105e48f1d74ad798e503d51952)

Key behaviors:

* When a new node joins the cluster, the DaemonSet controller ensures the DaemonSet’s Pod is scheduled onto that node.
* When a node is removed, the DaemonSet’s Pod on that node is deleted.
* You can target all nodes or a subset using selectors, node affinity, or tolerations.

Common use cases:

* Node-level monitoring and metrics agents (Prometheus node-exporter, Datadog agents)
* Log collectors (Fluentd, Fluent Bit)
* Networking agents and CNI plugins (Calico, Weave Net)
* kube-proxy (commonly run as a DaemonSet)

![A diagram titled "DaemonSets – Use Cases" showing a row of phone-like node icons representing instances managed by a DaemonSet, each connected by lines to higher-level boxes labeled "Monitoring Solution" and "Logs Viewer." The left side has a "DaemonSets" label spanning the nodes.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Scheduling/DaemonSets/daemonsets-use-cases-monitoring-logs-diagram.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=204d7d815c054fbed310cb18cd9bb93e)

kube-proxy is a typical example of a component that must run on each worker node and is often deployed as a DaemonSet.

![A dark-themed diagram titled "DaemonSets – Use Cases – kube-proxy." It shows a row of phone-shaped node icons with colored app dots and "kube-proxy" labels, illustrating a DaemonSet deploying kube-proxy instances across multiple nodes.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Scheduling/DaemonSets/daemonsets-kube-proxy-nodes-diagram.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=c2911db5dcc4106708f52477f97555ac)

Networking solutions such as [Calico](https://projectcalico.docs.tigera.io/) or other CNI plugins typically deploy an agent on every node; DaemonSets are the right tool for that scenario.

When to choose a DaemonSet

| Use case | Why DaemonSet |
| - | - |
| Node-local logging/monitoring agents | One Pod per node ensures logs/metrics are collected from every node |
| Networking/CNI agents | Networking requires an agent on each node to manage packet routing and overlay networks |
| kube-proxy-like components | System-level services that must run everywhere to provide cluster-wide functionality |
| Deploying singletons per node (not fixed count) | Guarantees node coverage rather than a target replica count |

Manifest structure
A DaemonSet manifest follows the same top-level structure as other controllers: `apiVersion`, `kind`, `metadata`, and `spec`, with a Pod template nested under `spec.template`. The controller requires a `spec.selector` that matches the labels in the Pod template when using `apps/v1`.

ReplicaSet (for reference):

```yaml theme={null}
apiVersion: apps/v1
kind: ReplicaSet
metadata:
  name: monitoring-replicaset
spec:
  selector:
    matchLabels:
      app: monitoring-agent
  template:
    metadata:
      labels:
        app: monitoring-agent
    spec:
      containers:
      - name: monitoring-agent
        image: monitoring-agent:latest
```

DaemonSet example:

```yaml theme={null}
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: monitoring-daemon
spec:
  selector:
    matchLabels:
      app: monitoring-agent
  template:
    metadata:
      labels:
        app: monitoring-agent
    spec:
      containers:
      - name: monitoring-agent
        image: monitoring-agent:latest
```

Ensure the labels in `spec.selector.matchLabels` exactly match the labels in `spec.template.metadata.labels`. If they don’t match, the DaemonSet controller will not manage the Pods created from that template.

Create and manage DaemonSets

* Apply a manifest file:

```bash theme={null}
kubectl apply -f daemonset.yaml
```

* Create a simple DaemonSet directly:

```bash theme={null}
kubectl create daemonset monitoring-daemon --image=monitoring-agent:latest
```

* List DaemonSets:

```bash theme={null}
kubectl get daemonsets
# or shorthand
kubectl get ds
```

Example output:

```text theme={null}
$ kubectl get daemonsets
NAME                 DESIRED   CURRENT   READY   UP-TO-DATE   AVAILABLE   AGE
monitoring-daemon    3         3         3       3            3           41m
```

* Inspect a DaemonSet:

```bash theme={null}
kubectl describe daemonset monitoring-daemon
```

Scheduling behavior and history
Historically, the DaemonSet controller created Pods with the `nodeName` field set so they were bound directly to nodes and bypassed the scheduler. Starting in Kubernetes v1.12, the controller changed behavior: it now creates Pods without `nodeName` and relies on the kube-scheduler to place them. The controller uses node-affinity-like constraints and tolerations so the scheduler places DaemonSet Pods only on the intended nodes. This aligns DaemonSet scheduling with other workloads and lets the scheduler consider node conditions, taints, and other constraints.

![A dark-themed diagram titled "How Does It Work?" showing a central box comparing behavior till v1.12 (uses Default Scheduler) and from v1.12 (uses NodeAffinity and Default Scheduler). Below it are six stylized node icons labeled NodeName: node 01 through node 06.](https://mintcdn.com/kodekloud-c4ac6d9a/szXnfDEgCPpDiwaI/images/Certified-Kubernetes-Administrator-CKA/Scheduling/DaemonSets/kubernetes-nodeaffinity-v1-12-diagram.jpg?fit=max\&auto=format\&n=szXnfDEgCPpDiwaI\&q=85\&s=2607326430fba93502664a9fdfeb3eba)

Quick tips and references

* Use DaemonSets for node-scoped agents; use Deployments/ReplicaSets for stateless application workloads that need scaling by count.
* Combine nodeSelector, nodeAffinity, and tolerations to target specific subsets of nodes.
* For production CNI and networking agents, consult the vendor docs (for example, Calico’s docs at [https://projectcalico.docs.tigera.io/](https://projectcalico.docs.tigera.io/)) for the recommended DaemonSet manifests and configuration.

Further reading

* Kubernetes DaemonSet documentation: [https://kubernetes.io/docs/concepts/workloads/controllers/daemonset/](https://kubernetes.io/docs/concepts/workloads/controllers/daemonset/)
* Calico project: [https://projectcalico.docs.tigera.io/](https://projectcalico.docs.tigera.io/)

That covers the essentials of DaemonSets: purpose, common use cases (monitoring, logging, kube-proxy, CNI agents), manifest structure, commands, and how scheduling evolved.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/140b1ac2-fe89-494c-b64f-dfae87311d7f)

> [card] [Practice Lab](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/398221f8-e4b8-4e41-a0f8-1d130f510379)
