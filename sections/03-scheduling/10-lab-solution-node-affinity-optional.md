# Lab Solution Node Affinity Optional

> Source: https://notes.kodekloud.com/docs/Certified-Kubernetes-Administrator-CKA/Scheduling/Lab-Solution-Node-Affinity-Optional/page.md

> Tutorial on using Kubernetes node labels and nodeAffinity to pin pods to specific nodes, covering labeling, Deployments, affinity YAML, and verification commands.

This lab walks through practical tasks for using node affinity to control pod placement in Kubernetes. You'll inspect node labels, apply labels, create Deployments, and add node affinity rules so pods schedule only on specific nodes.

Key topics: Kubernetes node labels, `kubectl label`, node affinity (`requiredDuringSchedulingIgnoredDuringExecution`), and common YAML indentation pitfalls.

References:

* [Kubernetes: Assigning Pods to Nodes](https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/)
* [Kubernetes: Node Labels](https://kubernetes.io/docs/concepts/overview/working-with-objects/labels/#labels)

***

## 1) Inspect labels on node01

Describe the node and look at the Labels section:

```bash theme={null}
root@controlplane:~# kubectl describe node node01
Name:               node01
Roles:              <none>
Labels:             beta.kubernetes.io/arch=amd64
                    beta.kubernetes.io/os=linux
                    kubernetes.io/arch=amd64
                    kubernetes.io/hostname=node01
                    kubernetes.io/os=linux
...
```

Answer: node01 has 5 labels.

The value of the label `beta.kubernetes.io/arch` on node01 is `amd64`.

You can also view the label set in a concise table:

| Label key | Value |
| - | - |
| `beta.kubernetes.io/arch` | `amd64` |
| `beta.kubernetes.io/os` | `linux` |
| `kubernetes.io/arch` | `amd64` |
| `kubernetes.io/hostname` | `node01` |
| `kubernetes.io/os` | `linux` |

***

## 2) Add the label `color=blue` to node01

Use `kubectl label` to attach the new label:

```bash theme={null}
root@controlplane:~# kubectl label node node01 color=blue
node/node01 labeled
```

Verify it appears in the node description:

```bash theme={null}
root@controlplane:~# kubectl describe node node01 | sed -n '1,12p'
Name:               node01
Roles:              <none>
Labels:             beta.kubernetes.io/arch=amd64
                    beta.kubernetes.io/os=linux
                    kubernetes.io/arch=amd64
                    kubernetes.io/hostname=node01
                    kubernetes.io/os=linux
                    color=blue
```

Now node01 includes the `color=blue` label which we will use to constrain pod scheduling.

***

## 3) Create a Deployment `blue` (nginx, 3 replicas)

Create the Deployment with three nginx replicas:

```bash theme={null}
root@controlplane:~# kubectl create deployment blue --image=nginx --replicas=3
deployment.apps/blue created
```

Check node taints to confirm scheduling is not restricted by taints:

```bash theme={null}
root@controlplane:~# kubectl get nodes
NAME               STATUS   ROLES                  AGE   VERSION
controlplane       Ready    control-plane,master   15m   v1.20.0
node01             Ready    <none>                 14m   v1.20.0

root@controlplane:~# kubectl describe node node01 | grep Taints
Taints:             <none>
root@controlplane:~# kubectl describe node controlplane | grep Taints
Taints:             <none>
```

With no node taints, pods are eligible to schedule on any Ready node that meets the Pod's requirements. At this point the `blue` pods may land on either node.

***

## 4) Add node affinity to the `blue` Deployment so pods run only on node01

We want the `blue` pods to schedule only on nodes labeled `color=blue`. To enforce this, add a `nodeAffinity` rule under `spec.template.spec.affinity` using `requiredDuringSchedulingIgnoredDuringExecution` (a hard requirement).

Example fragment to add to the Deployment (under `spec.template.spec`):

```yaml theme={null}
affinity:
  nodeAffinity:
    requiredDuringSchedulingIgnoredDuringExecution:
      nodeSelectorTerms:
      - matchExpressions:
        - key: color
          operator: In
          values:
          - blue
```

A full example for the Deployment spec (context for placement):

```yaml theme={null}
spec:
  replicas: 3
  selector:
    matchLabels:
      app: blue
  template:
    metadata:
      labels:
        app: blue
    spec:
      affinity:
        nodeAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            nodeSelectorTerms:
            - matchExpressions:
              - key: color
                operator: In
                values:
                - blue
      containers:
      - name: nginx
        image: nginx
        imagePullPolicy: Always
```

Apply the change by editing the Deployment:

```bash theme={null}
root@controlplane:~# kubectl edit deployment blue
# add the affinity block under template.spec and save
```

Verify the pods are scheduled on node01:

```bash theme={null}
root@controlplane:~# kubectl get pods -o wide --selector=app=blue
NAME                        READY   STATUS    RESTARTS   AGE   IP            NODE
blue-xxxxx-xxxxx            1/1     Running   0          2m    10.244.1.5    node01
blue-yyyyy-yyyyy            1/1     Running   0          2m    10.244.1.6    node01
blue-zzzzz-zzzzz            1/1     Running   0          2m    10.244.1.7    node01
```

All `blue` pods are now constrained to `node01` because it has `color=blue`.

Node affinity using `requiredDuringSchedulingIgnoredDuringExecution` enforces a hard scheduling requirement. If no matching node exists, affected Pods remain in Pending state until a matching node is available.

***

## 5) Create a Deployment `red` (nginx, 2 replicas) that schedules only on the control plane node

The control plane node has the label key `node-role.kubernetes.io/master` (with no value). Use an affinity rule with `operator: Exists` to require that label key be present on the node, regardless of value.

Generate a YAML stub and edit it:

```bash theme={null}
root@controlplane:~# kubectl create deployment red --image=nginx --replicas=2 --dry-run=client -o yaml > red.yaml
```

Edit `red.yaml` and add the `affinity.nodeAffinity` block under `spec.template.spec`. Important: use `operator: Exists` to match the presence of the label key.

Example `red.yaml` fragment:

```yaml theme={null}
apiVersion: apps/v1
kind: Deployment
metadata:
  name: red
  labels:
    app: red
spec:
  replicas: 2
  selector:
    matchLabels:
      app: red
  template:
    metadata:
      labels:
        app: red
    spec:
      affinity:
        nodeAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            nodeSelectorTerms:
            - matchExpressions:
              - key: node-role.kubernetes.io/master
                operator: Exists
      containers:
      - name: nginx
        image: nginx
        resources: {}
```

Apply the manifest:

```bash theme={null}
root@controlplane:~# kubectl create -f red.yaml
deployment.apps/red created
```

Verify the `red` pods are scheduled on the control plane node:

```bash theme={null}
root@controlplane:~# kubectl get pods -o wide --selector=app=red
NAME                        READY   STATUS    RESTARTS   AGE   IP            NODE
red-aaaaa-aaaaa             1/1     Running   0          1m    10.244.2.5    controlplane
red-bbbbb-bbbbb             1/1     Running   0          1m    10.244.2.6    controlplane
```

YAML indentation is crucial. If you see errors like `did not find expected key`, check that the `affinity` and nested blocks align properly under `template.spec`.

When modifying YAML produced by `--dry-run -o yaml`, be careful to preserve consistent indentation. Mis-indented `affinity`/`nodeAffinity` blocks are the most common cause of parse errors.

***

## Quick reference — Commands used

| Command | Purpose |
| - | - |
| `kubectl describe node node01` | Inspect node01 details and labels |
| `kubectl label node node01 color=blue` | Add `color=blue` label to node01 |
| `kubectl create deployment blue --image=nginx --replicas=3` | Create `blue` Deployment with 3 replicas |
| `kubectl edit deployment blue` | Edit `blue` to add `nodeAffinity` for `color=blue` |
| `kubectl create deployment red --image=nginx --replicas=2 --dry-run=client -o yaml > red.yaml` | Generate YAML for `red` Deployment |
| `kubectl create -f red.yaml` | Apply the edited `red.yaml` with `nodeAffinity` |
| `kubectl get pods -o wide` | Verify pods and node assignment |

***

Summary

* Use node labels to mark nodes (e.g., `color=blue`).
* Use `nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution` to enforce hard placement rules.
* Use `operator: Exists` when you only care about the presence of a label key (no value).
* Always double-check YAML indentation when editing manifests.

Good job — you now know how to pin pods to specific nodes with Kubernetes node affinity.

> [card] [Watch Video](https://learn.kodekloud.com/user/courses/cka-certification-course-certified-kubernetes-administrator/module/cd124bdf-9911-4cc1-8177-f2d8b6dfd2a0/lesson/15d9d7b3-4fcf-404f-8ba7-fea0f0481ee5)
